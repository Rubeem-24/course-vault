create table public.b2_files (
  id text not null,
  owner uuid not null references auth.users on delete cascade,
  size bigint not null,
  primary key (owner, id)
);
alter table public.b2_files enable row level security;  -- only the function uses it
revoke all on public.b2_files from anon, authenticated;
grant select, insert, delete on public.b2_files to service_role;

create function public.b2_total() returns bigint
language sql stable security definer set search_path = '' as $$
  select coalesce(sum(size), 0)::bigint from public.b2_files
$$;
revoke execute on function public.b2_total() from public, anon, authenticated;
grant execute on function public.b2_total() to service_role;

create or replace function public.my_usage() returns bigint
language sql stable security definer set search_path = '' as $$
  select (
    (select coalesce(sum(size), 0) from public.b2_files where owner = auth.uid())
    + (select coalesce(sum((metadata->>'size')::bigint), 0) from storage.objects
       where bucket_id = 'files' and (storage.foldername(name))[1] = auth.uid()::text)
  )::bigint
$$;
revoke execute on function public.my_usage() from public, anon;
grant execute on function public.my_usage() to authenticated;

drop policy if exists "100 MB limit" on storage.objects;
