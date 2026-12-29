-- AfriPlay: registo inicial de visualizações válidas
-- Requer Supabase Auth. Não gera ganhos automaticamente.
-- Uma visualização só é contabilizada após pelo menos 30 segundos,
-- conteúdo aprovado, utilizador autenticado e sem auto-visualização.
-- Limite: uma visualização por utilizador/conteúdo a cada 24 horas.

create table if not exists public.afriplay_view_sessions (
  id uuid primary key default gen_random_uuid(),
  viewer_id uuid not null references auth.users(id) on delete cascade,
  content_id uuid not null references public.afriplay_contents(id) on delete cascade,
  started_at timestamptz not null default now(),
  completed_at timestamptz,
  counted boolean not null default false
);

create index if not exists afriplay_view_sessions_viewer_content
  on public.afriplay_view_sessions(viewer_id, content_id, started_at desc);

alter table public.afriplay_view_sessions enable row level security;
-- Sem políticas para acesso directo: operações apenas pelas funções abaixo.

create or replace function public.afriplay_start_view(p_content_id uuid)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_viewer uuid := auth.uid();
  v_creator uuid;
  v_session uuid;
begin
  if v_viewer is null then
    raise exception 'É necessário iniciar sessão para registar uma visualização.';
  end if;

  select creator_id into v_creator
  from public.afriplay_contents
  where id = p_content_id and status = 'approved';

  if v_creator is null then
    raise exception 'Conteúdo não encontrado ou ainda não aprovado.';
  end if;

  if v_creator = v_viewer then
    raise exception 'O criador não pode contar visualizações do próprio conteúdo.';
  end if;

  insert into public.afriplay_view_sessions(viewer_id, content_id)
  values (v_viewer, p_content_id)
  returning id into v_session;

  return v_session;
end;
$$;

create or replace function public.afriplay_complete_view(p_session_id uuid)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
declare
  v_viewer uuid := auth.uid();
  v_session public.afriplay_view_sessions%rowtype;
  v_creator uuid;
begin
  if v_viewer is null then
    raise exception 'É necessário iniciar sessão.';
  end if;

  select * into v_session
  from public.afriplay_view_sessions
  where id = p_session_id and viewer_id = v_viewer
  for update;

  if not found then
    raise exception 'Sessão de visualização inválida.';
  end if;

  if v_session.counted then
    return false;
  end if;

  if now() < v_session.started_at + interval '30 seconds' then
    raise exception 'A visualização ainda não atingiu 30 segundos.';
  end if;

  select creator_id into v_creator
  from public.afriplay_contents
  where id = v_session.content_id and status = 'approved';

  if v_creator is null or v_creator = v_viewer then
    raise exception 'Esta visualização não é elegível.';
  end if;

  if exists (
    select 1
    from public.afriplay_view_events
    where viewer_id = v_viewer
      and content_id = v_session.content_id
      and viewed_at > now() - interval '24 hours'
      and counted = true
  ) then
    update public.afriplay_view_sessions
    set completed_at = now()
    where id = p_session_id;
    return false;
  end if;

  insert into public.afriplay_view_events(content_id, viewer_id, counted)
  values (v_session.content_id, v_viewer, true);

  update public.afriplay_view_sessions
  set completed_at = now(), counted = true
  where id = p_session_id;

  return true;
end;
$$;

revoke all on function public.afriplay_start_view(uuid) from public;
revoke all on function public.afriplay_complete_view(uuid) from public;
grant execute on function public.afriplay_start_view(uuid) to authenticated;
grant execute on function public.afriplay_complete_view(uuid) to authenticated;

-- Nota: este é um primeiro filtro anti-fraude, não uma garantia contra bots.
-- A distribuição 60/40 só deve ser aplicada a receitas publicitárias reais
-- confirmadas no servidor. Não criar ganhos com base apenas nesta contagem.
