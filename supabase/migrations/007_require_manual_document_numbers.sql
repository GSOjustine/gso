-- Require user-entered ICS and PAR numbers and preserve them when records are deleted.

create or replace function private.before_insert_ics()
returns trigger
language plpgsql
security invoker
set search_path = ''
as $$
begin
  if new.ics_no is null or trim(new.ics_no) = '' then
    raise exception 'ICS No. is required';
  end if;
  new.created_by := (select auth.uid());
  new.updated_by := (select auth.uid());
  return new;
end;
$$;

create or replace function private.before_insert_par()
returns trigger
language plpgsql
security invoker
set search_path = ''
as $$
begin
  if new.par_no is null or trim(new.par_no) = '' then
    raise exception 'PAR No. is required';
  end if;
  new.created_by := (select auth.uid());
  new.updated_by := (select auth.uid());
  return new;
end;
$$;

drop trigger if exists trg_ics_after_delete on public.ics_records;
drop trigger if exists trg_par_after_delete on public.par_records;
