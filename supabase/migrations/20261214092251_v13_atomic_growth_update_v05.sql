
alter table public.activities add column client_request_id uuid, add column request_payload jsonb;
alter table public.activities add constraint activities_request_pair check ((client_request_id is null) = (request_payload is null));
create unique index activities_request_idempotency on public.activities(created_by,participation_id,client_request_id) where client_request_id is not null;
grant insert(client_request_id,request_payload) on public.activities to authenticated;
-- Request payload may include private notes. Only SGA-scoped activity reads are permitted by existing RLS.
create function public.save_growth_update(p_participation_id uuid,p_request_id uuid,p_payload jsonb)
returns jsonb language plpgsql security invoker set search_path='' as $$
declare
 a_id uuid; old_payload jsonb; item jsonb; assignment uuid; obs uuid; note_id uuid;
 start_day date; end_day date; metric_status text; metric_value numeric;
begin
 if auth.uid() is null or not usi_private.has_scope(p_participation_id,true) then
   raise exception 'Participation write access required' using errcode='42501';
 end if;
 if p_request_id is null or p_payload is null or jsonb_typeof(p_payload)<>'object' or octet_length(p_payload::text)>65536 then
   raise exception 'Invalid request payload' using errcode='22023';
 end if;
 if coalesce(length(btrim(p_payload->>'summary')),0)=0 or coalesce(length(btrim(p_payload->>'source')),0)=0 or p_payload->>'occurred_on' is null then
   raise exception 'Date, summary and source required' using errcode='22023';
 end if;
 if length(p_payload->>'summary')>4000 or length(p_payload->>'source')>500 then raise exception 'Text exceeds allowed length' using errcode='22023'; end if;
 if exists(select 1 from jsonb_object_keys(p_payload) k where k not in ('occurred_on','summary','source','decisions','next_steps','participants','metrics','notes','followups','strategy','documents')) then
   raise exception 'Unknown payload field' using errcode='22023';
 end if;
 foreach item in array array[coalesce(p_payload->'metrics','[]'::jsonb),coalesce(p_payload->'notes','[]'::jsonb),coalesce(p_payload->'followups','[]'::jsonb),coalesce(p_payload->'documents','[]'::jsonb)] loop
   if jsonb_typeof(item)<>'array' or jsonb_array_length(item)>20 then raise exception 'Each collection must contain at most 20 items' using errcode='22023'; end if;
 end loop;
 -- Serialize identical request ids for safe retry, including concurrent requests.
 perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(auth.uid()::text||':'||p_participation_id::text||':'||p_request_id::text,0));
 select id,request_payload into a_id,old_payload from public.activities where created_by=auth.uid() and participation_id=p_participation_id and client_request_id=p_request_id;
 if found then
   if old_payload is distinct from p_payload then raise exception 'Request ID already used with different payload' using errcode='22023'; end if;
   return jsonb_build_object('activity_id',a_id,'replayed',true);
 end if;
 insert into public.activities(participation_id,activity_type,occurred_on,summary,decisions,next_steps,participants,source,client_request_id,request_payload)
 values(p_participation_id,'Growth session',(p_payload->>'occurred_on')::date,btrim(p_payload->>'summary'),p_payload->>'decisions',p_payload->>'next_steps',p_payload->>'participants',btrim(p_payload->>'source'),p_request_id,p_payload)
 returning id into a_id;
 for item in select value from jsonb_array_elements(coalesce(p_payload->'metrics','[]'::jsonb)) loop
   assignment:=(item->>'assignment_id')::uuid; start_day:=(item->>'period_start')::date; end_day:=(item->>'period_end')::date;
   metric_status:=item->>'status'; metric_value:=(item->>'value')::numeric;
   if not exists(select 1 from public.indicator_assignments where id=assignment and participation_id=p_participation_id) then raise exception 'Indicator assignment not in participation' using errcode='23503'; end if;
   if start_day is null or end_day is null or end_day<start_day or metric_status is null or metric_status not in ('Recorded','Missing','N/A') or (metric_status='Recorded')<>(metric_value is not null) then raise exception 'Invalid metric period/status/value' using errcode='22023'; end if;
   insert into public.metric_observations(participation_id,assignment_id,period_start,period_end) values(p_participation_id,assignment,start_day,end_day) on conflict(assignment_id,period_start,period_end) do nothing;
   select id into strict obs from public.metric_observations where assignment_id=assignment and participation_id=p_participation_id and period_start=start_day and period_end=end_day;
   insert into public.metric_observation_revisions(participation_id,observation_id,activity_id,status,value,source,change_reason)
   values(p_participation_id,obs,a_id,metric_status,metric_value,coalesce(nullif(btrim(item->>'source'),''),p_payload->>'source'),coalesce(nullif(btrim(item->>'change_reason'),''),'Growth session observation'));
 end loop;
 for item in select value from jsonb_array_elements(coalesce(p_payload->'notes','[]'::jsonb)) loop
   if coalesce(length(btrim(item->>'content')),0)=0 then raise exception 'Note content required' using errcode='22023'; end if;
   insert into public.notes(participation_id,activity_id,category,content,source) values(p_participation_id,a_id,coalesce(item->>'category','General'),item->>'content',p_payload->>'source') returning id into note_id;
   if nullif(btrim(item->>'followup_title'),'') is not null then
     insert into public.followups(participation_id,activity_id,note_id,title,owner_label,due_on) values(p_participation_id,a_id,note_id,btrim(item->>'followup_title'),item->>'owner_label',nullif(item->>'due_on','')::date);
   end if;
 end loop;
 for item in select value from jsonb_array_elements(coalesce(p_payload->'followups','[]'::jsonb)) loop
   if coalesce(length(btrim(item->>'title')),0)=0 then raise exception 'Follow-up title required' using errcode='22023'; end if;
   insert into public.followups(participation_id,activity_id,title,owner_label,due_on) values(p_participation_id,a_id,btrim(item->>'title'),item->>'owner_label',nullif(item->>'due_on','')::date);
 end loop;
 if nullif(btrim(p_payload->>'strategy'),'') is not null then
   insert into public.strategic_updates(participation_id,activity_id,effective_on,content,source) values(p_participation_id,a_id,(p_payload->>'occurred_on')::date,p_payload->>'strategy',p_payload->>'source');
 end if;
 for item in select value from jsonb_array_elements(coalesce(p_payload->'documents','[]'::jsonb)) loop
   if coalesce(length(btrim(item->>'title')),0)=0 then raise exception 'Document title required' using errcode='22023'; end if;
   insert into public.document_links(participation_id,activity_id,title,url,category,source) values(p_participation_id,a_id,item->>'title',item->>'url',item->>'category',p_payload->>'source');
 end loop;
 return jsonb_build_object('activity_id',a_id,'replayed',false);
end $$;
revoke all on function public.save_growth_update(uuid,uuid,jsonb) from public,anon,authenticated;
grant execute on function public.save_growth_update(uuid,uuid,jsonb) to authenticated;
comment on function public.save_growth_update(uuid,uuid,jsonb) is 'Atomic, idempotent SGA Growth Update. SECURITY INVOKER; RLS and participation FKs remain in force.';
