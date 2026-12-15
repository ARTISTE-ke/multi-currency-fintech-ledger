--
-- PostgreSQL database dump
--

\restrict dplc5Y6ahgaCY4M9aX2ZptdUdbePbu7e3K7f0aJpmy0a4EgvltpFAdeuTZaBaPc

-- Dumped from database version 19.0
-- Dumped by pg_dump version 19.0

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: raw_ledger_events; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.raw_ledger_events (
    event_id text,
    merchant_id text,
    event_date_raw text,
    event_type text,
    currency_raw text,
    amount_raw text,
    status_raw text,
    ingested_at timestamp without time zone
);


--
-- Name: raw_merchants; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.raw_merchants (
    merchant_id text,
    business_name text,
    category text,
    country_raw text,
    onboarded_raw text,
    updated_at timestamp without time zone
);


--
-- Name: raw_fx_rates; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.raw_fx_rates (
    currency_code text,
    effective_month text,
    rate_to_usd numeric(12,6)
);


--
-- Data for Name: raw_fx_rates; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.raw_fx_rates VALUES ('USD', '2026-01', 1.000000);
INSERT INTO public.raw_fx_rates VALUES ('KES', '2026-01', 0.007750);
INSERT INTO public.raw_fx_rates VALUES ('GBP', '2026-01', 1.270000);
INSERT INTO public.raw_fx_rates VALUES ('USD', '2026-02', 1.000000);
INSERT INTO public.raw_fx_rates VALUES ('KES', '2026-02', 0.007800);
INSERT INTO public.raw_fx_rates VALUES ('GBP', '2026-02', 1.265000);
INSERT INTO public.raw_fx_rates VALUES ('USD', '2026-03', 1.000000);
INSERT INTO public.raw_fx_rates VALUES ('KES', '2026-03', 0.007700);
INSERT INTO public.raw_fx_rates VALUES ('GBP', '2026-03', 1.280000);
INSERT INTO public.raw_fx_rates VALUES ('USD', '2026-04', 1.000000);
INSERT INTO public.raw_fx_rates VALUES ('KES', '2026-04', 0.007650);
INSERT INTO public.raw_fx_rates VALUES ('GBP', '2026-04', 1.275000);
INSERT INTO public.raw_fx_rates VALUES ('USD', '2026-05', 1.000000);
INSERT INTO public.raw_fx_rates VALUES ('KES', '2026-05', 0.007720);
INSERT INTO public.raw_fx_rates VALUES ('GBP', '2026-05', 1.290000);
INSERT INTO public.raw_fx_rates VALUES ('USD', '2026-06', 1.000000);
INSERT INTO public.raw_fx_rates VALUES ('KES', '2026-06', 0.007750);
INSERT INTO public.raw_fx_rates VALUES ('GBP', '2026-06', 1.285000);


