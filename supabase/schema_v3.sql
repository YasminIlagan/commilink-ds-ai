-- =====================================================================
-- CommiLink · Round 3 fixes
-- Run in Supabase → SQL Editor AFTER schema.sql and schema_v2.sql.
-- Safe to run more than once.
--
-- switch_role and mock_withdraw were first created straight in the Supabase
-- dashboard; they are recorded here (same signatures) so a fresh setup
-- matches the live CommiLink project.
--
--   1. switch_role()         "Hire talent / Offer services" switch in the drawer
--   2. auto_release_overdue() pays the freelancer when the client does not
--                             confirm or report a problem within 3 days
--   3. mock_top_up()          top-up limit now matches the app: ₱100 – ₱50,000
--   4. mock_withdraw()        the wallet's "Withdraw" button (simulated payout)
-- =====================================================================


-- ---------------------------------------------------------------------
-- 1. HIRE / OFFER SWITCH
-- ---------------------------------------------------------------------

-- The role guard still blocks normal profile updates. Only switch_role()
-- below may change the role, and only between client and freelancer.
create or replace function public.protect_profile_role()
returns trigger
language plpgsql
as $$
begin
  -- auth.uid() is null when you run SQL yourself in the Supabase dashboard.
  if new.role is distinct from old.role
     and auth.uid() is not null
     and not public.is_admin() then
    if coalesce(current_setting('app.allow_role_switch', true), '') <> 'on'
       or new.role not in ('client', 'freelancer')
       or old.role not in ('client', 'freelancer') then
      raise exception 'You cannot change your role';
    end if;
  end if;
  return new;
end;
$$;

create or replace function public.switch_role(p_role text)
returns void
language plpgsql security definer set search_path = public
as $$
declare v_old text;
begin
  if auth.uid() is null then raise exception 'Not signed in'; end if;
  if p_role is null or p_role not in ('client', 'freelancer') then
    raise exception 'Choose Hire talent or Offer services';
  end if;

  select role into v_old from profiles where id = auth.uid() for update;
  if v_old is null then raise exception 'Profile not found'; end if;
  if v_old = 'admin' then raise exception 'Admins cannot switch modes'; end if;
  if v_old = p_role then return; end if;

  -- Lets the role guard above allow this one update (this transaction only).
  perform set_config('app.allow_role_switch', 'on', true);
  update profiles
  set role = p_role,
      headline = case
        when p_role = 'freelancer' and coalesce(headline, '') = '' then 'Freelancer'
        when p_role = 'client' and headline = 'Freelancer' then ''
        else headline
      end
  where id = auth.uid();
  perform set_config('app.allow_role_switch', 'off', true);
end;
$$;

revoke all on function public.switch_role(text) from public, anon;
grant execute on function public.switch_role(text) to authenticated;


-- ---------------------------------------------------------------------
-- 2. AUTO-RELEASE AFTER 3 DAYS
-- ---------------------------------------------------------------------

-- Releases every delivered order the client has not confirmed or reported
-- within 3 days. Returns how many orders were released.
-- Runs every 15 minutes with pg_cron (below), and the app also calls it
-- when it refreshes, so it works even if pg_cron is not turned on.
create or replace function public.auto_release_overdue()
returns integer
language plpgsql security definer set search_path = public
as $$
declare
  v_order orders%rowtype;
  v_free  text;
  v_count integer := 0;
begin
  for v_order in
    select * from orders
    where status = 'Delivered'
      and coalesce(delivered_at, updated_at) < now() - interval '3 days'
    for update skip locked
  loop
    update orders
    set status = 'Completed', resolution = 'released',
        resolved_at = now(), updated_at = now()
    where id = v_order.id;

    perform _pay_freelancer(v_order);

    select full_name into v_free from profiles where id = v_order.freelancer_id;
    perform _notify(v_order.client_id, 'released', 'Payment auto-released',
      'No reply within 3 days, so ' || _peso(v_order.amount) || ' was released to '
      || coalesce(v_free, 'the freelancer') || '.', v_order.id);

    v_count := v_count + 1;
  end loop;

  return v_count;
end;
$$;

revoke all on function public.auto_release_overdue() from public, anon;
grant execute on function public.auto_release_overdue() to authenticated;

-- Schedule it every 15 minutes. Needs the pg_cron extension
-- (Database → Extensions → pg_cron). If it is not available, this step is
-- skipped and the app's refresh still releases overdue orders.
do $$
begin
  create extension if not exists pg_cron;
  perform cron.unschedule(jobid) from cron.job where jobname = 'commilink-auto-release';
  perform cron.schedule('commilink-auto-release', '*/15 * * * *',
                        'select public.auto_release_overdue()');
exception when others then
  raise notice 'pg_cron not available (%). The app will release overdue orders on refresh.', sqlerrm;
end;
$$;


-- ---------------------------------------------------------------------
-- 3. TOP-UP LIMIT (matches the MockPay screen: ₱100 – ₱50,000)
-- ---------------------------------------------------------------------

create or replace function public.mock_top_up(p_amount integer)
returns bigint
language plpgsql security definer set search_path = public
as $$
declare v_balance bigint;
begin
  if auth.uid() is null then raise exception 'Not signed in'; end if;
  if p_amount is null or p_amount < 100 or p_amount > 50000 then
    raise exception 'Top-up must be between ₱100 and ₱50,000';
  end if;

  update wallets set balance = balance + p_amount, updated_at = now()
  where user_id = auth.uid()
  returning balance into v_balance;

  perform _add_txn(auth.uid(), null, 'MockPay top-up', 'Wallet top-up (simulated)', p_amount);
  return v_balance;
end;
$$;

grant execute on function public.mock_top_up(integer) to authenticated;


-- ---------------------------------------------------------------------
-- 4. WITHDRAW (simulated payout to bank / GCash / Maya)
-- ---------------------------------------------------------------------

create or replace function public.mock_withdraw(p_amount integer, p_method text default 'Bank transfer')
returns bigint
language plpgsql security definer set search_path = public
as $$
declare
  v_balance bigint;
  v_method  text := left(coalesce(nullif(trim(p_method), ''), 'Bank transfer'), 40);
begin
  if auth.uid() is null then raise exception 'Not signed in'; end if;
  if p_amount is null or p_amount < 100 then
    raise exception 'Withdrawals start at ₱100';
  end if;

  select balance into v_balance from wallets where user_id = auth.uid() for update;
  if v_balance is null or v_balance < p_amount then
    raise exception 'Not enough wallet balance';
  end if;

  update wallets set balance = balance - p_amount, updated_at = now()
  where user_id = auth.uid()
  returning balance into v_balance;

  perform _add_txn(auth.uid(), null, 'Withdrawal', 'To ' || v_method || ' (simulated)', -p_amount);
  perform _notify(auth.uid(), 'topup', 'Withdrawal sent',
    _peso(p_amount) || ' was sent to ' || v_method || ' (simulated).', null);
  return v_balance;
end;
$$;

revoke all on function public.mock_withdraw(integer, text) from public, anon;
grant execute on function public.mock_withdraw(integer, text) to authenticated;
