-- Emoji reactions on chat messages (one reaction per person per message;
-- picking another emoji replaces it). Visible to everyone in the
-- conversation; each person can only add, change or remove their own.
--
-- Safe to run more than once.

create table if not exists public.message_reactions (
  message_id      uuid not null references public.messages (id) on delete cascade,
  user_id         uuid not null default auth.uid() references auth.users (id) on delete cascade,
  conversation_id uuid not null references public.conversations (id) on delete cascade,
  emoji           text not null check (char_length(emoji) between 1 and 16),
  created_at      timestamptz not null default now(),
  primary key (message_id, user_id)
);

create index if not exists message_reactions_conversation_idx
  on public.message_reactions (conversation_id);

-- conversation_id always comes from the message itself, never the client.
create or replace function public.message_reactions_set_conversation()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  select m.conversation_id into new.conversation_id
  from public.messages m
  where m.id = new.message_id;
  if new.conversation_id is null then
    raise exception 'message not found';
  end if;
  return new;
end;
$$;

drop trigger if exists message_reactions_set_conversation on public.message_reactions;
create trigger message_reactions_set_conversation
  before insert or update on public.message_reactions
  for each row execute function public.message_reactions_set_conversation();

alter table public.message_reactions enable row level security;

drop policy if exists message_reactions_select on public.message_reactions;
create policy message_reactions_select on public.message_reactions
  for select to authenticated
  using (exists (
    select 1 from public.conversation_participants cp
    where cp.conversation_id = message_reactions.conversation_id
      and cp.user_id = auth.uid()
  ));

drop policy if exists message_reactions_insert on public.message_reactions;
create policy message_reactions_insert on public.message_reactions
  for insert to authenticated
  with check (
    user_id = auth.uid()
    and exists (
      select 1 from public.conversation_participants cp
      where cp.conversation_id = message_reactions.conversation_id
        and cp.user_id = auth.uid()
    )
  );

drop policy if exists message_reactions_update on public.message_reactions;
create policy message_reactions_update on public.message_reactions
  for update to authenticated
  using (user_id = auth.uid())
  with check (
    user_id = auth.uid()
    and exists (
      select 1 from public.conversation_participants cp
      where cp.conversation_id = message_reactions.conversation_id
        and cp.user_id = auth.uid()
    )
  );

drop policy if exists message_reactions_delete on public.message_reactions;
create policy message_reactions_delete on public.message_reactions
  for delete to authenticated
  using (user_id = auth.uid());

-- Live updates in open chats (deletes carry the full old row).
alter table public.message_reactions replica identity full;
do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'message_reactions'
  ) then
    alter publication supabase_realtime add table public.message_reactions;
  end if;
end;
$$;
