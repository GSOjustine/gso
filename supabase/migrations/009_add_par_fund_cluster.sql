-- Store the Fund Cluster on each Property Acknowledgment Receipt.
alter table public.par_records
  add column if not exists fund_cluster text;

update public.par_records
set fund_cluster = 'Trust Fund'
where fund_cluster is null or trim(fund_cluster) = '';

alter table public.par_records
  alter column fund_cluster set not null;

alter table public.par_records
  drop constraint if exists par_records_fund_cluster_check;

alter table public.par_records
  add constraint par_records_fund_cluster_check
    check (char_length(trim(fund_cluster)) between 1 and 200);

notify pgrst, 'reload schema';
