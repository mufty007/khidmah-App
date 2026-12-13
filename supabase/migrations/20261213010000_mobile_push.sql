-- Mobile push notifications (Firebase Cloud Messaging) for the Khidmah apps.
--
-- How it works:
--   1. The app registers each phone with register_push_device() after sign-in
--      (and calls unregister_push_device() on sign-out).
--   2. Every row inserted into public.notifications fires a trigger that calls
--      the send-fcm-push Edge Function through pg_net, but only when the
--      recipient has at least one registered phone.
--   3. send-fcm-push loads the notification and sends it to the phones via
--      FCM. It honours the user's notification_preferences toggles.
--
-- Web push for the web app (send-message-notification, send-push-batch, ...)
-- is untouched: those use browser subscriptions, not these phone tokens.
--
-- Safe to run more than once.

create extension if not exists pg_net with schema extensions;

-- ---------------------------------------------------------------- devices --

create table if not exists public.push_devices (
  token        text primary key,
  user_id      uuid not null references auth.users (id) on delete cascade,
  platform     text not null default 'android'
               check (platform in ('android', 'ios', 'web')),
  app          text not null default 'volunteer',
  created_at   timestamptz not null default now(),
  last_seen_at timestamptz not null default now()
);

create index if not exists push_devices_user_id_idx
  on public.push_devices (user_id);

alter table public.push_devices enable row level security;

drop policy if exists push_devices_select_own on public.push_devices;
create policy push_devices_select_own on public.push_devices
  for select to authenticated
  using (user_id = auth.uid());

-- Writes go through these functions: a phone's token has to move to whoever
-- signs in on it next, which a plain RLS upsert can't do.
create or replace function public.register_push_device(
  p_token    text,
  p_platform text default 'android',
  p_app      text default 'volunteer'
) returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if auth.uid() is null then
    raise exception 'not authenticated';
  end if;
  if p_token is null or length(p_token) < 20 or length(p_token) > 4096 then
    raise exception 'invalid push token';
  end if;

  insert into public.push_devices (token, user_id, platform, app, last_seen_at)
  values (
    p_token,
    auth.uid(),
    case when p_platform in ('android', 'ios', 'web') then p_platform else 'android' end,
    coalesce(nullif(p_app, ''), 'volunteer'),
    now()
  )
  on conflict (token) do update
    set user_id      = excluded.user_id,
        platform     = excluded.platform,
        app          = excluded.app,
        last_seen_at = now();
end;
$$;

create or replace function public.unregister_push_device(p_token text)
returns void
language sql
security definer
set search_path = public
as $$
  delete from public.push_devices
  where token = p_token and user_id = auth.uid();
$$;

revoke all on function public.register_push_device(text, text, text) from public, anon;
grant execute on function public.register_push_device(text, text, text) to authenticated;
revoke all on function public.unregister_push_device(text) from public, anon;
grant execute on function public.unregister_push_device(text) to authenticated;

-- ---------------------------------------------- trigger -> Edge Function --

-- Shared secret so only this trigger can call send-fcm-push. It is generated
-- here, kept in Vault, and checked by the function through
-- verify_push_dispatch_secret(), so it never has to be copied anywhere.
do $$
begin
  if not exists (select 1 from vault.secrets where name = 'push_dispatch_secret') then
    perform vault.create_secret(
      replace(gen_random_uuid()::text || gen_random_uuid()::text, '-', ''),
      'push_dispatch_secret',
      'Authenticates notifications trigger -> send-fcm-push Edge Function'
    );
  end if;
end;
$$;

create or replace function public.verify_push_dispatch_secret(p_secret text)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from vault.decrypted_secrets
    where name = 'push_dispatch_secret' and decrypted_secret = p_secret
  );
$$;

revoke all on function public.verify_push_dispatch_secret(text) from public, anon, authenticated;
grant execute on function public.verify_push_dispatch_secret(text) to service_role;

create or replace function public.dispatch_mobile_push()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_secret text;
begin
  -- Most recipients have no phone registered: skip the HTTP call entirely.
  if new.user_id is null
     or not exists (select 1 from public.push_devices d where d.user_id = new.user_id) then
    return new;
  end if;

  select decrypted_secret into v_secret
  from vault.decrypted_secrets
  where name = 'push_dispatch_secret'
  limit 1;
  if v_secret is null then
    return new;
  end if;

  perform net.http_post(
    url := 'https://asyiroquvrvbixhnxwbx.supabase.co/functions/v1/send-fcm-push',
    body := jsonb_build_object('notification_id', new.id),
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'x-push-secret', v_secret
    ),
    timeout_milliseconds := 10000
  );
  return new;
exception when others then
  -- Never let push problems block creating the notification itself.
  raise warning 'dispatch_mobile_push: %', sqlerrm;
  return new;
end;
$$;

drop trigger if exists notifications_dispatch_mobile_push on public.notifications;
create trigger notifications_dispatch_mobile_push
  after insert on public.notifications
  for each row execute function public.dispatch_mobile_push();
