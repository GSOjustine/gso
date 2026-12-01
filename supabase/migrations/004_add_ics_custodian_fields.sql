-- Add custodian identity fields to Inventory Custodian Slips.
alter table public.ics_records
  add column if not exists custodian_name text,
  add column if not exists custodian_office text,
  add column if not exists custodian_position text;

update public.ics_records
set
  custodian_name = coalesce(nullif(trim(custodian_name), ''), 'ERMALYN M. SAMORTIN'),
  custodian_office = coalesce(nullif(trim(custodian_office), ''), 'Treasury Office'),
  custodian_position = coalesce(nullif(trim(custodian_position), ''), 'Ticket Checker');

alter table public.ics_records
  alter column custodian_name set not null,
  alter column custodian_office set not null,
  alter column custodian_position set not null;

alter table public.ics_records
  drop constraint if exists ics_records_custodian_name_check,
  drop constraint if exists ics_records_custodian_office_check,
  drop constraint if exists ics_records_custodian_position_check;

alter table public.ics_records
  add constraint ics_records_custodian_name_check
    check (char_length(trim(custodian_name)) between 1 and 200),
  add constraint ics_records_custodian_office_check
    check (char_length(trim(custodian_office)) between 1 and 200),
  add constraint ics_records_custodian_position_check
    check (char_length(trim(custodian_position)) between 1 and 200);

notify pgrst, 'reload schema';
    