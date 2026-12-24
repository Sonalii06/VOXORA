-- VOXORA core schema.
--
-- Trust model: users write only what is theirs to say (their profile and the
-- existence of their sessions). Questions, answers, transcripts, evaluations
-- and analyses are written only by the `voxora` Edge Function using the
-- service role, so a score can never be forged from a client.

create extension if not exists pgcrypto with schema extensions;

-- ---------------------------------------------------------------------------
-- Profiles
-- ---------------------------------------------------------------------------
create table public.profiles (
  user_id uuid primary key references auth.users (id) on delete cascade,
  full_name text not null default '' check (char_length(full_name) <= 80),
  target_role text not null default '' check (char_length(target_role) <= 100),
  college text not null default '' check (char_length(college) <= 100),
  degree text check (char_length(degree) <= 100),
  branch text not null default '' check (char_length(branch) <= 100),
  academic_year text check (char_length(academic_year) <= 40),
  graduation_year integer check (graduation_year between 1950 and 2100),
  skills text[] not null default '{}' check (cardinality(skills) <= 30),
  introduction text not null default '' check (char_length(introduction) <= 280),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- ---------------------------------------------------------------------------
-- Resumes
-- ---------------------------------------------------------------------------
create table public.resumes (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  file_name text not null check (char_length(file_name) between 1 and 200),
  storage_path text not null unique,
  file_size_bytes integer not null check (file_size_bytes between 1 and 5242880),
  role_target text not null default '' check (char_length(role_target) <= 100),
  status text not null default 'processing'
    check (status in ('processing', 'ready', 'failed')),
  summary text not null default '',
  skills text[] not null default '{}',
  projects jsonb not null default '[]',
  error_code text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index resumes_user_created_idx on public.resumes (user_id, created_at desc);

-- ---------------------------------------------------------------------------
-- Repository analyses
-- ---------------------------------------------------------------------------
create table public.repository_analyses (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  owner text not null,
  name text not null,
  url text not null,
  default_branch text not null default '',
  commit_sha text not null default '',
  summary text not null,
  stack text[] not null default '{}',
  components jsonb not null default '[]',
  talking_points text[] not null default '{}',
  files_read text[] not null default '{}',
  created_at timestamptz not null default now()
);
create index repository_analyses_user_created_idx
  on public.repository_analyses (user_id, created_at desc);

-- ---------------------------------------------------------------------------
-- Interview sessions (configuration + lifecycle)
-- ---------------------------------------------------------------------------
create table public.interview_sessions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  -- Client-generated key making "start" safe to retry.
  request_id uuid not null,
  mode text not null
    check (mode in ('viva', 'technical', 'placement', 'projectDefence')),
  topic text not null check (char_length(topic) between 1 and 120),
  difficulty text not null
    check (difficulty in ('foundational', 'intermediate', 'rigorous')),
  target_questions integer not null check (target_questions between 1 and 15),
  target_minutes integer not null check (target_minutes between 1 and 120),
  follow_up_probing boolean not null default true,
  pressure_mode boolean not null default false,
  allow_hints boolean not null default false,
  resume_id uuid references public.resumes (id) on delete set null,
  repository_id uuid references public.repository_analyses (id) on delete set null,
  status text not null default 'in_progress' check (
    status in ('in_progress', 'awaiting_evaluation', 'evaluated', 'abandoned')
  ),
  started_at timestamptz not null default now(),
  last_activity_at timestamptz not null default now(),
  completed_at timestamptz,
  duration_seconds integer not null default 0 check (duration_seconds >= 0),
  unique (user_id, request_id)
);
create index interview_sessions_user_started_idx
  on public.interview_sessions (user_id, started_at desc);
create index interview_sessions_resume_idx on public.interview_sessions (resume_id);
create index interview_sessions_repository_idx
  on public.interview_sessions (repository_id);

create table public.session_questions (
  id uuid primary key default gen_random_uuid(),
  session_id uuid not null references public.interview_sessions (id) on delete cascade,
  user_id uuid not null references auth.users (id) on delete cascade,
  position integer not null check (position >= 1),
  kind text not null check (kind in ('primary', 'follow_up')),
  prompt text not null check (char_length(prompt) between 1 and 2000),
  hint text not null default '',
  asked_at timestamptz not null default now(),
  -- One question per slot, so duplicate or concurrent requests cannot fork a
  -- session.
  unique (session_id, position)
);
create index session_questions_user_idx on public.session_questions (user_id);

create table public.session_answers (
  question_id uuid primary key references public.session_questions (id) on delete cascade,
  session_id uuid not null references public.interview_sessions (id) on delete cascade,
  user_id uuid not null references auth.users (id) on delete cascade,
  answer text not null default '' check (char_length(answer) <= 8000),
  input_mode text not null check (input_mode in ('voice', 'text', 'skipped')),
  duration_ms integer not null default 0 check (duration_ms >= 0),
  answered_at timestamptz not null default now(),
  check (input_mode = 'skipped' or char_length(btrim(answer)) > 0)
);
create index session_answers_session_idx on public.session_answers (session_id);
create index session_answers_user_idx on public.session_answers (user_id);

-- ---------------------------------------------------------------------------
-- Evaluation
-- ---------------------------------------------------------------------------
create table public.session_evaluations (
  session_id uuid primary key references public.interview_sessions (id) on delete cascade,
  user_id uuid not null references auth.users (id) on delete cascade,
  -- Mean of the rubric scores below; computed by the server, not the model.
  overall_score integer not null check (overall_score between 0 and 100),
  summary text not null,
  strengths text[] not null default '{}',
  improvements text[] not null default '{}',
  model text not null,
  created_at timestamptz not null default now()
);
create index session_evaluations_user_idx on public.session_evaluations (user_id);

create table public.rubric_scores (
  session_id uuid not null references public.session_evaluations (session_id) on delete cascade,
  user_id uuid not null references auth.users (id) on delete cascade,
  position integer not null,
  dimension text not null,
  score integer not null check (score between 0 and 100),
  rationale text not null,
  primary key (session_id, dimension)
);
create index rubric_scores_user_idx on public.rubric_scores (user_id);

create table public.answer_feedback (
  question_id uuid primary key references public.session_questions (id) on delete cascade,
  session_id uuid not null references public.session_evaluations (session_id) on delete cascade,
  user_id uuid not null references auth.users (id) on delete cascade,
  score integer not null check (score between 0 and 100),
  feedback text not null,
  stronger_answer text not null default ''
);
create index answer_feedback_session_idx on public.answer_feedback (session_id);
create index answer_feedback_user_idx on public.answer_feedback (user_id);

-- ---------------------------------------------------------------------------
-- AI usage quota: protects the project's Gemini allowance from abuse.
-- ---------------------------------------------------------------------------
create table public.ai_usage (
  user_id uuid not null references auth.users (id) on delete cascade,
  day date not null default (now() at time zone 'utc')::date,
  calls integer not null default 0,
  primary key (user_id, day)
);

create function public.consume_ai_quota(p_user uuid, p_limit integer)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_calls integer;
begin
  insert into public.ai_usage as u (user_id, day, calls)
  values (p_user, (now() at time zone 'utc')::date, 1)
  on conflict (user_id, day) do update set calls = u.calls + 1
    where u.calls < p_limit
  returning u.calls into v_calls;
  return v_calls is not null and v_calls <= p_limit;
end;
$$;

-- Writes the whole evaluation or none of it, and is safe to call twice.
create function public.save_evaluation(
  p_session uuid,
  p_user uuid,
  p_evaluation jsonb
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform 1 from public.interview_sessions
    where id = p_session and user_id = p_user
    for update;
  if not found then
    raise exception 'session_not_found';
  end if;
  if exists (
    select 1 from public.session_evaluations where session_id = p_session
  ) then
    return;
  end if;

  insert into public.session_evaluations
    (session_id, user_id, overall_score, summary, strengths, improvements, model)
  values (
    p_session,
    p_user,
    (p_evaluation ->> 'overall_score')::integer,
    p_evaluation ->> 'summary',
    array(select jsonb_array_elements_text(p_evaluation -> 'strengths')),
    array(select jsonb_array_elements_text(p_evaluation -> 'improvements')),
    p_evaluation ->> 'model'
  );

  insert into public.rubric_scores
    (session_id, user_id, position, dimension, score, rationale)
  select p_session, p_user, r.ordinality, r.value ->> 'dimension',
         (r.value ->> 'score')::integer, r.value ->> 'rationale'
  from jsonb_array_elements(p_evaluation -> 'rubric') with ordinality as r;

  insert into public.answer_feedback
    (question_id, session_id, user_id, score, feedback, stronger_answer)
  select (a.value ->> 'question_id')::uuid, p_session, p_user,
         (a.value ->> 'score')::integer, a.value ->> 'feedback',
         coalesce(a.value ->> 'stronger_answer', '')
  from jsonb_array_elements(p_evaluation -> 'answers') as a
  join public.session_questions q
    on q.id = (a.value ->> 'question_id')::uuid and q.session_id = p_session;

  update public.interview_sessions set status = 'evaluated' where id = p_session;
end;
$$;

create function public.touch_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;
create trigger profiles_touch before update on public.profiles
  for each row execute function public.touch_updated_at();
create trigger resumes_touch before update on public.resumes
  for each row execute function public.touch_updated_at();

-- ---------------------------------------------------------------------------
-- Privileges and row-level security
-- ---------------------------------------------------------------------------
revoke all on all tables in schema public from anon, authenticated;
revoke all on function public.consume_ai_quota(uuid, integer) from public, anon, authenticated;
revoke all on function public.save_evaluation(uuid, uuid, jsonb) from public, anon, authenticated;
revoke all on function public.touch_updated_at() from public, anon, authenticated;
grant all on all tables in schema public to service_role;
grant execute on function public.consume_ai_quota(uuid, integer) to service_role;
grant execute on function public.save_evaluation(uuid, uuid, jsonb) to service_role;

grant select, insert, update, delete on public.profiles to authenticated;
grant select on
  public.resumes, public.repository_analyses, public.interview_sessions,
  public.session_questions, public.session_answers, public.session_evaluations,
  public.rubric_scores, public.answer_feedback
to authenticated;
grant delete on public.repository_analyses, public.interview_sessions to authenticated;

alter table public.profiles enable row level security;
alter table public.resumes enable row level security;
alter table public.repository_analyses enable row level security;
alter table public.interview_sessions enable row level security;
alter table public.session_questions enable row level security;
alter table public.session_answers enable row level security;
alter table public.session_evaluations enable row level security;
alter table public.rubric_scores enable row level security;
alter table public.answer_feedback enable row level security;
-- No policies: only the service role may read or write usage counters.
alter table public.ai_usage enable row level security;

create policy "own profile" on public.profiles for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);
create policy "read own resumes" on public.resumes for select to authenticated
  using ((select auth.uid()) = user_id);
create policy "read own repositories" on public.repository_analyses for select to authenticated
  using ((select auth.uid()) = user_id);
create policy "delete own repositories" on public.repository_analyses for delete to authenticated
  using ((select auth.uid()) = user_id);
create policy "read own sessions" on public.interview_sessions for select to authenticated
  using ((select auth.uid()) = user_id);
create policy "delete own sessions" on public.interview_sessions for delete to authenticated
  using ((select auth.uid()) = user_id);
create policy "read own questions" on public.session_questions for select to authenticated
  using ((select auth.uid()) = user_id);
create policy "read own answers" on public.session_answers for select to authenticated
  using ((select auth.uid()) = user_id);
create policy "read own evaluations" on public.session_evaluations for select to authenticated
  using ((select auth.uid()) = user_id);
create policy "read own rubric" on public.rubric_scores for select to authenticated
  using ((select auth.uid()) = user_id);
create policy "read own answer feedback" on public.answer_feedback for select to authenticated
  using ((select auth.uid()) = user_id);

-- ---------------------------------------------------------------------------
-- Private resume storage: each user may use only the folder named by their id.
-- ---------------------------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('resumes', 'resumes', false, 5242880, array['application/pdf'])
on conflict (id) do nothing;

create policy "upload own resume" on storage.objects for insert to authenticated
  with check (
    bucket_id = 'resumes'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );
create policy "read own resume" on storage.objects for select to authenticated
  using (
    bucket_id = 'resumes'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );
create policy "delete own resume" on storage.objects for delete to authenticated
  using (
    bucket_id = 'resumes'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );
