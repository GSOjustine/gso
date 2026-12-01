-- Start new ICS and PAR document numbers at 000001 instead of 000000.
-- Existing zero-based numbers are shifted up by one where a 000000 record exists.

do $$
declare
  v_row record;
  v_next_seq integer;
  v_year text;
begin
  perform set_config('gso.allow_doc_renumber', 'true', true);

  for v_row in
    select id, ics_no
    from public.ics_records d
    where d.ics_no ~ '^\d+-\d{2}$'
      and exists (
        select 1
        from public.ics_records first_record
        where first_record.ics_no = '000000-' || substring(d.ics_no from '^\d+-(\d{2})$')
      )
    order by
      substring(d.ics_no from '^\d+-(\d{2})$'),
      substring(d.ics_no from '^(\d+)-')::integer desc
  loop
    v_next_seq := substring(v_row.ics_no from '^(\d+)-')::integer + 1;
    if v_next_seq > 999999 then
      raise exception 'Cannot shift ICS number % beyond the six-digit limit', v_row.ics_no;
    end if;
    v_year := substring(v_row.ics_no from '^\d+-(\d{2})$');

    update public.ics_records
    set ics_no = lpad(v_next_seq::text, 6, '0') || '-' || v_year
    where id = v_row.id;
  end loop;

  for v_row in
    select id, par_no
    from public.par_records d
    where d.par_no ~ '^\d+-\d{2}$'
      and exists (
        select 1
        from public.par_records first_record
        where first_record.par_no = '000000-' || substring(d.par_no from '^\d+-(\d{2})$')
      )
    order by
      substring(d.par_no from '^\d+-(\d{2})$'),
      substring(d.par_no from '^(\d+)-')::integer desc
  loop
    v_next_seq := substring(v_row.par_no from '^(\d+)-')::integer + 1;
    if v_next_seq > 999999 then
      raise exception 'Cannot shift PAR number % beyond the six-digit limit', v_row.par_no;
    end if;
    v_year := substring(v_row.par_no from '^\d+-(\d{2})$');

    update public.par_records
    set par_no = lpad(v_next_seq::text, 6, '0') || '-' || v_year
    where id = v_row.id;
  end loop;

  perform set_config('gso.allow_doc_renumber', 'false', true);
end;
$$;

create or replace function private.allocate_doc_no(p_doc_type text)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_year text := to_char(now() at time zone 'Asia/Manila', 'YY');
  v_seq integer;
begin
  if (select auth.uid()) is null or not private.is_active_staff() then
    raise exception 'Unauthorized';
  end if;

  if p_doc_type not in ('ics', 'par') then
    raise exception 'Invalid document type';
  end if;

  perform pg_advisory_xact_lock(hashtext(p_doc_type || '_' || v_year));

  insert into private.doc_sequences (doc_type, year_suffix, next_seq)
  values (p_doc_type, v_year, 1)
  on conflict (doc_type, year_suffix)
  do update set next_seq = private.doc_sequences.next_seq + 1
  returning next_seq into v_seq;

  if v_seq > 999999 then
    raise exception 'Document sequence limit reached for year %', v_year;
  end if;

  return lpad(v_seq::text, 6, '0') || '-' || v_year;
end;
$$;

create or replace function private.renumber_doc_year(p_doc_type text, p_year text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_idx integer := 1;
  v_expected text;
  v_row record;
begin
  if p_doc_type not in ('ics', 'par') or p_year !~ '^\d{2}$' then
    return;
  end if;

  perform pg_advisory_xact_lock(hashtext(p_doc_type || '_' || p_year));
  perform set_config('gso.allow_doc_renumber', 'true', true);

  if p_doc_type = 'ics' then
    for v_row in
      select id, ics_no
      from public.ics_records
      where ics_no ~ ('^\d+-' || p_year || '$')
      order by (substring(ics_no from '^(\d+)-')::integer) asc, created_at asc, id asc
    loop
      v_expected := lpad(v_idx::text, 6, '0') || '-' || p_year;
      if v_row.ics_no <> v_expected then
        update public.ics_records
        set ics_no = v_expected
        where id = v_row.id;
      end if;
      v_idx := v_idx + 1;
    end loop;
  else
    for v_row in
      select id, par_no
      from public.par_records
      where par_no ~ ('^\d+-' || p_year || '$')
      order by (substring(par_no from '^(\d+)-')::integer) asc, created_at asc, id asc
    loop
      v_expected := lpad(v_idx::text, 6, '0') || '-' || p_year;
      if v_row.par_no <> v_expected then
        update public.par_records
        set par_no = v_expected
        where id = v_row.id;
      end if;
      v_idx := v_idx + 1;
    end loop;
  end if;

  insert into private.doc_sequences (doc_type, year_suffix, next_seq)
  values (p_doc_type, p_year, v_idx - 1)
  on conflict (doc_type, year_suffix)
  do update set next_seq = excluded.next_seq;

  perform set_config('gso.allow_doc_renumber', 'false', true);
end;
$$;

update private.doc_sequences sequence_row
set next_seq = case
  when sequence_row.doc_type = 'ics' then coalesce((
    select max(substring(ics_no from '^(\d+)-')::integer)
    from public.ics_records
    where ics_no ~ ('^\d+-' || sequence_row.year_suffix || '$')
  ), 0)
  else coalesce((
    select max(substring(par_no from '^(\d+)-')::integer)
    from public.par_records
    where par_no ~ ('^\d+-' || sequence_row.year_suffix || '$')
  ), 0)
end;

insert into private.doc_sequences (doc_type, year_suffix, next_seq)
select 'ics', substring(ics_no from '^\d+-(\d{2})$'), max(substring(ics_no from '^(\d+)-')::integer)
from public.ics_records
where ics_no ~ '^\d+-\d{2}$'
group by substring(ics_no from '^\d+-(\d{2})$')
union all
select 'par', substring(par_no from '^\d+-(\d{2})$'), max(substring(par_no from '^(\d+)-')::integer)
from public.par_records
where par_no ~ '^\d+-\d{2}$'
group by substring(par_no from '^\d+-(\d{2})$')
on conflict (doc_type, year_suffix)
do update set next_seq = excluded.next_seq;
