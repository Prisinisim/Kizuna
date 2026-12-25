-- Kizuna's return counter. Paste all of this into the SQL Editor of the Supabase project and press Run.
-- It keeps one row per starting day, with totals only: no players, no IDs.
create table public.kizuna_returns (
  first_day date primary key,
  new_players int not null default 0,
  back_next_day int not null default 0,
  back_within_7_days int not null default 0,
  percent_next_day int generated always as (
    case when new_players > 0 then round(100.0 * back_next_day / new_players)::int end
  ) stored
);

-- Nobody can read or change the table with the game's key.
alter table public.kizuna_returns enable row level security;
revoke all on public.kizuna_returns from anon, authenticated;

-- The one thing the game can do: add one to a recent day's total.
create function public.kizuna_visit(began date, what text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if began is null or what is null or what not in ('new', 'next', 'week')
     or began not between (now() at time zone 'utc')::date - 10 and (now() at time zone 'utc')::date + 1 then
    raise exception 'not counted';
  end if;
  insert into public.kizuna_returns as t (first_day, new_players, back_next_day, back_within_7_days)
  values (began, (what = 'new')::int, (what = 'next')::int, (what = 'week')::int)
  on conflict (first_day) do update set
    new_players = t.new_players + excluded.new_players,
    back_next_day = t.back_next_day + excluded.back_next_day,
    back_within_7_days = t.back_within_7_days + excluded.back_within_7_days;
end $$;
revoke all on function public.kizuna_visit(date, text) from public, authenticated;
grant execute on function public.kizuna_visit(date, text) to anon;
