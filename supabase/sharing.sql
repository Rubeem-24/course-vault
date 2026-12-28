grant select, insert, update on public.app_state to authenticated;

create table public.shares (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null default auth.uid() references auth.users on delete cascade,
  owner_email text not null default (auth.jwt()->>'email'),
  owner_name text not null,
  folder_id text not null,
  folder_name text not null,
  email text not null,
  status text not null default 'pending' check (status in ('pending','accepted','rejected')),
  unique (owner_id, folder_id, email)
);
alter table public.shares enable row level security;
revoke all on public.shares from anon, authenticated;
grant select, insert, delete on public.shares to authenticated;
grant update (status) on public.shares to authenticated;

create policy "see my shares" on public.shares for select to authenticated
  using (owner_id = auth.uid() or email = lower(auth.jwt()->>'email'));
create policy "invite" on public.shares for insert to authenticated
  with check (owner_id = auth.uid() and owner_email = auth.jwt()->>'email' and status = 'pending');
create policy "answer" on public.shares for update to authenticated
  using (email = lower(auth.jwt()->>'email'))
  with check (email = lower(auth.jwt()->>'email'));
create policy "remove" on public.shares for delete to authenticated
  using (owner_id = auth.uid());

-- Returns only the shared folder and what is inside it
create function public.shared_tree(share_id uuid) returns jsonb
language sql stable security definer set search_path = '' as $$
  with recursive s as (
    select sh.owner_id, sh.folder_id, a.data
    from public.shares sh join public.app_state a on a.user_id = sh.owner_id
    where sh.id = share_id and sh.status = 'accepted'
      and sh.email = lower(auth.jwt()->>'email')
  ), tree as (
    select f from s, jsonb_array_elements(s.data->'folders') f where f->>'id' = s.folder_id
    union
    select c from tree t, s, jsonb_array_elements(s.data->'folders') c where c->>'parent' = t.f->>'id'
  )
  select jsonb_build_object(
    'owner', s.owner_id,
    'folders', (select jsonb_agg(f) from tree),
    'files', coalesce((select jsonb_agg(x) from jsonb_array_elements(s.data->'files') x
                       where x->>'parent' in (select f->>'id' from tree)), '[]'::jsonb))
  from s where exists (select 1 from tree)
$$;

create function public.can_read_file(object_name text) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.shares sh,
      jsonb_array_elements(public.shared_tree(sh.id)->'files') f
    where sh.status = 'accepted' and sh.email = lower(auth.jwt()->>'email')
      and sh.owner_id::text = split_part(object_name, '/', 1)
      and f->>'id' = split_part(object_name, '/', 2))
$$;

revoke execute on function public.shared_tree(uuid), public.can_read_file(text) from public, anon;
grant execute on function public.shared_tree(uuid), public.can_read_file(text) to authenticated;

create policy "shared files" on storage.objects for select to authenticated
  using (bucket_id = 'files' and public.can_read_file(name));
