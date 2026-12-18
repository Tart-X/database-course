\pset pager off
SET search_path TO bookings, public;
CREATE EXTENSION IF NOT EXISTS pg_stat_statements;
SELECT pg_stat_statements_reset();

-- Повторяем запрос из пункта 3; миллионы строк не записываем в отчёт.
\o /dev/null
SELECT flight_id, amount FROM ticket_flights ORDER BY amount DESC;
\o

SELECT query, calls,
       total_exec_time::numeric(10,2) AS total_ms,
       mean_exec_time::numeric(10,2) AS avg_ms,
       shared_blks_read, temp_blks_written
FROM pg_stat_statements
ORDER BY total_exec_time DESC
LIMIT 10;
