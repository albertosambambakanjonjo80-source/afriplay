-- AfriPlay: base inicial de monetização por visualizações
-- Executar no Supabase SQL Editor. Valores em USD; pagamentos USDT serão registados após aprovação.

create table if not exists public.afriplay_contents (
  id uuid primary key default gen_random_uuid(),
  creator_id uuid not null references auth.users(id) on delete cascade,
  title text not null,
  content_type text not null check (content_type in ('video','music')),
  media_url text not null,
  status text not null default 'pending' check (status in ('pending','approved','rejected')),
  created_at timestamptz not null default now()
);

create table if not exists public.afriplay_view_events (
  id uuid primary key default gen_random_uuid(),
  content_id uuid not null references public.afriplay_contents(id) on delete cascade,
  viewer_id uuid not null references auth.users(id) on delete cascade,
  viewed_at timestamptz not null default now(),
  counted boolean not null default false
);

create index if not exists afriplay_view_events_content_date
  on public.afriplay_view_events(content_id, viewed_at);

create table if not exists public.afriplay_earnings (
  id uuid primary key default gen_random_uuid(),
  creator_id uuid not null references auth.users(id) on delete cascade,
  content_id uuid references public.afriplay_contents(id) on delete set null,
  view_event_id uuid unique references public.afriplay_view_events(id) on delete set null,
  amount_usd numeric(12,6) not null check (amount_usd >= 0),
  status text not null default 'pending' check (status in ('pending','approved','paid','reversed')),
  created_at timestamptz not null default now()
);

create table if not exists public.afriplay_payout_requests (
  id uuid primary key default gen_random_uuid(),
  creator_id uuid not null references auth.users(id) on delete cascade,
  amount_usd numeric(12,2) not null check (amount_usd > 0),
  payout_method text not null default 'USDT',
  wallet_address text not null,
  network text not null,
  status text not null default 'pending' check (status in ('pending','approved','paid','rejected')),
  requested_at timestamptz not null default now(),
  processed_at timestamptz
);

alter table public.afriplay_contents enable row level security;
alter table public.afriplay_view_events enable row level security;
alter table public.afriplay_earnings enable row level security;
alter table public.afriplay_payout_requests enable row level security;

drop policy if exists "Creators can view own content" on public.afriplay_contents;
create policy "Creators can view own content" on public.afriplay_contents
  for select to authenticated using (creator_id = auth.uid());

drop policy if exists "Creators can submit content" on public.afriplay_contents;
create policy "Creators can submit content" on public.afriplay_contents
  for insert to authenticated with check (creator_id = auth.uid() and status = 'pending');

drop policy if exists "Creators can view own earnings" on public.afriplay_earnings;
create policy "Creators can view own earnings" on public.afriplay_earnings
  for select to authenticated using (creator_id = auth.uid());

drop policy if exists "Creators can view own payout requests" on public.afriplay_payout_requests;
create policy "Creators can view own payout requests" on public.afriplay_payout_requests
  for select to authenticated using (creator_id = auth.uid());

drop policy if exists "Creators can request payouts" on public.afriplay_payout_requests;
create policy "Creators can request payouts" on public.afriplay_payout_requests
  for insert to authenticated with check (
    creator_id = auth.uid()
    and status = 'pending'
    and payout_method = 'USDT'
  );

-- Nota: a contagem e a atribuição de ganhos devem ser feitas por função segura no servidor,
-- após autenticação e validação anti-fraude. Não atribuir dinheiro directamente no navegador.
