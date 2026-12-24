-- Liftup — estrutura do banco no Supabase (PostgreSQL)
-- Rode este script uma vez no SQL Editor do seu projeto.

create table if not exists public.liftup_states (
  user_id uuid primary key references auth.users (id) on delete cascade,
  data jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);

alter table public.liftup_states enable row level security;

revoke all on table public.liftup_states from public;
revoke all on table public.liftup_states from anon;
grant select, insert, update, delete on table public.liftup_states to authenticated;

drop policy if exists "liftup_states_select_own" on public.liftup_states;
create policy "liftup_states_select_own"
  on public.liftup_states
  for select
  to authenticated
  using (auth.uid() = user_id);

drop policy if exists "liftup_states_insert_own" on public.liftup_states;
create policy "liftup_states_insert_own"
  on public.liftup_states
  for insert
  to authenticated
  with check (auth.uid() = user_id);

drop policy if exists "liftup_states_update_own" on public.liftup_states;
create policy "liftup_states_update_own"
  on public.liftup_states
  for update
  to authenticated
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

drop policy if exists "liftup_states_delete_own" on public.liftup_states;
create policy "liftup_states_delete_own"
  on public.liftup_states
  for delete
  to authenticated
  using (auth.uid() = user_id);

create or replace function public.liftup_states_touch_updated_at()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists liftup_states_touch_updated_at on public.liftup_states;
create trigger liftup_states_touch_updated_at
  before insert or update on public.liftup_states
  for each row
  execute function public.liftup_states_touch_updated_at();

-- ---------------------------------------------------------------------------
-- Perfis públicos (descoberta de pessoas / amizades)
-- ---------------------------------------------------------------------------

create table if not exists public.profiles (
  user_id uuid primary key references auth.users (id) on delete cascade,
  email text not null default '',
  name text not null default '',
  bio text not null default '',
  link text not null default '',
  avatar_preset integer not null default 0,
  private_profile boolean not null default false,
  show_stats boolean not null default true,
  show_history boolean not null default true,
  updated_at timestamptz not null default now()
);

alter table public.profiles enable row level security;

revoke all on table public.profiles from public;
revoke all on table public.profiles from anon;
grant select, insert, update, delete on table public.profiles to authenticated;

drop policy if exists "profiles_select_authenticated" on public.profiles;
create policy "profiles_select_authenticated"
  on public.profiles
  for select
  to authenticated
  using (true);

drop policy if exists "profiles_insert_own" on public.profiles;
create policy "profiles_insert_own"
  on public.profiles
  for insert
  to authenticated
  with check (auth.uid() = user_id);

drop policy if exists "profiles_update_own" on public.profiles;
create policy "profiles_update_own"
  on public.profiles
  for update
  to authenticated
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

drop policy if exists "profiles_delete_own" on public.profiles;
create policy "profiles_delete_own"
  on public.profiles
  for delete
  to authenticated
  using (auth.uid() = user_id);

create index if not exists profiles_name_idx on public.profiles (lower(name));
create index if not exists profiles_email_idx on public.profiles (lower(email));

-- ---------------------------------------------------------------------------
-- Amizades (solicitações / conexões)
-- ---------------------------------------------------------------------------

create table if not exists public.friendships (
  id bigint generated always as identity primary key,
  requester_id uuid not null references auth.users (id) on delete cascade,
  addressee_id uuid not null references auth.users (id) on delete cascade,
  status text not null default 'pending' check (status in ('pending', 'accepted')),
  created_at timestamptz not null default now(),
  constraint friendships_no_self check (requester_id <> addressee_id),
  constraint friendships_pair_unique unique (requester_id, addressee_id)
);

alter table public.friendships enable row level security;

revoke all on table public.friendships from public;
revoke all on table public.friendships from anon;
grant select, insert, update, delete on table public.friendships to authenticated;

drop policy if exists "friendships_select_involved" on public.friendships;
create policy "friendships_select_involved"
  on public.friendships
  for select
  to authenticated
  using (auth.uid() = requester_id or auth.uid() = addressee_id);

drop policy if exists "friendships_insert_requester" on public.friendships;
create policy "friendships_insert_requester"
  on public.friendships
  for insert
  to authenticated
  with check (auth.uid() = requester_id);

drop policy if exists "friendships_update_addressee" on public.friendships;
create policy "friendships_update_addressee"
  on public.friendships
  for update
  to authenticated
  using (auth.uid() = addressee_id)
  with check (auth.uid() = addressee_id);

drop policy if exists "friendships_delete_involved" on public.friendships;
create policy "friendships_delete_involved"
  on public.friendships
  for delete
  to authenticated
  using (auth.uid() = requester_id or auth.uid() = addressee_id);

create index if not exists friendships_requester_idx on public.friendships (requester_id);
create index if not exists friendships_addressee_idx on public.friendships (addressee_id);
