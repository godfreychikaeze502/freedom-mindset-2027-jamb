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

insert into public.topics (subject_id, name)
select s.id, t.topic
from public.subjects s
join (values
  ('Use of English','Grammar'), ('Mathematics','Number Operations'), ('Mathematics','Algebra'),
  ('Biology','Cell Structure'), ('Biology','Genetics'), ('Chemistry','Acids and Bases'),
  ('Chemistry','Atoms'), ('Physics','Motion'), ('Physics','Energy'), ('Government','Democracy'),
  ('Economics','Scarcity'), ('Economics','Demand and Supply'), ('Commerce','Trade'),
  ('Accounting','Ledger'), ('Literature in English','Prose'), ('Geography','Map Work'),
  ('Agricultural Science','Crop Production'), ('Christian Religious Studies','New Testament'),
  ('Islamic Religious Studies','Qur''an'), ('English Language','Comprehension')
) as t(subject_name, topic) on t.subject_name = s.name
on conflict (subject_id, name) do nothing;

insert into public.questions (subject_id, topic_id, source_type, content, options, correct_option, explanation, difficulty, published)
select s.id, t.id, 'ai', q.content,
  jsonb_build_object('A', q.a, 'B', q.b, 'C', q.c, 'D', q.d),
  q.correct_option, q.explanation, 'JAMB Standard', true
