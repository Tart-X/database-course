-- Выполнять в базе demo. Для проверки можно использовать транзакцию.
DO $$
BEGIN
  IF current_database() <> 'demo' THEN RAISE EXCEPTION 'Expected demo'; END IF;
  IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname = 'bank_manager') THEN
    CREATE ROLE bank_manager NOLOGIN;
  END IF;
  IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname = 'agro_analyst') THEN
    CREATE ROLE agro_analyst NOLOGIN;
  END IF;
END $$;

REVOKE ALL ON DATABASE demo FROM PUBLIC;
REVOKE ALL ON SCHEMA bookings FROM PUBLIC;
GRANT CONNECT ON DATABASE demo TO bank_manager, agro_analyst;
GRANT USAGE ON SCHEMA bookings TO bank_manager, agro_analyst;

-- Учитываем права, которые могли остаться от предыдущих запусков.
REVOKE ALL ON TABLE bookings.tickets FROM PUBLIC, agro_analyst, bank_manager;
REVOKE ALL (ticket_no, book_ref, passenger_id, passenger_name, contact_data)
  ON TABLE bookings.tickets FROM PUBLIC, agro_analyst, bank_manager;
GRANT SELECT ON TABLE bookings.tickets TO bank_manager;
GRANT SELECT (ticket_no, book_ref, passenger_id) ON TABLE bookings.tickets TO agro_analyst;

DO $$
BEGIN
  IF EXISTS (
    SELECT FROM information_schema.columns
    WHERE table_schema = 'bookings' AND table_name = 'tickets'
      AND has_column_privilege('agro_analyst', 'bookings.tickets', column_name::text, 'SELECT')
          IS DISTINCT FROM (column_name IN ('ticket_no','book_ref','passenger_id'))
  ) THEN RAISE EXCEPTION 'Unexpected effective privileges for agro_analyst'; END IF;
END $$;
