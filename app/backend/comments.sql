create or replace function public.mod_reason(t text) returns text language plpgsql immutable set search_path = public as $$
declare n text; pat text;
begin
  t := lower(coalesce(t,''));
  if t ~ '([0-9][ -]?){8,}' then return 'phone number'; end if;
  select '(^|[^a-z])(' || string_agg(replace(w,'*','[a-z]*'),'|') || ')(?![a-z])' into pat
  from unnest(string_to_array(convert_from(decode('ZnVjayosbW90aGVyZnVjayosc2hpdCxzaGl0dHksYnVsbHNoaXQqLGFzc2hvbGUqLGFzcyxiaXRjaCosYmFzdGFyZCosY3VudCosZGljayxkaWNraGVhZCoscHVzc3ksc2x1dCosd2hvcmUqLHdhbmsqLHBvcm4qLG51ZGUsbnVkZXMsbmFrZWQsc2V4LHNleHksc2V4dGluZyxib29icyx0aXRzLGJsb3dqb2IqLGhhbmRqb2IqLGhvcm55LHBlbmlzLHZhZ2luYSxjb2NrLGN1bSxtaWxmKix4eHgsZXNjb3J0KixyYXBlLHJhcGlzdCosZmFnZ290KixuaWdnZXIqLG5pZ2dhKixyZXRhcmQqLGNodXRpeWEqLGNodXRpeWUsbWFkYXJjaG9kKixiZWhlbmNob2QqLGJoZW5jaG9kKixiaG9zZGkqLGdhYW5kKixnYW5kdSxsdW5kLHJhbmRpLGhhcmFtaSosa2FtaW5hLGthbWluZSxraWxseW91LGtpbGwgeW91cnNlbGYsa3lz','base64'),'utf8'),',')) w;
  n := regexp_replace(translate(t,'@$501!37','assoiiet'),'([a-z])\1\1+','\1','g');
  if t ~ pat or n ~ pat or t ~ '[a-z]\*+[a-z]' then return 'explicit language'; end if;
  return '';
end $$;
create or replace function public.moderate() returns trigger language plpgsql security definer set search_path = public as $$
declare d jsonb := new.data; o jsonb; cfg jsonb; r text;
begin
  if new.collection not in ('cm','reviews') or auth.uid() is null or public.is_admin() then return new; end if;
  select data into cfg from public.records where collection='set' and id='_';
  if tg_op='UPDATE' then o := old.data; end if;
  d := (d - 'ok' - 'mok') || jsonb_build_object('u', coalesce(o->>'u', case when tg_op='INSERT' then auth.uid()::text else '' end));
  if o is not null and o->>'text' = d->>'text' then
    r := case when o->>'flag'='true' then coalesce(o->>'why','explicit language') when coalesce(d->>'reply','')<>coalesce(o->>'reply','') then public.mod_reason(d->>'reply') else '' end;
    if o ? 'ok' then d := d || jsonb_build_object('ok',o->'ok'); end if;
  else r := public.mod_reason(coalesce(d->>'text','')||' '||coalesce(d->>'reply','')); end if;
  if coalesce(cfg->>'flag','true')='false' and not coalesce(o->>'flag'='true',false) then r := ''; end if;
  d := (d - 'why') || case when r<>'' then jsonb_build_object('flag',true,'why',r) else jsonb_build_object('flag',false) end;
  if jsonb_array_length(case when jsonb_typeof(d->'media')='array' then d->'media' else '[]'::jsonb end) > 0 then
    d := d || jsonb_build_object('mok', coalesce(cfg->>'med','true')='false' or coalesce(o->'media'=d->'media' and o->>'mok'='true',false));
  end if;
  new.data := d; return new;
end $$;
create or replace trigger records_moderate before insert or update on public.records for each row execute function public.moderate();
create or replace function public.owns_pg(pg text) returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.records where collection='pgs' and id=pg and data->>'owner' = 'u_'||left(auth.uid()::text,8));
$$;
drop policy "read records" on public.records;
create policy "read records" on public.records for select using (
  case when collection in ('cm','reviews') then coalesce(data->>'flag','false')<>'true' or data->>'u'=auth.uid()::text or public.is_admin()
  else collection in ('pgs','delp','delr','ann','set','cats','meta') or auth.role()='authenticated' end);
drop policy "update records" on public.records;
create policy "update records" on public.records for update to authenticated
  using ((collection not in ('set','ann','blk','cats','team','meta') and (collection not in ('cm','reviews') or data->>'u'=auth.uid()::text or public.owns_pg(data->>'pg'))) or public.is_admin())
  with check (collection not in ('set','ann','blk','cats','team','meta') or public.is_admin());
