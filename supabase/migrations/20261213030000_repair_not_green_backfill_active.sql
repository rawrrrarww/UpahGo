-- Team decision 2026-12-13: Servis/Reparasi is no longer a green category
-- (overrides the PRD 7.9 list). Jobs copy is_green from their category in
-- private.jobs_before_write, so touching them re-derives it; their content
-- does not change, so moderation is not reset.
update public.job_categories set is_green = false where slug = 'repair_service';
update public.jobs set is_green = false where category_slug = 'repair_service' and is_green;

-- Every existing account gets a last-active time, so the poster row never
-- shows a blank; from here on the app keeps it fresh (touch_last_active).
update public.profiles set last_active_at = now() where last_active_at is null;
