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

insert into public.topics (subject_id, name)
select s.id, t.topic
from public.subjects s
join (values
  ('Use of English','Grammar'), ('Mathematics','Number Operations'), ('Biology','Cell Structure'),
  ('Chemistry','Acids and Bases'), ('Physics','Motion'), ('Government','Democracy'),
  ('Economics','Scarcity'), ('Commerce','Trade'), ('Accounting','Ledger'), ('Literature in English','Prose'),
  ('Geography','Map Work'), ('Agricultural Science','Crop Production')
) as t(subject_name, topic)
  on t.subject_name = s.name
on conflict (subject_id, name) do nothing;

insert into public.questions (subject_id, topic_id, source_type, content, options, correct_option, explanation, difficulty, published)
select s.id, t.id, 'ai', q.content,
  jsonb_build_object('A', q.option_a, 'B', q.option_b, 'C', q.option_c, 'D', q.option_d),
  q.correct_option, q.explanation, 'JAMB Standard', true
from (values
  ('Use of English','Grammar','Choose the sentence that is grammatically correct.','She have two books.','She has two books.','She having two books.','She haves two books.','B','The subject ''she'' takes the singular verb ''has''.'),
  ('Mathematics','Number Operations','If 3x + 5 = 20, what is the value of x?','3','5','7','15','B','Subtract 5 from both sides to get 3x = 15, then divide by 3 to get x = 5.'),
  ('Biology','Cell Structure','Which organelle is known as the powerhouse of the cell?','Nucleus','Ribosome','Mitochondrion','Vacuole','C','Mitochondria release energy through cellular respiration.'),
  ('Chemistry','Acids and Bases','Which of these substances is acidic?','Soap solution','Sodium hydroxide','Hydrochloric acid','Sodium chloride','C','Hydrochloric acid releases hydrogen ions in solution.'),
  ('Physics','Motion','A car travels 120 metres in 20 seconds. What is its average speed?','4 m/s','6 m/s','60 m/s','240 m/s','B','Average speed equals distance divided by time: 120 / 20 = 6 m/s.'),
  ('Government','Democracy','Which is a major feature of a democratic system?','One-party rule','Free and fair elections','Military appointment','Absolute monarchy','B','Democracy allows citizens to choose representatives through regular free and fair elections.'),
  ('Economics','Scarcity','The basic economic problem is caused by limited resources and','Unlimited wants','Low population','High taxation','Free goods','A','Scarcity arises because human wants exceed available resources.'),
  ('Commerce','Trade','Trade between people in different countries is called','Retail trade','Internal trade','International trade','Barter','C','International trade involves the exchange of goods and services across countries.'),
  ('Accounting','Ledger','What does a debit entry generally record in an asset account?','Decrease in asset','Increase in asset','Increase in liability','Decrease in expense','B','Asset accounts normally increase on the debit side.'),
  ('Literature in English','Prose','The central message of a literary work is also called','Plot','Theme','Setting','Character','B','The theme is the central idea or message explored in a work.'),
  ('Geography','Map Work','The angular distance of a place north or south of the Equator is called','Longitude','Latitude','Altitude','Bearing','B','Latitude measures angular distance north or south of the Equator.'),
  ('Agricultural Science','Crop Production','Which practice helps maintain soil fertility?','Continuous cropping','Crop rotation','Bush burning','Overgrazing','B','Crop rotation improves soil use and can reduce nutrient depletion.')
) as q(subject_name, topic_name, content, option_a, option_b, option_c, option_d, correct_option, explanation)
join public.subjects s on s.name = q.subject_name
join public.topics t on t.subject_id = s.id and t.name = q.topic_name
where not exists (
  select 1 from public.questions existing
  where existing.subject_id = s.id and existing.topic_id = t.id and existing.content = q.content
);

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
