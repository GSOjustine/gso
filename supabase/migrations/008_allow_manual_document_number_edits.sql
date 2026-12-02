-- Allow staff to edit manually entered ICS and PAR numbers.

create or replace function private.before_update_ics()
returns trigger
language plpgsql
security invoker
set search_path = ''
as $$
begin
  if new.ics_no is null or trim(new.ics_no) = '' then
    raise exception 'ICS No. is required';
  end if;
  new.created_by := old.created_by;
  new.created_at := old.created_at;
  new.updated_by := (select auth.uid());
  new.updated_at := now();
  return new;
end;
$$;

create or replace function private.before_update_par()
returns trigger
language plpgsql
security invoker
set search_path = ''
as $$
begin
  if new.par_no is null or trim(new.par_no) = '' then
    raise exception 'PAR No. is required';
  end if;
  new.created_by := old.created_by;
  new.created_at := old.created_at;
  new.updated_by := (select auth.uid());
  new.updated_at := now();
  return new;
end;
$$;
