-- HW4: запросы и анализ производительности
-- База: demo, схема: bookings
-- PostgreSQL 16
--
-- ВАЖНО:
-- 1) Скрипт рассчитан на запуск из psql в базе demo.
-- 2) Индексы создаются через IF NOT EXISTS, повторный запуск допустим.
-- 3) VACUUM выполняется вне транзакции (psql -f запускает команды отдельно).
-- 4) Задания 10–12 содержат EXPLAIN (ANALYZE, BUFFERS).

-- ---------------------------------------------------------------------
-- 1. Рейсы из аэропортов Москвы со статусом Arrived за август 2017 года.
-- ---------------------------------------------------------------------
SELECT
    f.flight_id,
    f.flight_no,
    f.scheduled_departure,
    dep.airport_name ->> 'en' AS departure_airport,
    dep.city ->> 'en' AS departure_city,
    arr.airport_name ->> 'en' AS arrival_airport,
    f.status
FROM bookings.flights AS f
JOIN bookings.airports_data AS dep
    ON dep.airport_code = f.departure_airport
JOIN bookings.airports_data AS arr
    ON arr.airport_code = f.arrival_airport
WHERE dep.city ->> 'en' = 'Moscow'
  AND f.status = 'Arrived'
  AND f.scheduled_departure >= TIMESTAMPTZ '2017-08-01 00:00:00+00'
  AND f.scheduled_departure <  TIMESTAMPTZ '2017-09-01 00:00:00+00'
ORDER BY f.scheduled_departure
LIMIT 100;

-- ---------------------------------------------------------------------
-- 2. Рейсы с задержкой вылета более двух часов.
-- ---------------------------------------------------------------------
SELECT
    flight_id,
    flight_no,
    scheduled_departure,
    actual_departure,
    actual_departure - scheduled_departure AS departure_delay,
    departure_airport,
    arrival_airport
FROM bookings.flights
WHERE actual_departure IS NOT NULL
  AND actual_departure - scheduled_departure > INTERVAL '2 hours'
ORDER BY departure_delay DESC
LIMIT 100;

-- ---------------------------------------------------------------------
-- 3. Количество рейсов для каждого номера, начинающегося с PG04.
-- ---------------------------------------------------------------------
SELECT
    flight_no,
    COUNT(*) AS flights_count
FROM bookings.flights
WHERE flight_no LIKE 'PG04%'
GROUP BY flight_no
ORDER BY flight_no;

-- ---------------------------------------------------------------------
-- 4. Аэропорты, из которых выполнено более 500 рейсов,
--    и средняя задержка вылета по ним.
-- ---------------------------------------------------------------------
SELECT
    a.airport_code,
    a.airport_name ->> 'en' AS airport_name,
    a.city ->> 'en' AS city,
    COUNT(*) AS flights_count,
    ROUND(
        AVG(
            EXTRACT(EPOCH FROM (f.actual_departure - f.scheduled_departure)) / 60.0
        ) FILTER (WHERE f.actual_departure IS NOT NULL)
    , 2) AS average_departure_delay_minutes
FROM bookings.flights AS f
JOIN bookings.airports_data AS a
    ON a.airport_code = f.departure_airport
GROUP BY a.airport_code, a.airport_name, a.city
HAVING COUNT(*) > 500
ORDER BY flights_count DESC;

-- ---------------------------------------------------------------------
-- 5. Десять самых дорогих билетов по суммарной стоимости перелётов.
-- ---------------------------------------------------------------------
SELECT
    t.ticket_no,
    t.passenger_name,
    COUNT(tf.flight_id) AS flight_segments,
    SUM(tf.amount) AS ticket_total
FROM bookings.tickets AS t
JOIN bookings.ticket_flights AS tf
    ON tf.ticket_no = t.ticket_no
GROUP BY t.ticket_no, t.passenger_name
ORDER BY ticket_total DESC
LIMIT 10;

-- ---------------------------------------------------------------------
-- 6. Все аэропорты и количество вылетов из каждого, включая ноль.
-- ---------------------------------------------------------------------
SELECT
    a.airport_code,
    a.airport_name ->> 'en' AS airport_name,
    a.city ->> 'en' AS city,
    COUNT(f.flight_id) AS departures_count
FROM bookings.airports_data AS a
LEFT JOIN bookings.flights AS f
    ON f.departure_airport = a.airport_code
GROUP BY a.airport_code, a.airport_name, a.city
ORDER BY departures_count DESC, a.airport_code;

-- ---------------------------------------------------------------------
-- 7. Пять пассажиров с наибольшими расходами на перелёты.
-- ---------------------------------------------------------------------
SELECT
    t.passenger_id,
    t.passenger_name,
    COUNT(DISTINCT t.ticket_no) AS tickets_count,
    SUM(tf.amount) AS total_spent
FROM bookings.tickets AS t
JOIN bookings.ticket_flights AS tf
    ON tf.ticket_no = t.ticket_no
GROUP BY t.passenger_id, t.passenger_name
ORDER BY total_spent DESC
LIMIT 5;

