-- Storage for profile photos and chat photos used by the Khidmah volunteer app.
--
-- Run once in the Supabase SQL editor (or `supabase db push`).
--
--   avatars/{auth.uid()}/avatar-<ts>.jpg          profile photos
--   chat-attachments/{conversation_id}/{uid}-<ts>.jpg   photos sent in chats
--
-- Both buckets are public-read so images load with a plain URL; paths contain
-- random UUIDs, and only the owner (avatars) or a conversation participant
-- (chat photos) can upload.

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values
  ('avatars', 'avatars', true, 5242880,
    array['image/jpeg', 'image/png', 'image/webp']),
  ('chat-attachments', 'chat-attachments', true, 10485760,
    array['image/jpeg', 'image/png', 'image/webp', 'image/gif'])
on conflict (id) do nothing;

-- ── Avatars ──────────────────────────────────────────────────────────────
drop policy if exists "avatars_public_read" on storage.objects;
create policy "avatars_public_read" on storage.objects
  for select using (bucket_id = 'avatars');

drop policy if exists "avatars_owner_insert" on storage.objects;
create policy "avatars_owner_insert" on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'avatars'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists "avatars_owner_update" on storage.objects;
create policy "avatars_owner_update" on storage.objects
  for update to authenticated
  using (
    bucket_id = 'avatars'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists "avatars_owner_delete" on storage.objects;
create policy "avatars_owner_delete" on storage.objects
  for delete to authenticated
  using (
    bucket_id = 'avatars'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

-- ── Chat photos ──────────────────────────────────────────────────────────
drop policy if exists "chat_attachments_public_read" on storage.objects;
create policy "chat_attachments_public_read" on storage.objects
  for select using (bucket_id = 'chat-attachments');

drop policy if exists "chat_attachments_participant_insert" on storage.objects;
create policy "chat_attachments_participant_insert" on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'chat-attachments'
    and exists (
      select 1
      from public.conversation_participants cp
      where cp.conversation_id::text = (storage.foldername(name))[1]
        and cp.user_id = auth.uid()
    )
  );
