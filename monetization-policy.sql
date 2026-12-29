-- AfriPlay: política inicial de monetização aprovada
-- 60% da receita publicitária real para criadores; 40% para a plataforma.
-- Levantamento mínimo: 10 USDT. Pagamentos reais permanecem desactivados
-- até existir autenticação, validação antifraude e processo seguro de pagamento.

create table if not exists public.afriplay_monetization_settings (
  singleton boolean primary key default true check (singleton = true),
  creator_share numeric(5,4) not null default 0.6000 check (creator_share >= 0 and creator_share <= 1),
  platform_share numeric(5,4) not null default 0.4000 check (platform_share >= 0 and platform_share <= 1),
  minimum_payout_usdt numeric(12,2) not null default 10.00 check (minimum_payout_usdt >= 0),
  payout_currency text not null default 'USDT' check (payout_currency = 'USDT'),
  payouts_enabled boolean not null default false,
  updated_at timestamptz not null default now(),
  constraint afriplay_shares_total_one check (creator_share + platform_share = 1)
);

alter table public.afriplay_monetization_settings enable row level security;

insert into public.afriplay_monetization_settings
  (singleton, creator_share, platform_share, minimum_payout_usdt, payout_currency, payouts_enabled)
values
  (true, 0.6000, 0.4000, 10.00, 'USDT', false)
on conflict (singleton) do nothing;

-- Verificação: deve apresentar 0.6000, 0.4000, 10.00, USDT e false.
select creator_share, platform_share, minimum_payout_usdt, payout_currency, payouts_enabled
from public.afriplay_monetization_settings
where singleton = true;