-- ---------------------------------------------------------------------
-- 8. Выручка по месяцам 2017 года и общий итог (ROLLUP).
-- ---------------------------------------------------------------------
SELECT
    CASE
        WHEN GROUPING(DATE_TRUNC('month', book_date)) = 1
            THEN 'ИТОГО ЗА ГОД'
        ELSE TO_CHAR(DATE_TRUNC('month', book_date), 'YYYY-MM')
    END AS booking_month,
    COUNT(*) AS bookings_count,
    SUM(total_amount) AS total_revenue
FROM bookings.bookings
WHERE book_date >= TIMESTAMPTZ '2017-01-01 00:00:00+00'
  AND book_date <  TIMESTAMPTZ '2018-01-01 00:00:00+00'
GROUP BY ROLLUP (DATE_TRUNC('month', book_date))
ORDER BY GROUPING(DATE_TRUNC('month', book_date)),
         DATE_TRUNC('month', book_date);

-- ---------------------------------------------------------------------
-- 9. Все аэропорты прибытия и количество прибывших/задержанных/
--    отменённых рейсов. LEFT JOIN сохраняет аэропорты без рейсов.
-- ---------------------------------------------------------------------
SELECT
    a.airport_code,
    a.airport_name ->> 'en' AS airport_name,
    a.city ->> 'en' AS city,
    COUNT(f.flight_id) FILTER (WHERE f.status = 'Arrived') AS arrived_count,
    COUNT(f.flight_id) FILTER (WHERE f.status = 'Delayed') AS delayed_count,
    COUNT(f.flight_id) FILTER (WHERE f.status = 'Cancelled') AS cancelled_count
FROM bookings.airports_data AS a
LEFT JOIN bookings.flights AS f
    ON f.arrival_airport = a.airport_code
GROUP BY a.airport_code, a.airport_name, a.city
ORDER BY arrived_count DESC, a.airport_code;

-- ---------------------------------------------------------------------
-- 10. SARGability: сравнение фильтра по выходным с EXTRACT и диапазонами.
--     Сначала план для функции над столбцом (фильтр по августу 2017).
-- ---------------------------------------------------------------------
EXPLAIN (ANALYZE, BUFFERS)
SELECT COUNT(*)
FROM bookings.flights
WHERE EXTRACT(ISODOW FROM (scheduled_departure AT TIME ZONE 'UTC')) IN (6, 7)
  AND scheduled_departure >= TIMESTAMPTZ '2017-08-01 00:00:00+00'
  AND scheduled_departure <  TIMESTAMPTZ '2017-09-01 00:00:00+00';

-- Индекс по исходному столбцу даты/времени.
CREATE INDEX IF NOT EXISTS idx_flights_scheduled_departure
    ON bookings.flights (scheduled_departure);

ANALYZE bookings.flights;

-- Эквивалентный фильтр выходных августа 2017 года через диапазоны.
-- Условия по scheduled_departure пригодны для обычного B-tree индекса.
EXPLAIN (ANALYZE, BUFFERS)
SELECT COUNT(*)
FROM bookings.flights
WHERE
       (scheduled_departure >= TIMESTAMPTZ '2017-08-05 00:00:00+00'
        AND scheduled_departure < TIMESTAMPTZ '2017-08-07 00:00:00+00')
    OR (scheduled_departure >= TIMESTAMPTZ '2017-08-12 00:00:00+00'
        AND scheduled_departure < TIMESTAMPTZ '2017-08-14 00:00:00+00')
    OR (scheduled_departure >= TIMESTAMPTZ '2017-08-19 00:00:00+00'
        AND scheduled_departure < TIMESTAMPTZ '2017-08-21 00:00:00+00')
    OR (scheduled_departure >= TIMESTAMPTZ '2017-08-26 00:00:00+00'
        AND scheduled_departure < TIMESTAMPTZ '2017-08-28 00:00:00+00');

-- ---------------------------------------------------------------------
-- 11. Антисоединение: рейсы без посадочных талонов.
--     NOT IN и NOT EXISTS дают одинаковый результат здесь,
--     поскольку flight_id в boarding_passes не NULL.
-- ---------------------------------------------------------------------
EXPLAIN (ANALYZE, BUFFERS)
SELECT f.flight_id, f.flight_no
FROM bookings.flights AS f
WHERE f.flight_id NOT IN (
    SELECT bp.flight_id
    FROM bookings.boarding_passes AS bp
)
ORDER BY f.flight_id
LIMIT 100;

EXPLAIN (ANALYZE, BUFFERS)
SELECT f.flight_id, f.flight_no
FROM bookings.flights AS f
WHERE NOT EXISTS (
    SELECT 1
    FROM bookings.boarding_passes AS bp
    WHERE bp.flight_id = f.flight_id
)
ORDER BY f.flight_id
LIMIT 100;

-- ---------------------------------------------------------------------
-- 12. Индекс для Index Only Scan по статусу рейса.
--     INCLUDE добавляет flight_id в индекс, чтобы не читать heap
--     при подходящих условиях видимости строк.
-- ---------------------------------------------------------------------
CREATE INDEX IF NOT EXISTS idx_flights_status_flight_id
    ON bookings.flights (status)
    INCLUDE (flight_id);

VACUUM (ANALYZE) bookings.flights;

EXPLAIN (ANALYZE, BUFFERS)
SELECT flight_id
FROM bookings.flights
WHERE status = 'Cancelled';
