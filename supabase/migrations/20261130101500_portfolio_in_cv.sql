-- Allow job employers to view portfolio photos attached to applications
-- submitted to their jobs (Task 5: automatic portfolio attachment in CV).
create policy portfolio_select_job_employer on storage.objects
  for select to authenticated
  using (
    bucket_id = 'portfolio'
    and exists (
      select 1
      from public.applications a
      join public.jobs j on j.id = a.job_id
      where j.poster_id = (select auth.uid())
        and a.status <> 'withdrawn'
        and (storage.foldername(name))[1] = a.worker_id::text
    )
  );
