CREATE OR REPLACE VIEW stg_fx_rates AS
 SELECT upper(TRIM(BOTH FROM currency_code)) AS currency_code,
    to_date(effective_month, 'YYYY-MM'::text) AS effective_month,
    (rate_to_usd)::numeric(18,6) AS rate_to_usd
   FROM raw_fx_rates;

CREATE OR REPLACE VIEW stg_ledger_events AS
 WITH clean_cte AS (
         SELECT upper(TRIM(BOTH FROM r.event_id)) AS event_id,
            upper(TRIM(BOTH FROM r.merchant_id)) AS merchant_id,
            TRIM(BOTH FROM r.event_date_raw) AS event_date_raw,
            upper(TRIM(BOTH FROM r.event_type)) AS event_type,
                CASE
                    WHEN (upper(TRIM(BOTH FROM r.currency_raw)) = ANY (ARRAY['$'::text, 'USD'::text])) THEN 'USD'::text
                    WHEN (upper(TRIM(BOTH FROM r.currency_raw)) = ANY (ARRAY['KES'::text, 'KSH'::text])) THEN 'KES'::text
                    WHEN (upper(TRIM(BOTH FROM r.currency_raw)) = ANY (ARRAY['£'::text, 'GBP'::text])) THEN 'GBP'::text
                    ELSE NULL::text
                END AS currency_clean,
                CASE
                    WHEN ((regexp_replace(r.amount_raw, '[^0-9.-]'::text, ''::text, 'g'::text) ~ '^-?\d+(\.\d+)?$'::text) AND (upper(TRIM(BOTH FROM r.event_type)) = ANY (ARRAY['REFUND'::text, 'CHARGEBACK'::text, 'PAYOUT'::text]))) THEN (- abs((regexp_replace(r.amount_raw, '[^0-9.-]'::text, ''::text, 'g'::text))::numeric(18,2)))
                    WHEN ((regexp_replace(r.amount_raw, '[^0-9.-]'::text, ''::text, 'g'::text) ~ '^-?\d+(\.\d+)?$'::text) AND (upper(TRIM(BOTH FROM r.event_type)) = 'PAYMENT'::text)) THEN abs((regexp_replace(r.amount_raw, '[^0-9.-]'::text, ''::text, 'g'::text))::numeric(18,2))
                    ELSE NULL::numeric
                END AS amount_clean,
                CASE
                    WHEN (upper(TRIM(BOTH FROM r.status_raw)) = ANY (ARRAY['SETTLED'::text, 'COMPLETED'::text])) THEN 'SETTLED'::text
                    ELSE upper(TRIM(BOTH FROM r.status_raw))
                END AS status_clean,
            r.ingested_at,
            m.country_clean,
            row_number() OVER (PARTITION BY (upper(TRIM(BOTH FROM r.event_id))) ORDER BY r.ingested_at DESC) AS rn
           FROM (raw_ledger_events r
             JOIN stg_merchants m ON ((upper(TRIM(BOTH FROM r.merchant_id)) = m.merchant_id)))
        )
 SELECT event_id,
    merchant_id,
        CASE
            WHEN (event_date_raw ~ '^\d{4}-\d{1,2}-\d{1,2}A\d{2}:\d{2}:\d{2}A$'::text) THEN to_date(event_date_raw, 'YYYY-MM-DD'::text)
            WHEN (event_date_raw ~ '^\d{4}-\d{1,2}-\d{1,2}T\d{2}:\d{2}:\d{2}Z$'::text) THEN to_date(event_date_raw, 'YYYY-MM-DD'::text)
            WHEN (event_date_raw ~ '^\d{4}-\d{1,2}-\d{1,2}$'::text) THEN to_date(event_date_raw, 'YYYY-MM-DD'::text)
            WHEN ((event_date_raw ~ '^\d{1,2}/\d{1,2}/\d{4}$'::text) AND (country_clean = 'US'::text)) THEN to_date(event_date_raw, 'MM/DD/YYYY'::text)
            WHEN ((event_date_raw ~ '^\d{1,2}/\d{1,2}/\d{4}$'::text) AND (country_clean = ANY (ARRAY['KE'::text, 'UK'::text]))) THEN to_date(event_date_raw, 'DD/MM/YYYY'::text)
            ELSE NULL::date
        END AS event_date_clean,
    event_type,
    currency_clean,
    country_clean,
    amount_clean,
    status_clean,
    ingested_at
   FROM clean_cte
  WHERE ((rn = 1) AND (amount_clean IS NOT NULL));

CREATE OR REPLACE VIEW stg_merchants AS
 WITH active_merchant AS (
         SELECT upper(TRIM(BOTH FROM raw_merchants.merchant_id)) AS merchant_id,
            initcap(TRIM(BOTH FROM raw_merchants.business_name)) AS business_name,
            COALESCE(NULLIF(initcap(TRIM(BOTH FROM raw_merchants.category)), ''::text), 'UNKNOWN'::text) AS category,
                CASE
                    WHEN (upper(TRIM(BOTH FROM raw_merchants.country_raw)) = ANY (ARRAY['KENYA'::text, 'KE'::text, '254'::text])) THEN 'KE'::text
                    WHEN (upper(TRIM(BOTH FROM raw_merchants.country_raw)) = ANY (ARRAY['USA'::text, 'US'::text])) THEN 'US'::text
                    WHEN (upper(TRIM(BOTH FROM raw_merchants.country_raw)) = ANY (ARRAY['UNITED KINGDOM'::text, 'UK'::text])) THEN 'UK'::text
                    ELSE 'UNKNOWN'::text
                END AS country_clean,
            raw_merchants.onboarded_raw,
            raw_merchants.updated_at
           FROM raw_merchants
          WHERE ((upper(TRIM(BOTH FROM raw_merchants.merchant_id)) IS NOT NULL) AND (upper(TRIM(BOTH FROM raw_merchants.merchant_id)) ~~* 'MRC%'::text))
        )
 SELECT merchant_id,
    business_name,
    category,
    country_clean,
        CASE
            WHEN (TRIM(BOTH FROM onboarded_raw) ~ '^\d{4}-\d{1,2}-\d{1,2}$'::text) THEN to_date(TRIM(BOTH FROM onboarded_raw), 'YYYY-MM-DD'::text)
            WHEN ((TRIM(BOTH FROM onboarded_raw) ~ '^\d{1,2}/\d{1,2}/\d{4}$'::text) AND (country_clean = ANY (ARRAY['UK'::text, 'KE'::text]))) THEN to_date(TRIM(BOTH FROM onboarded_raw), 'DD/MM/YYYY'::text)
            WHEN ((TRIM(BOTH FROM onboarded_raw) ~ '^\d{1,2}/\d{1,2}/\d{4}$'::text) AND (country_clean = 'US'::text)) THEN to_date(TRIM(BOTH FROM onboarded_raw), 'MM/DD/YYYY'::text)
            ELSE NULL::date
        END AS onboarded_date,
    updated_at
   FROM active_merchant;

