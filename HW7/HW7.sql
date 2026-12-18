\pset pager off
SET search_path TO bookings, public;
\echo === 1. Statistics ===
SELECT relname,last_analyze,last_autoanalyze,n_mod_since_analyze,n_live_tup FROM pg_stat_user_tables WHERE schemaname='bookings' AND relname='flights';
SELECT 'ANALYZE bookings.flights;' FROM pg_stat_user_tables WHERE schemaname='bookings' AND relname='flights' AND n_mod_since_analyze > n_live_tup*0.1 \gexec
\echo === 2. Before prewarm ===
EXPLAIN (ANALYZE, BUFFERS) SELECT * FROM flights f JOIN ticket_flights tf ON f.flight_id=tf.flight_id WHERE f.scheduled_departure >= '2017-08-01' AND f.scheduled_departure < '2017-09-01';
CREATE EXTENSION IF NOT EXISTS pg_prewarm;
SELECT pg_prewarm('bookings.flights'),pg_prewarm('bookings.ticket_flights');
\echo === 2. After prewarm ===
EXPLAIN (ANALYZE, BUFFERS) SELECT * FROM flights f JOIN ticket_flights tf ON f.flight_id=tf.flight_id WHERE f.scheduled_departure >= '2017-08-01' AND f.scheduled_departure < '2017-09-01';
\echo === 3. Default work_mem ===
SHOW work_mem;
EXPLAIN (ANALYZE, BUFFERS) SELECT flight_id,amount FROM ticket_flights ORDER BY amount DESC;
SET work_mem='256MB';
\echo === 3. Increased work_mem ===
EXPLAIN (ANALYZE, BUFFERS) SELECT flight_id,amount FROM ticket_flights ORDER BY amount DESC;
RESET work_mem;
\echo === 4. B-tree and BRIN ===
BEGIN;
CREATE TABLE public.test_skew(id SERIAL PRIMARY KEY,payload TEXT);
INSERT INTO public.test_skew(payload) SELECT 'row '||i FROM generate_series(1,100000) AS i;
CREATE INDEX idx_test_skew_btree ON public.test_skew(id);
CREATE INDEX idx_test_skew_brin ON public.test_skew USING BRIN(id);
SELECT relname,pg_size_pretty(pg_relation_size(oid)) FROM pg_class WHERE relname LIKE 'idx_test_skew_%';
ROLLBACK;
\echo === 5. Query statistics ===
CREATE EXTENSION IF NOT EXISTS pg_stat_statements;
SELECT pg_stat_statements_reset();
SELECT f.departure_airport,count(*),sum(tf.amount) FROM flights f JOIN ticket_flights tf ON f.flight_id=tf.flight_id GROUP BY f.departure_airport ORDER BY sum(tf.amount) DESC LIMIT 10;
SELECT query,calls,total_exec_time::numeric(10,2) AS total_ms,mean_exec_time::numeric(10,2) AS avg_ms,shared_blks_read,temp_blks_written FROM pg_stat_statements ORDER BY total_exec_time DESC LIMIT 10;
