-- HW3: базовые SQL-запросы для демонстрационной БД demo
-- Все запросы выполняются в PostgreSQL, схема: bookings.
-- Запросы 1–3: фильтрация по датам и сортировка.
-- Запросы 4–6: агрегатные функции и группировка.
-- Запросы 7–10: соединение таблиц (JOIN).

-- 1. Рейсы с вылетом в первые дни августа 2017 года.
SELECT
    flight_id,
    flight_no,
    scheduled_departure,
    departure_airport,
    arrival_airport,
    status
FROM bookings.flights
WHERE scheduled_departure >= TIMESTAMPTZ '2017-08-01 00:00:00+00'
  AND scheduled_departure <  TIMESTAMPTZ '2017-08-04 00:00:00+00'
ORDER BY scheduled_departure ASC
LIMIT 100;

-- 2. Фактически вылетевшие рейсы за выбранный период.
SELECT
    flight_id,
    flight_no,
    scheduled_departure,
    actual_departure,
    status
FROM bookings.flights
WHERE actual_departure >= TIMESTAMPTZ '2017-08-01 00:00:00+00'
  AND actual_departure <  TIMESTAMPTZ '2017-08-08 00:00:00+00'
ORDER BY actual_departure DESC
LIMIT 100;

-- 3. Бронирования за выбранный период: сначала самые дорогие.
SELECT
    book_ref,
    book_date,
    total_amount
FROM bookings.bookings
WHERE book_date >= TIMESTAMPTZ '2017-08-01 00:00:00+00'
  AND book_date <  TIMESTAMPTZ '2017-08-08 00:00:00+00'
ORDER BY total_amount DESC, book_date DESC
LIMIT 100;

-- 4. Количество рейсов по каждому статусу.
SELECT
    status,
    COUNT(*) AS flights_count
FROM bookings.flights
GROUP BY status
ORDER BY flights_count DESC, status;

-- 5. Количество билетов и средняя стоимость перелёта по тарифным классам.
SELECT
    fare_conditions,
    COUNT(*) AS ticket_flights_count,
    ROUND(AVG(amount), 2) AS average_amount,
    MIN(amount) AS min_amount,
    MAX(amount) AS max_amount
FROM bookings.ticket_flights
GROUP BY fare_conditions
ORDER BY average_amount DESC;

-- 6. Общая сумма бронирований по месяцам 2017 года.
SELECT
    DATE_TRUNC('month', book_date)::date AS booking_month,
    COUNT(*) AS bookings_count,
    SUM(total_amount) AS total_revenue
FROM bookings.bookings
WHERE book_date >= TIMESTAMPTZ '2017-01-01 00:00:00+00'
  AND book_date <  TIMESTAMPTZ '2018-01-01 00:00:00+00'
GROUP BY DATE_TRUNC('month', book_date)
ORDER BY booking_month;

-- 7. Маршруты рейсов с названиями аэропортов вылета и прибытия.
SELECT
    f.flight_no,
    f.scheduled_departure,
    dep.airport_name ->> 'en' AS departure_airport,
    dep.city ->> 'en' AS departure_city,
    arr.airport_name ->> 'en' AS arrival_airport,
    arr.city ->> 'en' AS arrival_city,
    f.status
FROM bookings.flights AS f
JOIN bookings.airports_data AS dep
    ON dep.airport_code = f.departure_airport
JOIN bookings.airports_data AS arr
    ON arr.airport_code = f.arrival_airport
ORDER BY f.scheduled_departure
LIMIT 100;

-- 8. Пассажиры, рейсы и стоимость соответствующих перелётов.
SELECT
    t.passenger_name,
    t.ticket_no,
    f.flight_no,
    f.scheduled_departure,
    f.departure_airport,
    f.arrival_airport,
    tf.fare_conditions,
    tf.amount
FROM bookings.tickets AS t
JOIN bookings.ticket_flights AS tf
    ON tf.ticket_no = t.ticket_no
JOIN bookings.flights AS f
    ON f.flight_id = tf.flight_id
ORDER BY f.scheduled_departure, t.passenger_name
LIMIT 100;

-- 9. Бронирования и количество билетов в каждом из них.
SELECT
    b.book_ref,
    b.book_date,
    b.total_amount,
    COUNT(t.ticket_no) AS tickets_count
FROM bookings.bookings AS b
LEFT JOIN bookings.tickets AS t
    ON t.book_ref = b.book_ref
GROUP BY b.book_ref, b.book_date, b.total_amount
ORDER BY b.book_date DESC
LIMIT 100;

-- 10. Модели самолётов и количество рейсов на них.
SELECT
    a.aircraft_code,
    a.model ->> 'en' AS aircraft_model,
    COUNT(f.flight_id) AS flights_count
FROM bookings.aircrafts_data AS a
LEFT JOIN bookings.flights AS f
    ON f.aircraft_code = a.aircraft_code
GROUP BY a.aircraft_code, a.model
ORDER BY flights_count DESC, a.aircraft_code;