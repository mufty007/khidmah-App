-- The guardian email flow already lives on waiver_guardian_requests
-- (student_signed_name, token_hash, request-guardian-waiver). This adds
-- staff and volunteer notifications after the parent authorizes the waiver.

create or replace function public.submit_guardian_waiver(
  p_token text,
  p_guardian_name text,
  p_student_name text,
  p_agreed boolean
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_request public.waiver_guardian_requests%rowtype;
  v_waiver public.waivers%rowtype;
  v_profile_name text;
  v_expires timestamptz;
  v_guardian_name text;
  v_student_name text;
  v_user_id uuid;
  staff record;
begin
  if p_token is null or length(trim(p_token)) < 16 then
    return jsonb_build_object('success', false, 'error', 'not_found');
  end if;

  if coalesce(p_agreed, false) is not true then
    return jsonb_build_object('success', false, 'error', 'must_agree');
  end if;

  v_guardian_name := trim(coalesce(p_guardian_name, ''));
  v_student_name := trim(coalesce(p_student_name, ''));

  if length(v_guardian_name) < 2 then
    return jsonb_build_object('success', false, 'error', 'guardian_name');
  end if;

  if length(v_student_name) < 2 then
    return jsonb_build_object('success', false, 'error', 'student_name');
  end if;

  select * into v_request
  from public.waiver_guardian_requests
  where token_hash = public.hash_guardian_waiver_token(trim(p_token))
  for update;

  if not found then
    return jsonb_build_object('success', false, 'error', 'not_found');
  end if;

  if v_request.status = 'signed' then
    return jsonb_build_object('success', true, 'already_signed', true);
  end if;

  if v_request.status <> 'pending' then
    return jsonb_build_object('success', false, 'error', 'cancelled');
  end if;

  if v_request.expires_at < now() then
    return jsonb_build_object('success', false, 'error', 'expired');
  end if;

  select * into v_waiver
  from public.waivers
  where id = v_request.waiver_id;

  if v_waiver.id is null or v_waiver.is_active is not true or v_waiver.requires_guardian is not true
     or v_waiver.version <> v_request.waiver_version then
    return jsonb_build_object('success', false, 'error', 'unavailable');
  end if;

  select p.full_name, p.user_id into v_profile_name, v_user_id
  from public.volunteer_profiles vp
  join public.profiles p on p.id = vp.profile_id
  where vp.id = v_request.volunteer_profile_id;

  if public.normalize_person_name(v_student_name) <> public.normalize_person_name(v_request.student_signed_name)
     and public.normalize_person_name(v_student_name) <> public.normalize_person_name(coalesce(v_profile_name, '')) then
    return jsonb_build_object('success', false, 'error', 'student_mismatch');
  end if;

  v_expires := case
    when v_waiver.expiry_months is not null
      then now() + make_interval(days => v_waiver.expiry_months * 30)
    else null
  end;

  insert into public.waiver_signatures (
    waiver_id,
    waiver_version,
    organization_id,
    volunteer_profile_id,
    signed_name,
    guardian_name,
    guardian_email,
    expires_at,
    user_agent
  ) values (
    v_request.waiver_id,
    v_request.waiver_version,
    v_request.organization_id,
    v_request.volunteer_profile_id,
    v_request.student_signed_name,
    v_guardian_name,
    v_request.guardian_email,
    v_expires,
    'guardian-email-consent'
  )
  on conflict (waiver_id, waiver_version, volunteer_profile_id) do update
    set guardian_name = excluded.guardian_name,
        guardian_email = excluded.guardian_email,
        signed_name = excluded.signed_name,
        signed_at = now(),
        expires_at = excluded.expires_at,
        user_agent = excluded.user_agent;

  update public.waiver_guardian_requests
  set status = 'signed',
      signed_at = now(),
      guardian_name = v_guardian_name,
      updated_at = now()
  where id = v_request.id;

  if v_user_id is not null then
    insert into public.notifications (user_id, organization_id, type, title, message, link)
    values (
      v_user_id,
      v_request.organization_id,
      'waiver_signed',
      'Parent signed your waiver',
      v_guardian_name || ' authorized ' || v_waiver.title || '.',
      '/volunteer/profile/onboarding'
    );
  end if;

  for staff in
    select distinct ur.user_id, ur.role
    from public.user_roles ur
    where ur.organization_id = v_request.organization_id
      and ur.role in ('admin'::public.app_role, 'coordinator'::public.app_role)
  loop
    insert into public.notifications (user_id, organization_id, type, title, message, link)
    values (
      staff.user_id,
      v_request.organization_id,
      'waiver_signed',
      'Guardian waiver signed',
      v_guardian_name || ' authorized ' || v_waiver.title || ' for ' || v_request.student_signed_name || '.',
      case
        when staff.role = 'coordinator'::public.app_role then '/coordinator/onboarding'
        else '/admin/onboarding'
      end
    );
  end loop;

  return jsonb_build_object('success', true, 'already_signed', false);
end;
$$;

revoke all on function public.submit_guardian_waiver(text, text, text, boolean) from public;
grant execute on function public.submit_guardian_waiver(text, text, text, boolean) to anon, authenticated;
