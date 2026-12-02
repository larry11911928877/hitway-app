-- HITWAY 跑店记录系统：Supabase 数据库设置
-- 在 Supabase 后台 SQL Editor 里整段运行一次即可

-- 1. 用户资料（业务员 / 管理员）
create table if not exists public.profiles (
  id uuid primary key references auth.users on delete cascade,
  name text not null default '',
  email text,
  phone text,
  role text not null default 'rep' check (role in ('rep','admin')),
  approved boolean not null default false,
  created_at timestamptz not null default now()
);
alter table public.profiles enable row level security;

create or replace function public.is_admin() returns boolean
language sql security definer set search_path = public stable as $$
  select exists(select 1 from public.profiles where id = auth.uid() and role = 'admin')
$$;
create or replace function public.is_approved() returns boolean
language sql security definer set search_path = public stable as $$
  select exists(select 1 from public.profiles where id = auth.uid() and approved)
$$;

drop policy if exists "profiles read" on public.profiles;
create policy "profiles read" on public.profiles for select to authenticated
  using (id = auth.uid() or public.is_admin());
drop policy if exists "profiles admin update" on public.profiles;
create policy "profiles admin update" on public.profiles for update to authenticated
  using (public.is_admin()) with check (public.is_admin());

-- 注册时自动建资料（新业务员默认未通过，需要管理员审核）
create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles (id, name, email, phone)
  values (new.id, coalesce(new.raw_user_meta_data->>'name', ''), new.email, new.raw_user_meta_data->>'phone')
  on conflict (id) do nothing;
  return new;
end $$;
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user();

-- 2. 跑店记录
create table if not exists public.visits (
  id bigint generated always as identity primary key,
  rep_id uuid not null default auth.uid() references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  store_name text not null,
  city text,
  state text,
  store_type text,
  contact_name text,
  whatsapp text,
  monthly_sales text,
  brands text,
  interest text,
  next_step text,
  notes text,
  lat double precision not null,
  lng double precision not null,
  accuracy double precision,
  photo_path text not null
);
alter table public.visits enable row level security;

drop policy if exists "visits insert own" on public.visits;
create policy "visits insert own" on public.visits for insert to authenticated
  with check (rep_id = auth.uid() and public.is_approved());
drop policy if exists "visits read own or admin" on public.visits;
create policy "visits read own or admin" on public.visits for select to authenticated
  using (rep_id = auth.uid() or public.is_admin());
drop policy if exists "visits admin delete" on public.visits;
create policy "visits admin delete" on public.visits for delete to authenticated
  using (public.is_admin());

-- 3. 门头照片（私有存储，每个业务员只能传到自己的文件夹）
insert into storage.buckets (id, name, public) values ('storefront', 'storefront', false)
  on conflict (id) do nothing;

drop policy if exists "photo upload own" on storage.objects;
create policy "photo upload own" on storage.objects for insert to authenticated
  with check (bucket_id = 'storefront'
              and (storage.foldername(name))[1] = auth.uid()::text
              and public.is_approved());
drop policy if exists "photo read own or admin" on storage.objects;
create policy "photo read own or admin" on storage.objects for select to authenticated
  using (bucket_id = 'storefront'
         and ((storage.foldername(name))[1] = auth.uid()::text or public.is_admin()));

grant select, update on public.profiles to authenticated;
grant select, insert, delete on public.visits to authenticated;

-- 4. 管理员：你自己在 App 里注册之后，把下面的邮箱换成你的，再运行这一句
-- update public.profiles set role = 'admin', approved = true
--   where id = (select id from auth.users where email = '你的邮箱');
