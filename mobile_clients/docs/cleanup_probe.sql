-- Removes the verification row left behind by testing.
--
-- Deleting over the API silently does nothing: there is no DELETE policy on
-- public.bookings, so RLS drops the delete and PostgREST still answers 204.
-- The SQL editor runs as postgres and bypasses RLS, so this works.

DELETE FROM public.payments
 WHERE booking_id IN (
     SELECT id FROM public.bookings WHERE description = '[cleanup probe]'
 );

DELETE FROM public.notifications
 WHERE reference_id IN (
     SELECT id::text FROM public.bookings WHERE description = '[cleanup probe]'
 );

DELETE FROM public.bookings WHERE description = '[cleanup probe]';

-- Should return 0.
SELECT count(*) AS probe_rows_left
  FROM public.bookings WHERE description = '[cleanup probe]';


-- Optional, and worth doing: allow the apps to delete their own bookings, so
-- test rows can be cleared without opening the SQL editor each time.
-- DROP POLICY IF EXISTS "Participants can delete their booking" ON public.bookings;
-- CREATE POLICY "Participants can delete their booking"
--     ON public.bookings FOR DELETE TO authenticated
--     USING (auth.uid() = client_id OR auth.uid() = artisan_id);
