-- MX & Weather Shift Board — Supabase setup
-- Run this once in the Supabase SQL Editor (Dashboard -> SQL Editor -> New query -> paste -> Run).
--
-- Security model:
--   * The MX table and the passcode table have Row Level Security enabled with NO policies,
--     and direct table privileges are revoked from anon/authenticated.
--     So the public anon key alone cannot read or write MX data.
--   * The site only calls two SECURITY DEFINER functions, get_mx(passcode) and set_mx(passcode, ...),
--     which check the crew passcode (stored hashed in a private table) before touching the data.

create extension if not exists pgcrypto with schema extensions;

-- Private passcode store (single row).
create table if not exists public.mx_private_config (
  id            int primary key default 1 check (id = 1),
  passcode_hash text not null,
  updated_at    timestamptz not null default now()
);

-- >>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>
-- CHANGE THE CREW PASSCODE HERE (replace CHANGE_ME), and re-run this line
-- any time you want to rotate it:
insert into public.mx_private_config (id, passcode_hash)
values (1, extensions.crypt('CHANGE_ME', extensions.gen_salt('bf')))
on conflict (id) do update set passcode_hash = excluded.passcode_hash, updated_at = now();
-- <<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<

-- MX tracker: one row holding the "next MX by hours" and "next MX by days" entries.
create table if not exists public.mx_tracker (
  id           int primary key default 1 check (id = 1),
  hours_item   text,
  hours_value  numeric,
  days_item    text,
  days_value   numeric,
  updated_by   text,
  updated_at   timestamptz
);
insert into public.mx_tracker (id) values (1) on conflict (id) do nothing;

-- Lock the tables down.
alter table public.mx_private_config enable row level security;
alter table public.mx_tracker        enable row level security;
revoke all on public.mx_private_config from anon, authenticated, public;
revoke all on public.mx_tracker        from anon, authenticated, public;

-- Passcode check (internal).
create or replace function public.mx_check_passcode(p_passcode text)
returns boolean
language sql
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.mx_private_config
    where id = 1 and length(coalesce(p_passcode, '')) between 1 and 72 and passcode_hash = extensions.crypt(coalesce(p_passcode, ''), passcode_hash)
  );
$$;
revoke all on function public.mx_check_passcode(text) from public, anon, authenticated;

-- Read MX (requires passcode).
create or replace function public.get_mx(p_passcode text)
returns table (hours_item text, hours_value numeric, days_item text, days_value numeric,
               updated_by text, updated_at timestamptz)
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not public.mx_check_passcode(p_passcode) then
    raise exception 'invalid passcode';
  end if;
  return query
    select m.hours_item, m.hours_value, m.days_item, m.days_value, m.updated_by, m.updated_at
    from public.mx_tracker m where m.id = 1;
end;
$$;

-- Write MX (requires passcode). Returns the saved row.
create or replace function public.set_mx(
  p_passcode    text,
  p_hours_item  text,
  p_hours_value numeric,
  p_days_item   text,
  p_days_value  numeric,
  p_updated_by  text default null
)
returns table (hours_item text, hours_value numeric, days_item text, days_value numeric,
               updated_by text, updated_at timestamptz)
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not public.mx_check_passcode(p_passcode) then
    raise exception 'invalid passcode';
  end if;
  update public.mx_tracker m set
    hours_item  = left(p_hours_item, 120),
    hours_value = p_hours_value,
    days_item   = left(p_days_item, 120),
    days_value  = p_days_value,
    updated_by  = left(p_updated_by, 40),
    updated_at  = now()
  where m.id = 1;
  return query
    select m.hours_item, m.hours_value, m.days_item, m.days_value, m.updated_by, m.updated_at
    from public.mx_tracker m where m.id = 1;
end;
$$;

revoke all on function public.get_mx(text) from public, anon, authenticated;
revoke all on function public.set_mx(text, text, numeric, text, numeric, text) from public, anon, authenticated;
grant execute on function public.get_mx(text) to anon;
grant execute on function public.set_mx(text, text, numeric, text, numeric, text) to anon;
