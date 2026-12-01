-- Add received-by identity fields to Property Acknowledgment Receipts.
alter table public.par_records
  add column if not exists received_by_name text,
  add column if not exists received_by_office text,
  add column if not exists received_by_position text;

update public.par_records
set
  received_by_name = coalesce(nullif(trim(received_by_name), ''), 'N/A'),
  received_by_office = coalesce(nullif(trim(received_by_office), ''), 'N/A'),
  received_by_position = coalesce(nullif(trim(received_by_position), ''), 'N/A');

alter table public.par_records
  alter column received_by_name set not null,
  alter column received_by_office set not null,
  alter column received_by_position set not null;

alter table public.par_records
  drop constraint if exists par_records_received_by_name_check,
  drop constraint if exists par_records_received_by_office_check,
  drop constraint if exists par_records_received_by_position_check;

alter table public.par_records
  add constraint par_records_received_by_name_check
    check (char_length(trim(received_by_name)) between 1 and 200),
  add constraint par_records_received_by_office_check
    check (char_length(trim(received_by_office)) between 1 and 200),
  add constraint par_records_received_by_position_check
    check (char_length(trim(received_by_position)) between 1 and 200);

notify pgrst, 'reload schema';
