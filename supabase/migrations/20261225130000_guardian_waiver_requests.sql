-- Guardian waivers cannot be completed by typing a parent name.
-- The student sends a request; the parent opens an email link and signs.
-- Safe to run more than once.

create extension if not exists pgcrypto;

create table if not exists public.waiver_guardian_requests (
  id uuid primary key default gen_random_uuid(),
  waiver_id uuid not null references public.waivers (id) on delete cascade,
  waiver_version integer not null,
  organization_id uuid not null references public.organizations (id) on delete cascade,
  volunteer_profile_id uuid not null references public.volunteer_profiles (id) on delete cascade,
  student_name text not null,
  guardian_email text not null,
  token_hash text not null unique,
  status text not null default 'pending'
    check (status in ('pending', 'signed', 'cancelled', 'expired')),
  expires_at timestamptz not null,
  signed_at timestamptz,
  guardian_name text,
  created_at timestamptz not null default now()
);

create index if not exists waiver_guardian_requests_volunteer_idx
  on public.waiver_guardian_requests (volunteer_profile_id, waiver_id, status);

grant select on public.waiver_guardian_requests to authenticated;
grant all on public.waiver_guardian_requests to service_role;

alter table public.waiver_guardian_requests enable row level security;

drop policy if exists "Volunteers view own guardian waiver requests"
  on public.waiver_guardian_requests;
create policy "Volunteers view own guardian waiver requests"
on public.waiver_guardian_requests
for select
to authenticated
using (
  volunteer_profile_id in (
    select public.get_user_volunteer_profile_ids(auth.uid())
  )
);

drop policy if exists "Staff view org guardian waiver requests"
  on public.waiver_guardian_requests;
create policy "Staff view org guardian waiver requests"
on public.waiver_guardian_requests
for select
to authenticated
using (
  public.is_super_admin(auth.uid())
  or public.has_role(auth.uid(), 'admin'::public.app_role, organization_id)
  or public.has_role(auth.uid(), 'coordinator'::public.app_role, organization_id)
);

-- Students can still sign waivers that do not need a parent.
-- Guardian waivers are signed only after the parent authorizes the email link.
drop policy if exists "Volunteers sign waivers" on public.waiver_signatures;
create policy "Volunteers sign waivers"
on public.waiver_signatures
for insert
to authenticated
with check (
  volunteer_profile_id in (
    select public.get_user_volunteer_profile_ids(auth.uid())
  )
  and not exists (
    select 1
    from public.waivers w
    where w.id = waiver_id
      and w.requires_guardian
  )
);