from (values
  ('Use of English','Grammar','Choose the grammatically correct sentence.','She have two books.','She has two books.','She having two books.','She haves two books.','B','The singular subject ''she'' takes ''has''.'),
  ('Mathematics','Number Operations','If 3x + 5 = 20, find x.','3','5','7','15','B','Subtract 5, then divide 15 by 3.'),
  ('Biology','Cell Structure','Which organelle releases energy for the cell?','Nucleus','Ribosome','Mitochondrion','Vacuole','C','Mitochondria carry out cellular respiration.'),
  ('Chemistry','Acids and Bases','Which is acidic?','Soap solution','Sodium hydroxide','Hydrochloric acid','Sodium chloride','C','Hydrochloric acid releases hydrogen ions.'),
  ('Physics','Motion','A car travels 120 m in 20 s. Its average speed is','4 m/s','6 m/s','60 m/s','240 m/s','B','Divide distance by time: 120/20.'),
  ('Government','Democracy','A feature of democracy is','One-party rule','Free elections','Military appointment','Absolute monarchy','B','Citizens choose leaders through elections.'),
  ('Economics','Scarcity','The basic economic problem results from','Unlimited wants','Low population','High tax','Free goods','A','Wants exceed available resources.'),
  ('Commerce','Trade','Trade between countries is','Retail trade','Internal trade','International trade','Barter','C','International trade crosses national borders.'),
  ('Accounting','Ledger','An asset account normally increases with','A credit','A debit','A reduction','A liability','B','Assets normally have debit balances.'),
  ('Literature in English','Prose','The central message of a literary work is its','Plot','Theme','Setting','Character','B','A theme is the central idea.'),
  ('Geography','Map Work','Latitude measures angular distance','From the Prime Meridian','North or south of the Equator','East or west','At sea level','B','Latitude is measured north or south of the Equator.'),
  ('Agricultural Science','Crop Production','Which practice improves soil fertility?','Continuous cropping','Crop rotation','Bush burning','Overgrazing','B','Crop rotation helps preserve soil nutrients.'),
  ('Mathematics','Algebra','Solve 2x - 4 = 10.','5','6','7','8','C','Add 4 to get 2x = 14, then divide by 2.'),
  ('Mathematics','Number Operations','Find 25% of 200.','25','50','75','100','B','25/100 multiplied by 200 is 50.'),
  ('Biology','Genetics','A gene is a unit of','Digestion','Inheritance','Respiration','Excretion','B','Genes carry hereditary information.'),
  ('Biology','Cell Structure','The control centre of a cell is the','Nucleus','Cell wall','Chloroplast','Cytoplasm','A','The nucleus controls cell activities.'),
  ('Chemistry','Atoms','The smallest unit of an element is','A molecule','An atom','A compound','A mixture','B','An atom is the smallest unit of an element.'),
  ('Chemistry','Acids and Bases','Litmus turns red in','Acid','Base','Salt','Water','A','Acids turn blue litmus red.'),
  ('Physics','Energy','Kinetic energy depends on','Mass and velocity','Volume','Temperature only','Force only','A','Kinetic energy depends on mass and speed.'),
  ('Physics','Motion','An object at rest will remain at rest due to','Gravity','Inertia','Friction','Momentum','B','Inertia resists a change in motion.'),
  ('Government','Democracy','Universal adult suffrage means','Only leaders vote','Eligible adults vote','Only soldiers vote','Only officials vote','B','It allows all eligible adult citizens to vote.'),
  ('Government','Democracy','Rule of law means','Everyone follows the law','Only citizens follow law','Police ignore law','Leaders need no law','A','The law applies equally to all.'),
  ('Economics','Demand and Supply','Demand generally rises when price','Rises','Falls','Is fixed','Is removed','B','Lower price generally raises quantity demanded.'),
  ('Economics','Scarcity','A free good is','Unlimited in supply','Always expensive','Produced once','A luxury','A','A free good is sufficiently abundant.'),
  ('Commerce','Trade','Buying goods to sell again is','Production','Retailing','Manufacturing','Consumption','B','Retailing sells goods for final use.'),
  ('Accounting','Ledger','Liability accounts usually increase with','A debit','A credit','An asset','An expense','B','Liabilities normally increase on credit.'),
  ('Literature in English','Prose','The time and place of a story are its','Theme','Plot','Setting','Conflict','C','Setting describes place and time.'),
  ('Literature in English','Prose','The people in a story are','Settings','Characters','Themes','Plots','B','Characters are the people or beings in a story.'),
  ('Geography','Map Work','Longitude is measured east or west of','Equator','Prime Meridian','North Pole','Sea level','B','Longitude starts at the Prime Meridian.'),
  ('Geography','Map Work','A map scale shows','Map age','Map size relation','Map colour','Map author','B','A scale relates map distance to real distance.'),
  ('Agricultural Science','Crop Production','An example of a cereal crop is','Maize','Cassava','Groundnut','Cocoa','A','Maize is a cereal grain crop.'),
  ('Agricultural Science','Crop Production','Irrigation supplies','Food','Water','Seed','Pesticide','B','Irrigation provides water to crops.'),
  ('Christian Religious Studies','New Testament','The Sermon on the Mount is found in','Matthew','Genesis','Exodus','Acts','A','It is recorded mainly in Matthew 5-7.'),
  ('Christian Religious Studies','New Testament','The disciple who denied Jesus was','Peter','Paul','Luke','Matthew','A','Peter denied Jesus three times.'),
  ('Islamic Religious Studies','Qur''an','The holy book of Islam is','Bible','Vedas','Qur''an','Torah','C','The Qur''an is Islam''s holy book.'),
  ('Islamic Religious Studies','Qur''an','The call to prayer is','Khutbah','Adhan','Sunnah','Zakat','B','Adhan is the call announcing prayer time.'),
  ('English Language','Comprehension','The main idea of a passage is','Always at the end','The central point','Every detail','The title only','B','The central point summarizes the passage.'),
  ('English Language','Comprehension','An antonym is a word with','Same meaning','Opposite meaning','No meaning','Many meanings','B','Antonyms have opposite meanings.'),
  ('Use of English','Grammar','The past tense of ''go'' is','goed','gone','went','goes','C','Went is the irregular past tense of go.'),
  ('Use of English','Grammar','Which word is a noun?','Quickly','Beautiful','Teacher','Run','C','Teacher names a person and is a noun.'),
  ('Mathematics','Number Operations','A triangle has','Two sides','Three sides','Four sides','Five sides','B','A triangle is a three-sided shape.'),
  ('Biology','Genetics','Chromosomes are mainly made of','DNA','Fat','Water','Calcium','A','DNA is the main hereditary material.'),
  ('Chemistry','Atoms','Oxygen has the chemical symbol','Ox','O','Og','Om','B','O is the symbol for oxygen.'),
  ('Physics','Motion','Speed is distance divided by','Time','Mass','Force','Volume','A','Speed equals distance over time.'),
  ('Government','Democracy','The legislature primarily','Makes laws','Implements laws','Judges cases','Collects water','A','Legislatures make laws.'),
  ('Economics','Demand and Supply','Supply is the quantity sellers','Demand','Offer for sale','Consume','Discard','B','Supply is what sellers are willing and able to offer.'),
  ('Commerce','Trade','Wholesale trade sells mainly to','Final consumers','Retailers','Tax collectors','Tourists','B','Wholesalers sell mainly to retailers.'),
  ('Accounting','Ledger','Revenue normally increases','Capital','Assets','Liability','Expenses','A','Revenue earned increases owner''s capital.'),
  ('Geography','Map Work','A compass direction is shown on a','Key','Scale','Compass rose','Legend','C','A compass rose shows directions.'),
  ('Agricultural Science','Crop Production','A cash crop is grown mainly for','Sale','Shade','Fuel only','Decoration only','A','Cash crops are grown mainly for commercial sale.')
) as q(subject_name, topic_name, content, a, b, c, d, correct_option, explanation)
join public.subjects s on s.name = q.subject_name
join public.topics t on t.subject_id = s.id and t.name = q.topic_name
where not exists (
  select 1 from public.questions existing
  where existing.subject_id = s.id and existing.topic_id = t.id and existing.content = q.content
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
drop policy if exists "published subjects read" on public.subjects;
drop policy if exists "subjects admin manage" on public.subjects;
drop policy if exists "topics read" on public.topics;
drop policy if exists "topics admin manage" on public.topics;
drop policy if exists "questions admin manage" on public.questions;
drop policy if exists "payments read own or admin" on public.payments;
drop policy if exists "exams paid read" on public.examinations;
drop policy if exists "examinations admin manage" on public.examinations;
drop policy if exists "exam questions paid read" on public.examination_questions;
drop policy if exists "exam questions admin manage" on public.examination_questions;
drop policy if exists "attempts own read and insert" on public.examination_attempts;
drop policy if exists "attempts own insert" on public.examination_attempts;
drop policy if exists "attempts admin manage" on public.examination_attempts;
drop policy if exists "bookmarks own manage" on public.bookmarks;
drop policy if exists "tickets own read insert" on public.support_tickets;
drop policy if exists "tickets own insert" on public.support_tickets;
drop policy if exists "tickets admin manage" on public.support_tickets;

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

drop policy if exists "public ai practice read" on public.questions;
drop policy if exists "paid users read published past or practice" on public.questions;

create policy "public ai practice read" on public.questions
for select using (published = true and source_type = 'ai');

create policy "paid users read published past questions" on public.questions
for select using (
  public.is_admin()
  or (published = true and source_type = 'past' and exists (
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