--
-- Data for Name: raw_ledger_events; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.raw_ledger_events VALUES ('EVT-1001', 'mrc-001', '05/01/2026', 'payment ', 'kes', 'KES 154,838.71', 'SETTLED', '2026-01-05 10:01:00');
INSERT INTO public.raw_ledger_events VALUES ('EVT-1002', ' MRC-001 ', '20/01/2026', 'PAYMENT', 'KES', '103225.81', 'completed', '2026-01-20 15:12:00');
INSERT INTO public.raw_ledger_events VALUES ('EVT-1003', 'MRC-002', '2026-01-12', 'payment', 'USD', '$3,500.00', 'PENDING', '2026-01-12 08:00:00');
INSERT INTO public.raw_ledger_events VALUES ('EVT-1003', 'MRC-002', '2026-01-12T08:05:00Z', 'PAYMENT', '$', '$3,500.00', 'SETTLED', '2026-01-12 08:05:00');
INSERT INTO public.raw_ledger_events VALUES ('EVT-1004', 'MRC-003', '01/18/2026', 'Payment', 'USD', '2,400.00', 'COMPLETED', '2026-01-18 13:40:00');
INSERT INTO public.raw_ledger_events VALUES ('EVT-1005', 'mrc-003', '01/25/2026', 'refund', 'USD', '-$400.00', 'SETTLED', '2026-01-25 17:00:00');
INSERT INTO public.raw_ledger_events VALUES ('EVT-9991', 'MRC-999', '2026-01-15', 'PAYMENT', 'USD', '9999.00', 'SETTLED', '2026-01-15 12:00:00');
INSERT INTO public.raw_ledger_events VALUES ('EVT-9992', 'TEST-001', '2026-01-16', 'PAYMENT', 'KES', '50000.00', 'SETTLED', '2026-01-16 12:00:00');
INSERT INTO public.raw_ledger_events VALUES ('EVT-1006', 'MRC-001', '04/02/2026', 'PAYMENT', 'KES', 'KES 192,307.69', 'SETTLED', '2026-02-04 09:20:00');
INSERT INTO public.raw_ledger_events VALUES ('EVT-1007', 'MRC-001', '19/02/2026', 'payment', 'KES', '141,025.64', 'COMPLETED', '2026-02-19 11:45:00');
INSERT INTO public.raw_ledger_events VALUES ('EVT-1008', 'MRC-002', '2026-02-10', 'PAYMENT', 'USD', '$3,200.00', 'SETTLED', '2026-02-10 14:10:00');
INSERT INTO public.raw_ledger_events VALUES ('EVT-1009', 'MRC-002', '2026-02-22', 'PAYMENT', 'USD', '$900.00', 'Failed', '2026-02-22 16:00:00');
INSERT INTO public.raw_ledger_events VALUES ('EVT-1010', 'MRC-003', '02/14/2026', 'PAYMENT', 'USD', '2800.00', 'SETTLED', '2026-02-14 10:30:00');
INSERT INTO public.raw_ledger_events VALUES ('EVT-1011', 'MRC-004', '08/02/2026', 'PAYMENT', '£', '£3,241.11', 'SETTLED', '2026-02-08 12:15:00');
INSERT INTO public.raw_ledger_events VALUES ('EVT-1012', 'MRC-005', '16/02/2026', 'payment', 'KES', '121794.87', 'SETTLED', '2026-02-16 18:05:00');
INSERT INTO public.raw_ledger_events VALUES ('EVT-1012B', 'MRC-005', '17/02/2026', 'PAYMENT', 'KES', 'ERROR_NULL', 'SETTLED', '2026-02-17 08:00:00');
INSERT INTO public.raw_ledger_events VALUES ('EVT-1013', 'MRC-001', '03/03/2026', 'PAYMENT', 'KES', '246,753.25', 'SETTLED', '2026-03-03 09:00:00');
INSERT INTO public.raw_ledger_events VALUES ('EVT-1014', 'MRC-001', '18/03/2026', 'REFUND', 'KES', 'KES 38,961.04', 'SETTLED', '2026-03-18 14:20:00');
INSERT INTO public.raw_ledger_events VALUES ('EVT-1015', 'MRC-002', '2026-03-11', 'PAYMENT', 'USD', '$4,500.00', 'SETTLED', '2026-03-11 10:10:00');
INSERT INTO public.raw_ledger_events VALUES ('EVT-1016', 'MRC-003', '03/09/2026', 'PAYMENT', 'USD', '2,100.00', 'COMPLETED', '2026-03-09 15:40:00');
INSERT INTO public.raw_ledger_events VALUES ('EVT-1017', 'MRC-004', '15/03/2026', 'PAYMENT', 'GBP', '3593.75', 'SETTLED', '2026-03-15 11:25:00');
INSERT INTO public.raw_ledger_events VALUES ('EVT-1018', 'MRC-005', '12/03/2026', 'PAYMENT', 'KES', '181,818.18', 'SETTLED', '2026-03-12 13:50:00');
INSERT INTO public.raw_ledger_events VALUES ('EVT-1019', 'MRC-006', '03/05/2026', 'payment', 'USD', '$5,000.00', 'SETTLED', '2026-03-05 16:30:00');
INSERT INTO public.raw_ledger_events VALUES ('EVT-1019', 'MRC-006', '03/05/2026', 'payment', 'USD', '$5,000.00', 'SETTLED', '2026-03-05 16:30:00');
INSERT INTO public.raw_ledger_events VALUES ('EVT-1020', 'MRC-001', '07/04/2026', 'PAYMENT', 'KES', '287,581.70', 'SETTLED', '2026-04-07 10:00:00');
INSERT INTO public.raw_ledger_events VALUES ('EVT-1021', 'MRC-002', '2026-04-14', 'PAYMENT', 'USD', '$4,800.00', 'SETTLED', '2026-04-14 11:30:00');
INSERT INTO public.raw_ledger_events VALUES ('EVT-1022', 'MRC-002', '2026-04-25', 'CHARGEBACK', 'USD', '-600.00', 'SETTLED', '2026-04-25 14:45:00');
INSERT INTO public.raw_ledger_events VALUES ('EVT-1023', 'MRC-003', '04/19/2026', 'PAYMENT', 'USD', '3,100.00', 'SETTLED', '2026-04-19 09:15:00');
INSERT INTO public.raw_ledger_events VALUES ('EVT-1024', 'MRC-004', '11/04/2026', 'PAYMENT', 'GBP', '£3,058.82', 'COMPLETED', '2026-04-11 17:10:00');
INSERT INTO public.raw_ledger_events VALUES ('EVT-1025', 'MRC-005', '21/04/2026', 'PAYMENT', 'KES', '241,830.07', 'SETTLED', '2026-04-21 12:00:00');
INSERT INTO public.raw_ledger_events VALUES ('EVT-1026', 'MRC-006', '04/16/2026', 'PAYMENT', 'USD', '$6,200.00', 'SETTLED', '2026-04-16 15:00:00');
INSERT INTO public.raw_ledger_events VALUES ('EVT-1027', 'MRC-001', '06/05/2026', 'PAYMENT', 'KES', '336,787.56', 'SETTLED', '2026-05-06 08:40:00');
INSERT INTO public.raw_ledger_events VALUES ('EVT-1028', 'MRC-002', '2026-05-12', 'PAYMENT', 'USD', '$5,200.00', 'SETTLED', '2026-05-12 10:20:00');
INSERT INTO public.raw_ledger_events VALUES ('EVT-1029', 'MRC-003', '05/15/2026', 'PAYMENT', 'USD', '$3,400.00', 'FAILED', '2026-05-15 13:10:00');
INSERT INTO public.raw_ledger_events VALUES ('EVT-1030', 'MRC-004', '18/05/2026', 'PAYMENT', 'GBP', '3953.49', 'SETTLED', '2026-05-18 14:55:00');
INSERT INTO public.raw_ledger_events VALUES ('EVT-1031', 'MRC-005', '20/05/2026', 'PAYMENT', 'KES', '297,927.46', 'SETTLED', '2026-05-20 11:05:00');
INSERT INTO public.raw_ledger_events VALUES ('EVT-1032', 'MRC-005', '27/05/2026', 'REFUND', 'KES', '25906.74', 'SETTLED', '2026-05-27 16:40:00');
INSERT INTO public.raw_ledger_events VALUES ('EVT-1033', 'MRC-006', '05/10/2026', 'PAYMENT', 'USD', '$5,800.00', 'SETTLED', '2026-05-10 09:50:00');
INSERT INTO public.raw_ledger_events VALUES ('EVT-1033P', 'MRC-006', '05/28/2026', 'PAYOUT', 'USD', '10000.00', 'SETTLED', '2026-05-28 17:00:00');
INSERT INTO public.raw_ledger_events VALUES ('EVT-1034', 'MRC-001', '08/06/2026', 'PAYMENT', 'KES', '400,000.00', 'SETTLED', '2026-06-08 10:15:00');
INSERT INTO public.raw_ledger_events VALUES ('EVT-1035', 'MRC-002', '2026-06-14', 'PAYMENT', 'USD', '$6,000.00', 'SETTLED', '2026-06-14 12:30:00');
INSERT INTO public.raw_ledger_events VALUES ('EVT-1036', 'MRC-003', '06/11/2026', 'PAYMENT', 'USD', '2,900.00', 'SETTLED', '2026-06-11 14:00:00');
INSERT INTO public.raw_ledger_events VALUES ('EVT-1037', 'MRC-004', '22/06/2026', 'PAYMENT', 'GBP', '£4,280.16', 'SETTLED', '2026-06-22 15:20:00');
INSERT INTO public.raw_ledger_events VALUES ('EVT-1038', 'MRC-005', '19/06/2026', 'PAYMENT', 'KES', '354,838.71', 'COMPLETED', '2026-06-19 09:45:00');
INSERT INTO public.raw_ledger_events VALUES ('EVT-1039', 'MRC-006', '06/17/2026', 'PAYMENT', 'USD', '$7,400.00', 'SETTLED', '2026-06-17 16:10:00');
INSERT INTO public.raw_ledger_events VALUES ('EVT-1040', 'MRC-006', '06/28/2026', 'PAYMENT', 'USD', '$1,500.00', 'FAILED', '2026-06-28 18:00:00');


