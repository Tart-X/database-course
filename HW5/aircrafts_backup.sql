--
-- PostgreSQL database dump
--

\restrict EVsfFksAoIMD8k3skntflMcWNdvTzkIhf9rXFllwYA3YjTNV2C5oEcKQbTvfCuA

-- Dumped from database version 16.15 (Debian 16.15-1.pgdg13+2)
-- Dumped by pg_dump version 16.15 (Debian 16.15-1.pgdg13+2)

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Name: aircrafts; Type: VIEW; Schema: bookings; Owner: postgres
--

CREATE VIEW bookings.aircrafts AS
 SELECT aircraft_code,
    (model ->> bookings.lang()) AS model,
    range
   FROM bookings.aircrafts_data ml;


ALTER VIEW bookings.aircrafts OWNER TO postgres;

--
-- Name: VIEW aircrafts; Type: COMMENT; Schema: bookings; Owner: postgres
--

COMMENT ON VIEW bookings.aircrafts IS 'Aircrafts';


--
-- Name: COLUMN aircrafts.aircraft_code; Type: COMMENT; Schema: bookings; Owner: postgres
--

COMMENT ON COLUMN bookings.aircrafts.aircraft_code IS 'Aircraft code, IATA';


--
-- Name: COLUMN aircrafts.model; Type: COMMENT; Schema: bookings; Owner: postgres
--

COMMENT ON COLUMN bookings.aircrafts.model IS 'Aircraft model';


--
-- Name: COLUMN aircrafts.range; Type: COMMENT; Schema: bookings; Owner: postgres
--

COMMENT ON COLUMN bookings.aircrafts.range IS 'Maximal flying distance, km';


--
-- PostgreSQL database dump complete
--

\unrestrict EVsfFksAoIMD8k3skntflMcWNdvTzkIhf9rXFllwYA3YjTNV2C5oEcKQbTvfCuA