drop policy "delete records" on public.records;
create policy "delete records" on public.records for delete to authenticated
  using ((collection not in ('set','ann','blk','cats','team','meta') and (collection not in ('cm','reviews') or data->>'u'=auth.uid()::text or public.owns_pg(data->>'pg'))) or public.is_admin());
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values ('comment-media','comment-media',true,20971520,array['image/jpeg','video/mp4','video/webm','video/quicktime']) on conflict (id) do nothing;
create policy "upload own comment media" on storage.objects for insert to authenticated
  with check (bucket_id='comment-media' and (storage.foldername(name))[1]=auth.uid()::text);
create policy "delete comment media" on storage.objects for delete to authenticated
  using (bucket_id='comment-media' and ((storage.foldername(name))[1]=auth.uid()::text or public.is_admin()));
insert into public.records(collection,id,data) values
('cm','101','{"id": 101, "pg": 1, "name": "Aarav (sample)", "text": "The room looks just like the listing. Sharing a photo from my side of the room.", "ts": 1798497439639, "ex": 1, "media": [{"t": "img", "u": "https://images.pexels.com/photos/37460682/pexels-photo-37460682.jpeg?auto=compress&cs=tinysrgb&w=640"}], "mok": true}'),
('cm','102','{"id": 102, "pg": 1, "name": "Priya (sample)", "text": "Took a quick room tour video for anyone who can’t visit before joining.", "ts": 1798418239639, "ex": 1, "media": [{"t": "vid", "u": "media/room-tour.mp4"}], "mok": true}'),
('cm','103','{"id": 103, "pg": 1, "name": "Rohan (sample)", "text": "Is there a study table in every room, or only in single rooms?", "ts": 1798335439639, "ex": 1, "reply": "Every room has at least one. Single rooms have a larger table."}'),
('cm','104','{"id": 104, "pg": 2, "name": "Meher (sample)", "text": "Clean kitchen and we can use it until 10 pm. Photo attached.", "ts": 1798504639639, "ex": 1, "media": [{"t": "img", "u": "https://images.pexels.com/photos/14715829/pexels-photo-14715829.jpeg?auto=compress&cs=tinysrgb&w=640"}], "mok": true}'),
('cm','105','{"id": 105, "pg": 2, "name": "Sana (sample)", "text": "Feels safe, and the warden picks up calls even at night.", "ts": 1798259839639, "ex": 1}'),
('cm','106','{"id": 106, "pg": 3, "name": "Kabir (sample)", "text": "The desk and lamp are good for late night study. Here are two photos.", "ts": 1798461439639, "ex": 1, "media": [{"t": "img", "u": "https://images.pexels.com/photos/35236646/pexels-photo-35236646.jpeg?auto=compress&cs=tinysrgb&w=640"}, {"t": "img", "u": "https://images.pexels.com/photos/13043955/pexels-photo-13043955.jpeg?auto=compress&cs=tinysrgb&w=640"}], "mok": true}'),
('cm','107','{"id": 107, "pg": 4, "name": "Isha (sample)", "text": "Washing machine is shared, so weekends get busy.", "ts": 1798378639639, "ex": 1, "media": [{"t": "img", "u": "https://images.pexels.com/photos/10886638/pexels-photo-10886638.jpeg?auto=compress&cs=tinysrgb&w=640"}], "mok": true}'),
('cm','108','{"id": 108, "pg": 6, "name": "Dev (sample)", "text": "Ten minutes to my coaching centre by auto. Meals are on time.", "ts": 1798173439639, "ex": 1}'),
('cm','109','{"id": 109, "pg": 7, "name": "Neha (sample)", "text": "How much is the deposit, and is it returned in full?", "ts": 1798526239639, "ex": 1}'),
('cm','110','{"id": 110, "pg": 3, "name": "Test user (sample)", "text": "This place is bullshit, the owner is an a$$hole.", "ts": 1798576639639, "ex": 1, "flag": true, "why": "explicit language"}'),
('cm','111','{"id": 111, "pg": 1, "name": "Test user (sample)", "text": "Cheaper rooms with me, call 98765 00000 now.", "ts": 1798555039639, "ex": 1, "flag": true, "why": "phone number"}'),
('cm','112','{"id": 112, "pg": 4, "name": "Tanvi (sample)", "text": "View from the balcony this morning.", "ts": 1798587439639, "ex": 1, "media": [{"t": "img", "u": "https://images.pexels.com/photos/39700581/pexels-photo-39700581.jpeg?auto=compress&cs=tinysrgb&w=640"}], "mok": false}')
on conflict (collection,id) do nothing;
