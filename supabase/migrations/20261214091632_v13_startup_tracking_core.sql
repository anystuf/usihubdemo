
create schema usi_private;
revoke all on schema usi_private from public, anon, authenticated;

create table public.startups (
 id uuid primary key default gen_random_uuid(), code text not null unique, name text not null check(length(trim(name))>0),
 description text, industry text, stage text, region text, founded_on date, product text, market text, business_model text, website text,
 is_synthetic boolean not null default false, created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table public.people (
 id uuid primary key default gen_random_uuid(), code text not null unique, display_name text not null, created_at timestamptz not null default now()
);
create table public.startup_members (
 startup_id uuid not null references public.startups(id), person_id uuid not null references public.people(id),
 member_role text not null, started_on date not null, ended_on date, primary key(startup_id,person_id,member_role,started_on),
 check(ended_on is null or ended_on>=started_on)
);
create table public.programs (id uuid primary key default gen_random_uuid(), code text not null unique, name text not null);
create table public.cohorts (
 id uuid primary key default gen_random_uuid(), program_id uuid not null references public.programs(id), code text not null,
 name text not null, starts_on date, planned_end date, unique(program_id,code), check(planned_end is null or starts_on is null or planned_end>=starts_on)
);
create table public.participations (
 id uuid primary key default gen_random_uuid(), code text not null unique, startup_id uuid not null references public.startups(id),
 cohort_id uuid not null references public.cohorts(id), status text not null default 'Unknown' check(status in ('Active','Completed','Dropped','Paused','Unknown')),
 starts_on date, ended_on date, exit_reason text, exit_type text, status_source text not null check(length(trim(status_source))>0),
 created_at timestamptz not null default now(), updated_at timestamptz not null default now(), unique(startup_id,cohort_id),
 check(ended_on is null or starts_on is null or ended_on>=starts_on),
 check(status not in ('Completed','Dropped') or ended_on is not null),
 check(status in ('Completed','Dropped') or ended_on is null),
 check(status<>'Dropped' or (nullif(trim(exit_reason),'') is not null and nullif(trim(exit_type),'') is not null))
);
create table public.access_grants (
 user_id uuid not null references auth.users(id) on delete cascade, participation_id uuid not null references public.participations(id),
 role text not null check(role in ('sga','manager')), granted_at timestamptz not null default now(), primary key(user_id,participation_id)
);
create table public.lifecycle_events (
 id uuid primary key default gen_random_uuid(), participation_id uuid not null references public.participations(id), previous_status text,
 new_status text not null check(new_status in ('Active','Completed','Dropped','Paused','Unknown')), event_date date not null,
 reason text, exit_type text, source text not null, created_by uuid default auth.uid() references auth.users(id) on delete set null,
 created_at timestamptz not null default now()
);
create table public.activities (
 id uuid primary key default gen_random_uuid(), participation_id uuid not null references public.participations(id), activity_type text not null,
 occurred_on date not null, summary text not null check(length(trim(summary))>0), decisions text, next_steps text,
 participants text, source text not null check(length(trim(source))>0), created_by uuid default auth.uid() references auth.users(id) on delete set null,
 created_at timestamptz not null default now(), unique(id,participation_id)
);
create table public.objectives (
 id uuid primary key default gen_random_uuid(), participation_id uuid not null references public.participations(id), title text not null,
 status text not null default 'Open' check(status in ('Open','In progress','Completed','Archived')), target_date date,
 created_by uuid default auth.uid() references auth.users(id) on delete set null, created_at timestamptz not null default now(), unique(id,participation_id)
);
create table public.key_results (
 id uuid primary key default gen_random_uuid(), participation_id uuid not null references public.participations(id), objective_id uuid not null,
 title text not null, target numeric, unit text, status text not null default 'Open' check(status in ('Open','In progress','Completed','Archived')),
 created_by uuid default auth.uid() references auth.users(id) on delete set null, created_at timestamptz not null default now(),
 foreign key(objective_id,participation_id) references public.objectives(id,participation_id)
);
create table public.indicator_definitions (
 id uuid primary key default gen_random_uuid(), code text not null unique, name text not null, unit text not null,
 description text, active boolean not null default true
);
create table public.indicator_assignments (
 id uuid primary key default gen_random_uuid(), participation_id uuid not null references public.participations(id),
 definition_id uuid not null references public.indicator_definitions(id), target numeric, pinned boolean not null default false,
 created_by uuid default auth.uid() references auth.users(id) on delete set null, created_at timestamptz not null default now(),
 unique(participation_id,definition_id), unique(id,participation_id)
);
create table public.metric_observations (
 id uuid primary key default gen_random_uuid(), participation_id uuid not null references public.participations(id), assignment_id uuid not null,
 period_start date not null, period_end date not null, created_by uuid default auth.uid() references auth.users(id) on delete set null,
 created_at timestamptz not null default now(), unique(assignment_id,period_start,period_end), unique(id,participation_id),
 foreign key(assignment_id,participation_id) references public.indicator_assignments(id,participation_id), check(period_end>=period_start)
);
create table public.metric_observation_revisions (
 id uuid primary key default gen_random_uuid(), participation_id uuid not null references public.participations(id), observation_id uuid not null,
 activity_id uuid, status text not null check(status in ('Recorded','Missing','N/A')), value numeric,
 source text not null check(length(trim(source))>0), change_reason text not null check(length(trim(change_reason))>0),
 created_by uuid default auth.uid() references auth.users(id) on delete set null, created_at timestamptz not null default clock_timestamp(),
 foreign key(observation_id,participation_id) references public.metric_observations(id,participation_id),
 foreign key(activity_id,participation_id) references public.activities(id,participation_id),
 check((status='Recorded' and value is not null and value::text not in ('NaN','Infinity','-Infinity')) or (status in ('Missing','N/A') and value is null))
);
create table public.strategic_updates (
 id uuid primary key default gen_random_uuid(), participation_id uuid not null references public.participations(id), activity_id uuid,
 effective_on date not null, content text not null, source text not null, created_by uuid default auth.uid() references auth.users(id) on delete set null,
 created_at timestamptz not null default now(), foreign key(activity_id,participation_id) references public.activities(id,participation_id)
);
create table public.notes (
 id uuid primary key default gen_random_uuid(), participation_id uuid not null references public.participations(id), activity_id uuid,
 category text not null check(category in ('General','Challenge','Support need','Internal')), content text not null, source text not null,
 created_by uuid default auth.uid() references auth.users(id) on delete set null, created_at timestamptz not null default now(), unique(id,participation_id),
 foreign key(activity_id,participation_id) references public.activities(id,participation_id)
);
create table public.followups (
 id uuid primary key default gen_random_uuid(), participation_id uuid not null references public.participations(id), activity_id uuid, note_id uuid,
 title text not null, owner_label text, due_on date, status text not null default 'Open' check(status in ('Open','In progress','Done','Cancelled')),
 outcome text, created_by uuid default auth.uid() references auth.users(id) on delete set null, created_at timestamptz not null default now(),
 foreign key(activity_id,participation_id) references public.activities(id,participation_id),
 foreign key(note_id,participation_id) references public.notes(id,participation_id)
);
create table public.document_links (
 id uuid primary key default gen_random_uuid(), participation_id uuid not null references public.participations(id), activity_id uuid,
 title text not null, url text not null check(url ~ '^https://[^[:space:]]+$'), category text, source text not null,
 created_by uuid default auth.uid() references auth.users(id) on delete set null, created_at timestamptz not null default now(),
 foreign key(activity_id,participation_id) references public.activities(id,participation_id)
);
create table public.import_batches (
 id uuid primary key default gen_random_uuid(), file_name text not null, status text not null check(status in ('Validated','Committed','Rejected')),
 row_count integer not null check(row_count>=0), summary jsonb not null default '{}'::jsonb,
 created_by uuid default auth.uid() references auth.users(id) on delete set null, created_at timestamptz not null default now()
);
create table public.audit_logs (
 id bigint generated always as identity primary key, table_name text not null, operation text not null, record_id text,
 actor_id uuid, occurred_at timestamptz not null default clock_timestamp(), before_row jsonb, after_row jsonb
);
-- Scope checks use only the caller's own grants, without security-definer bypass.
create function usi_private.has_scope(p uuid, write_access boolean default false) returns boolean
 language sql stable security invoker set search_path='' as $$
 select exists(select 1 from public.access_grants g where g.user_id=(select auth.uid()) and g.participation_id=p and (not write_access or g.role='sga'));
 $$;
revoke all on function usi_private.has_scope(uuid,boolean) from public, anon, authenticated;
grant usage on schema usi_private to authenticated;
grant execute on function usi_private.has_scope(uuid,boolean) to authenticated;
-- Shared masters, access assignments, lifecycle and imports are administrator-managed initially.
do $$ declare t text; begin
 foreach t in array array['startups','people','startup_members','programs','cohorts','participations','access_grants','lifecycle_events','activities','objectives','key_results','indicator_definitions','indicator_assignments','metric_observations','metric_observation_revisions','strategic_updates','notes','followups','document_links','import_batches','audit_logs'] loop
 execute format('alter table public.%I enable row level security',t);
 execute format('revoke all on table public.%I from public, anon, authenticated',t);
 end loop;
end $$;
grant select on public.access_grants to authenticated;
create policy own_grants on public.access_grants for select to authenticated using(user_id=(select auth.uid()));
grant select on public.startups,public.participations,public.programs,public.cohorts,public.indicator_definitions,public.people,public.startup_members to authenticated;
create policy scoped_participation on public.participations for select to authenticated using(usi_private.has_scope(id));
create policy scoped_startup on public.startups for select to authenticated using(exists(select 1 from public.participations p where p.startup_id=startups.id));
create policy scoped_cohort on public.cohorts for select to authenticated using(exists(select 1 from public.participations p where p.cohort_id=cohorts.id));
create policy scoped_program on public.programs for select to authenticated using(exists(select 1 from public.cohorts c where c.program_id=programs.id));
create policy staff_indicator_catalog on public.indicator_definitions for select to authenticated using(exists(select 1 from public.access_grants));
create policy scoped_members on public.startup_members for select to authenticated using(exists(select 1 from public.participations p where p.startup_id=startup_members.startup_id and usi_private.has_scope(p.id,true)));
create policy scoped_people on public.people for select to authenticated using(exists(select 1 from public.startup_members m where m.person_id=people.id));
-- Manager sees safe progress records; sensitive narratives, lifecycle reasons, notes, tasks and documents SGA only.
do $$ declare t text; begin
 foreach t in array array['objectives','key_results','indicator_assignments','metric_observations','metric_observation_revisions','strategic_updates'] loop
 execute format('grant select on public.%I to authenticated',t);
 execute format('create policy scoped_read on public.%I for select to authenticated using(usi_private.has_scope(participation_id))',t);
 end loop;
 foreach t in array array['activities','notes','followups','document_links','lifecycle_events'] loop
 execute format('grant select on public.%I to authenticated',t);
 execute format('create policy assigned_read on public.%I for select to authenticated using(usi_private.has_scope(participation_id,true))',t);
 end loop;
 foreach t in array array['activities','objectives','key_results','indicator_assignments','metric_observations','metric_observation_revisions','strategic_updates','notes','followups','document_links'] loop
 execute format('create policy assigned_insert on public.%I for insert to authenticated with check(usi_private.has_scope(participation_id,true) and created_by=(select auth.uid()))',t);
 end loop;
 foreach t in array array['objectives','key_results','indicator_assignments','followups'] loop
 execute format('create policy assigned_update on public.%I for update to authenticated using(usi_private.has_scope(participation_id,true)) with check(usi_private.has_scope(participation_id,true))',t);
 end loop;
end $$;
-- Avoid exposing exit details or sensitive strategy source to managers: participation exit fields are administrator-only in API.
revoke select on public.participations from authenticated;
grant select(id,code,startup_id,cohort_id,status,starts_on,ended_on,created_at,updated_at) on public.participations to authenticated;
grant insert(participation_id,activity_type,occurred_on,summary,decisions,next_steps,participants,source) on public.activities to authenticated;
grant insert(participation_id,title,status,target_date) on public.objectives to authenticated;
grant insert(participation_id,objective_id,title,target,unit,status) on public.key_results to authenticated;
grant insert(participation_id,definition_id,target,pinned) on public.indicator_assignments to authenticated;
grant insert(participation_id,assignment_id,period_start,period_end) on public.metric_observations to authenticated;
grant insert(participation_id,observation_id,activity_id,status,value,source,change_reason) on public.metric_observation_revisions to authenticated;
grant insert(participation_id,activity_id,effective_on,content,source) on public.strategic_updates to authenticated;
grant insert(participation_id,activity_id,category,content,source) on public.notes to authenticated;
grant insert(participation_id,activity_id,note_id,title,owner_label,due_on,status,outcome) on public.followups to authenticated;
grant insert(participation_id,activity_id,title,url,category,source) on public.document_links to authenticated;
grant update(title,status,target_date) on public.objectives to authenticated;
grant update(title,target,unit,status) on public.key_results to authenticated;
grant update(target,pinned) on public.indicator_assignments to authenticated;
grant update(title,owner_label,due_on,status,outcome) on public.followups to authenticated;
-- Audit is written by database triggers only, in a private, non-exposed function.
create function usi_private.audit_change() returns trigger language plpgsql security definer set search_path='' as $$
begin
 insert into public.audit_logs(table_name,operation,record_id,actor_id,before_row,after_row)
 values(tg_table_name,tg_op,coalesce(to_jsonb(new)->>'id',to_jsonb(old)->>'id'),auth.uid(),
 case when tg_op in ('UPDATE','DELETE') then to_jsonb(old) end,case when tg_op in ('INSERT','UPDATE') then to_jsonb(new) end);
 return coalesce(new,old);
end $$;
revoke all on function usi_private.audit_change() from public, anon, authenticated;
create function usi_private.lifecycle_change() returns trigger language plpgsql security invoker set search_path='' as $$
begin
 if tg_op='INSERT' or old.status is distinct from new.status then
 insert into public.lifecycle_events(participation_id,previous_status,new_status,event_date,reason,exit_type,source)
 values(new.id,case when tg_op='UPDATE' then old.status end,new.status,coalesce(new.ended_on,current_date),new.exit_reason,new.exit_type,new.status_source);
 end if;
 return new;
end $$;
revoke all on function usi_private.lifecycle_change() from public, anon, authenticated;
create trigger participation_lifecycle after insert or update on public.participations for each row execute function usi_private.lifecycle_change();
create function usi_private.touch_updated_at() returns trigger language plpgsql set search_path='' as $$ begin new.updated_at=now(); return new; end $$;
revoke all on function usi_private.touch_updated_at() from public, anon, authenticated;
create trigger touch_startup before update on public.startups for each row execute function usi_private.touch_updated_at();
create trigger touch_participation before update on public.participations for each row execute function usi_private.touch_updated_at();
do $$ declare t text; begin
 foreach t in array array['startups','people','startup_members','programs','cohorts','participations','access_grants','lifecycle_events','activities','objectives','key_results','indicator_definitions','indicator_assignments','metric_observations','metric_observation_revisions','strategic_updates','notes','followups','document_links','import_batches'] loop
 execute format('create trigger audit_row_change after insert or update or delete on public.%I for each row execute function usi_private.audit_change()',t);
 end loop;
 foreach t in array array['lifecycle_events','activities','objectives','key_results','indicator_assignments','metric_observations','metric_observation_revisions','strategic_updates','notes','followups','document_links'] loop
 execute format('create index on public.%I(participation_id)',t);
 end loop;
end $$;
create index on public.participations(cohort_id);
create index on public.access_grants(participation_id);
create index on public.startup_members(person_id);
create index on public.key_results(objective_id,participation_id);
create index on public.indicator_assignments(definition_id);
create index on public.metric_observations(assignment_id,participation_id);
create index on public.metric_observation_revisions(observation_id,created_at desc,id desc);
create index on public.metric_observation_revisions(activity_id,participation_id);
create index on public.strategic_updates(activity_id,participation_id);
create index on public.notes(activity_id,participation_id);
create index on public.followups(activity_id,participation_id);
create index on public.followups(note_id,participation_id);
create index on public.document_links(activity_id,participation_id);
create view public.latest_metric_values with (security_invoker=true) as
 select o.id as observation_id,o.participation_id,o.assignment_id,o.period_start,o.period_end,
 r.id as revision_id,coalesce(r.status,'Missing') as status,r.value,r.created_at as recorded_at
 from public.metric_observations o left join lateral
 (select id,status,value,created_at from public.metric_observation_revisions where observation_id=o.id order by created_at desc,id desc limit 1) r on true;
revoke all on public.latest_metric_values from public,anon,authenticated;
grant select on public.latest_metric_values to authenticated;
comment on schema public is 'USI V1-3 development sandbox; M04 proposed schema, pending team alignment. Synthetic data only.';
