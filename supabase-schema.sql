create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  email text unique,
  full_name text not null,
  phone text,
  role text not null default 'student' check (role in ('student', 'admin')),
  is_active boolean not null default true,
  is_paid boolean not null default false,
  created_at timestamptz not null default now()
);

alter table public.profiles add column if not exists email text;
create unique index if not exists profiles_email_unique on public.profiles(email) where email is not null;

create table if not exists public.subjects (
  id uuid primary key default gen_random_uuid(),
  name text unique not null,
  is_active boolean not null default true
);

insert into public.subjects (name)
values
  ('Use of English'), ('Mathematics'), ('Biology'), ('Chemistry'), ('Physics'),
  ('Government'), ('Economics'), ('Commerce'), ('Accounting'), ('Literature in English'),
  ('Geography'), ('Agricultural Science'), ('Christian Religious Studies'),
  ('Islamic Religious Studies'), ('English Language'), ('French'), ('History')
on conflict (name) do nothing;

create table if not exists public.topics (
  id uuid primary key default gen_random_uuid(),
  subject_id uuid references public.subjects(id) on delete cascade,
  name text not null,
  unique(subject_id, name)
);

create table if not exists public.questions (
  id uuid primary key default gen_random_uuid(),
  subject_id uuid references public.subjects(id),
  topic_id uuid references public.topics(id),
  year text,
  source_type text not null default 'past' check (source_type in ('past', 'ai')),
  content text not null,
  options jsonb not null,
  correct_option text not null,
  explanation text,
  difficulty text,
  published boolean not null default false,
  created_at timestamptz not null default now()
);

create table if not exists public.payments (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references auth.users(id),
  reference text unique not null,
  amount integer not null,
  status text not null,
  gateway_payload jsonb,
  created_at timestamptz not null default now()
);

create table if not exists public.examinations (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  duration_minutes integer not null check (duration_minutes > 0),
  instructions text,
  start_at timestamptz,
  end_at timestamptz,
  published boolean not null default false,
  created_at timestamptz not null default now()
);

create table if not exists public.examination_questions (
  examination_id uuid references public.examinations(id) on delete cascade,
  question_id uuid references public.questions(id) on delete cascade,
  position integer not null,
  primary key (examination_id, question_id),
  unique (examination_id, position)
);

create table if not exists public.examination_attempts (
  id uuid primary key default gen_random_uuid(),
  examination_id uuid references public.examinations(id),
  user_id uuid references auth.users(id),
  answers jsonb,
  score integer,
  time_used_seconds integer,
  submitted_at timestamptz not null default now()
);

create table if not exists public.bookmarks (
  user_id uuid references auth.users(id) on delete cascade,
  question_id uuid references public.questions(id) on delete cascade,
  primary key (user_id, question_id)
);

create table if not exists public.support_tickets (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references auth.users(id) on delete set null,
  subject text not null,
  message text not null,
  status text not null default 'open' check (status in ('open', 'resolved')),
  created_at timestamptz not null default now()
);

create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.profiles
    where id = auth.uid() and role = 'admin'
  );
$$;

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, email, full_name, phone)
  values (
    new.id,
    new.email,
    coalesce(new.raw_user_meta_data->>'full_name', split_part(new.email, '@', 1)),
    new.raw_user_meta_data->>'phone'
  )
  on conflict (id) do update set
    email = excluded.email,
    full_name = coalesce(excluded.full_name, public.profiles.full_name),
    phone = coalesce(excluded.phone, public.profiles.phone);
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
after insert or update of email on auth.users
for each row execute function public.handle_new_user();

alter table public.profiles enable row level security;
alter table public.subjects enable row level security;
alter table public.topics enable row level security;
alter table public.questions enable row level security;
alter table public.payments enable row level security;
alter table public.examinations enable row level security;
alter table public.examination_questions enable row level security;
alter table public.examination_attempts enable row level security;
alter table public.bookmarks enable row level security;
alter table public.support_tickets enable row level security;

-- Remove any older permissive policies before recreating them.
drop policy if exists "profiles own read" on public.profiles;
drop policy if exists "profiles own update" on public.profiles;
drop policy if exists "profiles read own" on public.profiles;
drop policy if exists "profiles update own safe fields" on public.profiles;
drop policy if exists "profiles admin all" on public.profiles;

create policy "profiles read own" on public.profiles
for select using (auth.uid() = id or public.is_admin());

create policy "profiles update own safe fields" on public.profiles
for update using (auth.uid() = id)
with check (
  auth.uid() = id
  and role = (select role from public.profiles where id = auth.uid())
  and is_paid = (select is_paid from public.profiles where id = auth.uid())
  and is_active = (select is_active from public.profiles where id = auth.uid())
);

create policy "profiles admin all" on public.profiles
for all using (public.is_admin()) with check (public.is_admin());

create policy "published subjects read" on public.subjects
for select using (is_active = true or public.is_admin());
create policy "subjects admin manage" on public.subjects
for all using (public.is_admin()) with check (public.is_admin());

create policy "topics read" on public.topics
for select using (public.is_admin() or exists (select 1 from public.subjects s where s.id = subject_id and s.is_active));
create policy "topics admin manage" on public.topics
for all using (public.is_admin()) with check (public.is_admin());

create policy "paid users read published past or practice" on public.questions
for select using (
  public.is_admin()
  or (published = true and exists (
    select 1 from public.profiles p
    where p.id = auth.uid() and p.is_paid = true and p.is_active = true
  ))
);
create policy "questions admin manage" on public.questions
for all using (public.is_admin()) with check (public.is_admin());

create policy "payments read own or admin" on public.payments
for select using (auth.uid() = user_id or public.is_admin());

create policy "exams paid read" on public.examinations
for select using (
  public.is_admin()
  or (published = true and exists (
    select 1 from public.profiles p
    where p.id = auth.uid() and p.is_paid = true and p.is_active = true
  ))
);
create policy "examinations admin manage" on public.examinations
for all using (public.is_admin()) with check (public.is_admin());

create policy "exam questions paid read" on public.examination_questions
for select using (
  public.is_admin()
  or exists (
    select 1 from public.examinations e join public.profiles p on p.id = auth.uid()
    where e.id = examination_id and e.published = true and p.is_paid = true and p.is_active = true
  )
);
create policy "exam questions admin manage" on public.examination_questions
for all using (public.is_admin()) with check (public.is_admin());

create policy "attempts own read and insert" on public.examination_attempts
for select using (auth.uid() = user_id or public.is_admin());
create policy "attempts own insert" on public.examination_attempts
for insert with check (auth.uid() = user_id);
create policy "attempts admin manage" on public.examination_attempts
for update using (public.is_admin()) with check (public.is_admin());

create policy "bookmarks own manage" on public.bookmarks
for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

create policy "tickets own read insert" on public.support_tickets
for select using (auth.uid() = user_id or public.is_admin());
create policy "tickets own insert" on public.support_tickets
for insert with check (auth.uid() = user_id);
create policy "tickets admin manage" on public.support_tickets
for update using (public.is_admin()) with check (public.is_admin());
