-- Volunteers cannot read other people's roles, so training and onboarding
-- submissions notify admins and coordinators through this function.
-- Safe to run more than once.

create or replace function public.notify_org_staff(
  _organization_id uuid,
  _title text,
  _message text,
  _type text,
  _admin_link text,
  _coordinator_link text default null
)
returns integer
language plpgsql
security definer
set search_path = public
as $$
declare
  inserted integer := 0;
  staff record;
  allowed boolean := false;
begin
  if auth.uid() is null then
    raise exception 'Not signed in';
  end if;

  if _organization_id is null
     or coalesce(trim(_title), '') = ''
     or coalesce(trim(_message), '') = ''
     or coalesce(trim(_type), '') = '' then
    raise exception 'Notification is incomplete';
  end if;

  select exists (
    select 1
    from public.organization_volunteers ov
    join public.volunteer_profiles vp on vp.id = ov.volunteer_profile_id
    join public.profiles p on p.id = vp.profile_id
    where p.user_id = auth.uid()
      and ov.organization_id = _organization_id
      and ov.status = 'active'
  ) or exists (
    select 1
    from public.volunteer_profiles vp
    join public.profiles p on p.id = vp.profile_id
    where p.user_id = auth.uid()
      and vp.organization_id = _organization_id
  ) or public.is_super_admin(auth.uid())
    or public.has_role(auth.uid(), 'admin'::public.app_role, _organization_id)
    or public.has_role(auth.uid(), 'coordinator'::public.app_role, _organization_id)
  into allowed;

  if not allowed then
    raise exception 'Not a member of this organization';
  end if;

  for staff in
    select distinct ur.user_id, ur.role
    from public.user_roles ur
    where ur.organization_id = _organization_id
      and ur.role in ('admin'::public.app_role, 'coordinator'::public.app_role)
      and ur.user_id is distinct from auth.uid()
  loop
    insert into public.notifications (
      user_id, organization_id, type, title, message, link
    ) values (
      staff.user_id,
      _organization_id,
      _type,
      _title,
      _message,
      case
        when staff.role = 'coordinator'::public.app_role
          then coalesce(nullif(trim(_coordinator_link), ''), _admin_link)
        else _admin_link
      end
    );
    inserted := inserted + 1;
  end loop;

  return inserted;
end;
$$;

revoke all on function public.notify_org_staff(uuid, text, text, text, text, text) from public, anon;
grant execute on function public.notify_org_staff(uuid, text, text, text, text, text) to authenticated;
