-- ============================================================================
-- Migration 003: Allow Admin to Delete User Accounts Safely
-- ============================================================================
-- Allows deleting a user from auth.users while preserving historical ICS/PAR
-- records (created_by becomes NULL instead of blocking user deletion).
-- ============================================================================

do $$
declare
  v_constraint text;
begin
  select conname into v_constraint
  from pg_constraint
  where conrelid = 'public.ics_records'::regclass
    and contype = 'f'
    and pg_get_constraintdef(oid) like '%(created_by)%';

  if v_constraint is not null then
    execute format('alter table public.ics_records drop constraint %I', v_constraint);
  end if;

  alter table public.ics_records
    alter column created_by drop not null;

  alter table public.ics_records
    add constraint ics_records_created_by_fkey
    foreign key (created_by) references auth.users(id) on delete set null;
end $$;

do $$
declare
  v_constraint text;
begin
  select conname into v_constraint
  from pg_constraint
  where conrelid = 'public.par_records'::regclass
    and contype = 'f'
    and pg_get_constraintdef(oid) like '%(created_by)%';

  if v_constraint is not null then
    execute format('alter table public.par_records drop constraint %I', v_constraint);
  end if;

  alter table public.par_records
    alter column created_by drop not null;

  alter table public.par_records
    add constraint par_records_created_by_fkey
    foreign key (created_by) references auth.users(id) on delete set null;
end $$;

do $$
declare
  v_constraint text;
begin
  select conname into v_constraint
  from pg_constraint
  where conrelid = 'public.audit_logs'::regclass
    and contype = 'c'
    and pg_get_constraintdef(oid) like '%ADMIN_CREATE_USER%';

  if v_constraint is not null then
    execute format('alter table public.audit_logs drop constraint %I', v_constraint);
  end if;

  alter table public.audit_logs
    add constraint audit_logs_action_check
    check (action in ('INSERT', 'UPDATE', 'DELETE', 'ADMIN_CREATE_USER', 'ADMIN_UPDATE_USER', 'ADMIN_DELETE_USER'));
end $$;