--
-- Data for Name: raw_merchants; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.raw_merchants VALUES (' mrc-001 ', '  savannah roasters ltd ', 'Food & Beverage', 'Kenya', '03/01/2026', '2026-01-03 08:00:00');
INSERT INTO public.raw_merchants VALUES ('MRC-001', 'Savannah Roasters Ltd', 'F&B / Cafe', 'KE', '2026-01-03', '2026-02-10 14:30:00');
INSERT INTO public.raw_merchants VALUES ('MRC-002', 'Kilimani Tech Hub', 'SaaS & Coworking', '254', '10/01/2026', '2026-01-10 09:15:00');
INSERT INTO public.raw_merchants VALUES ('mrc-003', 'Hudson Street Goods', 'Retail', 'USA', '01/15/2026', '2026-01-15 11:00:00');
INSERT INTO public.raw_merchants VALUES ('MRC-004', 'Thames Digital Media', 'Agency', 'United Kingdom', '02/02/2026', '2026-02-02 10:00:00');
INSERT INTO public.raw_merchants VALUES ('MRC-005', 'Nairobi Fresh Mart', NULL, 'ke', '14/02/2026', '2026-02-14 12:00:00');
INSERT INTO public.raw_merchants VALUES ('MRC-005', 'Nairobi Fresh Mart', 'Grocery', 'KE', '2026-02-14', '2026-03-01 09:00:00');
INSERT INTO public.raw_merchants VALUES ('MRC-006', 'Austin Cloud Labs', 'SaaS & Coworking', 'us', '03/01/2026', '2026-03-01 16:00:00');
INSERT INTO public.raw_merchants VALUES ('TEST-001', 'Internal QA Sandbox', 'Internal', 'KE', '2026-01-01', '2026-01-01 00:00:00');
INSERT INTO public.raw_merchants VALUES (NULL, 'Ghost Merchant', 'Unknown', 'US', '2026-01-01', '2026-01-01 00:00:00');


--
-- PostgreSQL database dump complete
--

\unrestrict dplc5Y6ahgaCY4M9aX2ZptdUdbePbu7e3K7f0aJpmy0a4EgvltpFAdeuTZaBaPc

