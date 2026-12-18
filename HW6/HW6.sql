\pset pager off
SET search_path TO bookings, public;
SET TIME ZONE 'UTC';
BEGIN;
\echo === 1. Statistics ===
ANALYZE boarding_passes;
SELECT attname, n_distinct, null_frac FROM pg_stats WHERE schemaname='bookings' AND tablename='boarding_passes';
SELECT count(*) AS total_rows, count(DISTINCT ticket_no) AS tickets, count(DISTINCT flight_id) AS flights, count(DISTINCT boarding_no) AS boarding_numbers FROM boarding_passes;
\echo === 2. Sargability: before ===
DROP INDEX IF EXISTS bookings.idx_flights_scheduled_departure;
EXPLAIN (ANALYZE, BUFFERS)
SELECT * FROM flights WHERE status='Arrived' AND EXTRACT(YEAR FROM scheduled_departure)=2017 AND EXTRACT(MONTH FROM scheduled_departure)=8 AND EXTRACT(DOW FROM scheduled_departure) IN (0,6);
CREATE INDEX hw6_departure_idx ON flights(scheduled_departure);
ANALYZE flights;
\echo === 2. Sargability: after ===
EXPLAIN (ANALYZE, BUFFERS)
SELECT * FROM flights WHERE status='Arrived' AND (
(scheduled_departure >= '2017-08-05' AND scheduled_departure < '2017-08-07') OR
(scheduled_departure >= '2017-08-12' AND scheduled_departure < '2017-08-14') OR
(scheduled_departure >= '2017-08-19' AND scheduled_departure < '2017-08-21') OR
(scheduled_departure >= '2017-08-26' AND scheduled_departure < '2017-08-28'));
\echo === 3. Fare statistics ===
ANALYZE ticket_flights;
SELECT attname, n_distinct, null_frac, most_common_vals, most_common_freqs FROM pg_stats WHERE schemaname='bookings' AND tablename='ticket_flights' AND attname='fare_conditions';
SELECT fare_conditions, count(*) FROM ticket_flights GROUP BY fare_conditions ORDER BY fare_conditions;
\echo === 3. Partial index: before ===
EXPLAIN (ANALYZE, BUFFERS)
SELECT * FROM ticket_flights WHERE fare_conditions='Business' AND amount > 50000;
CREATE INDEX hw6_business_amount_idx ON ticket_flights(amount) WHERE fare_conditions='Business';
ANALYZE ticket_flights;
\echo === 3. Partial index: after ===
EXPLAIN (ANALYZE, BUFFERS)
SELECT * FROM ticket_flights WHERE fare_conditions='Business' AND amount > 50000;
ROLLBACK;
