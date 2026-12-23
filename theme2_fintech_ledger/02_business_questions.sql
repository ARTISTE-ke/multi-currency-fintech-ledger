-- ============================================================================
-- THEME 2: MULTI-CURRENCY FINTECH LEDGER & MERCHANT ANALYTICS
-- Business Questions
-- ============================================================================

-- 1. VP of Finance — Net Sales & Remaining Merchant Balances (Jan–Jun 2026)
WITH single_merch AS (
    SELECT
        merchant_id,
        business_name,
        ROW_NUMBER() OVER (PARTITION BY merchant_id ORDER BY updated_at DESC) AS rnk
    FROM stg_merchants
)
SELECT
    mr.merchant_id,
    mr.business_name,
    ROUND(SUM(l.amount_clean * f.rate_to_usd) FILTER (WHERE l.event_type = 'PAYMENT' AND l.status_clean = 'SETTLED'), 2) AS total_succ_sales,
    ROUND(COALESCE(SUM(ABS(l.amount_clean * f.rate_to_usd)) FILTER (WHERE l.event_type IN ('REFUND', 'CHARGEBACK') AND l.status_clean = 'SETTLED'), 0), 2) AS total_refund_dispute,
    ROUND(SUM(l.amount_clean * f.rate_to_usd) FILTER (WHERE l.event_type IN ('PAYMENT', 'REFUND', 'CHARGEBACK') AND l.status_clean = 'SETTLED'), 2) AS net_sales,
    ROUND(COALESCE(SUM(ABS(l.amount_clean * f.rate_to_usd)) FILTER (WHERE l.event_type = 'PAYOUT' AND l.status_clean = 'SETTLED'), 0), 2) AS total_payout,
    ROUND(
        COALESCE(SUM(l.amount_clean * f.rate_to_usd) FILTER (WHERE l.event_type IN ('PAYMENT', 'REFUND', 'CHARGEBACK') AND l.status_clean = 'SETTLED'), 0)
      - COALESCE(SUM(ABS(l.amount_clean * f.rate_to_usd)) FILTER (WHERE l.event_type = 'PAYOUT' AND l.status_clean = 'SETTLED'), 0)
    , 2) AS total_owed
FROM single_merch mr
INNER JOIN stg_ledger_events l
    ON mr.merchant_id = l.merchant_id
INNER JOIN stg_fx_rates f
    ON l.currency_clean = f.currency_code
   AND DATE_TRUNC('month', l.event_date_clean)::DATE = f.effective_month
WHERE mr.rnk = 1
  AND l.event_date_clean >= '2026-01-01'
  AND l.event_date_clean <  '2026-07-01'
GROUP BY mr.merchant_id, mr.business_name
ORDER BY mr.merchant_id;

-- 2. Head of Billing — Platform Fee Audit by Industry & Country
WITH usd_events AS (
    SELECT
        l.event_id,
        l.merchant_id,
        l.event_date_clean,
        l.event_type,
        l.currency_clean,
        l.status_clean,
        CASE
            WHEN l.currency_clean = 'USD' THEN l.amount_clean
            ELSE l.amount_clean * f.rate_to_usd
        END AS amount_in_usd
    FROM stg_ledger_events AS l
    LEFT JOIN stg_fx_rates AS f
        ON l.currency_clean = f.currency_code
       AND DATE_TRUNC('month', l.event_date_clean)::DATE = f.effective_month
),
prior_sales AS (
    SELECT
        *,
        COALESCE(
            SUM(CASE
                WHEN event_type = 'PAYMENT' AND status_clean = 'SETTLED' THEN amount_in_usd
                ELSE 0
            END) OVER (
                PARTITION BY merchant_id
                ORDER BY event_date_clean, event_id
                ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING
            ),
            0
        ) AS prior_total_sales
    FROM usd_events
),
platform_fees AS (
    SELECT
        event_id,
        merchant_id,
        event_date_clean,
        currency_clean,
        event_type,
        ROUND(
            CASE
                WHEN event_type = 'PAYMENT' AND status_clean = 'SETTLED' THEN
                    (CASE WHEN prior_total_sales < 10000 THEN 0.029 ELSE 0.024 END) * amount_in_usd
                    + 0.30
                    + CASE WHEN currency_clean <> 'USD' THEN 0.015 * amount_in_usd ELSE 0 END
                WHEN event_type = 'CHARGEBACK' THEN 15.00
                ELSE 0
            END,
            2
        ) AS platform_fee_usd
    FROM prior_sales
),
merchant_history AS (
    SELECT DISTINCT ON (p.event_id)
        p.event_id,
        p.platform_fee_usd,
        COALESCE(UPPER(NULLIF(INITCAP(TRIM(m.category)), '')), 'Unknown') AS industry,
        s.country_clean AS country
    FROM platform_fees AS p
    INNER JOIN raw_merchants AS m
        ON p.merchant_id = UPPER(TRIM(m.merchant_id))
       AND m.updated_at::DATE <= p.event_date_clean
    INNER JOIN stg_merchants AS s
        ON p.merchant_id = s.merchant_id
    ORDER BY p.event_id, m.updated_at DESC
)
SELECT
    industry,
    country,
    ROUND(SUM(platform_fee_usd), 2) AS total_platform_fees_usd
FROM merchant_history
GROUP BY industry, country
ORDER BY total_platform_fees_usd DESC, industry, country;


-- 3. CFO — Q2 Kenya Growth vs. Currency Fluctuations
WITH valid_merchants AS
(
SELECT merchant_id,
       event_date_clean,
       currency_clean,
	   amount_clean,
	   CASE 
	    WHEN event_date_clean < DATE '2026-04-01' THEN 'Q1' ELSE 'Q2' 
	   END AS quarter
FROM stg_ledger_events
WHERE status_clean = 'SETTLED'
AND country_clean = 'KE'
AND event_type IN ('PAYMENT', 'REFUND', 'CHARGEBACK')
AND event_date_clean >= '2026-01-01'
AND event_date_clean < '2026-07-01'
),
fx_events AS
(
SELECT v.*,
       actual_fx.rate_to_usd AS actual_rate,
	   jan_fx.rate_to_usd AS january_rates,
	   actual_fx.effective_month AS actual_rate_month
FROM valid_merchants v
       LEFT JOIN LATERAL (
	     SELECT f.effective_month,
		        f.rate_to_usd
		 FROM stg_fx_rates f
		 WHERE f.currency_code = v.currency_clean 
		  AND f.effective_month <= DATE_TRUNC('month', v.event_date_clean)::DATE
		 ORDER BY f.effective_month DESC
		 LIMIT 1 
	   ) AS actual_fx ON TRUE
	   LEFT JOIN LATERAL (
          SELECT f.rate_to_usd
		  FROM stg_fx_rates f
		  WHERE f.effective_month = DATE '2026-01-01'
		   AND f.currency_code = v.currency_clean
		  LIMIT 1
	   ) AS jan_fx ON TRUE
),
usd_totals AS (
SELECT merchant_id,
       CASE 
        WHEN COUNT(*) FILTER (WHERE quarter = 'Q1' AND actual_rate IS NULL) > 0 THEN NULL 
		ELSE COALESCE(SUM(amount_clean * actual_rate) FILTER (WHERE quarter = 'Q1'), 0)
	   END AS q1_usd_total,
	   CASE 
	    WHEN COUNT(*) FILTER (WHERE quarter = 'Q2' AND actual_rate IS NULL) > 0 THEN NULL
		ELSE COALESCE(SUM(amount_clean * actual_rate) FILTER (WHERE quarter = 'Q2'), 0)
	   END AS q2_usd_total,
	   CASE 
	    WHEN COUNT(*) FILTER (WHERE quarter = 'Q1' AND january_rates IS NULL) > 0 THEN NULL
		ELSE COALESCE(SUM(amount_clean * january_rates) FILTER (WHERE quarter = 'Q1'), 0)
	   END AS q1_jan_fx_total,
	   CASE 
	    WHEN COUNT(*) FILTER (WHERE quarter = 'Q2' AND january_rates IS NULL) > 0 THEN NULL
		ELSE COALESCE(SUM(amount_clean * january_rates) FILTER (WHERE quarter = 'Q2'), 0)
	   END AS q2_jan_fx_total,
	   COUNT(*) FILTER (WHERE quarter = 'Q1' AND actual_rate IS NULL) AS q1_missing_fx,
	   COUNT(*) FILTER (WHERE quarter = 'Q2' AND actual_rate IS NULL) AS q2_missing_fx,
	   COUNT(*) FILTER (WHERE quarter = 'Q1' AND january_rates IS NULL) AS q1_missing_jan,
	   COUNT(*) FILTER (WHERE quarter = 'Q2' AND january_rates IS NULL) AS q2_missing_jan,
	   COUNT(*) FILTER (WHERE quarter = 'Q1' AND actual_rate_month < DATE_TRUNC('month', event_date_clean)::DATE) AS q1_fallback_fx,
	   COUNT(*) FILTER (WHERE quarter = 'Q2' AND actual_rate_month < DATE_TRUNC('month', event_date_clean)::DATE) AS q2_fallback_fx	   
FROM fx_events
GROUP BY merchant_id
)
SELECT merchant_id,
       ROUND(q1_usd_total, 2) AS q1_usd_totals,
	   ROUND(q2_usd_total, 2) AS q2_usd_total,
	   ROUND(q1_jan_fx_total, 2) AS q1_jan_fx_total,
	   ROUND(q2_jan_fx_total, 2) AS q2_jan_fx_total,
	   ROUND((q2_usd_total - q1_usd_total), 2)  AS business_change_at_normal_fx,
	   ROUND((q2_jan_fx_total - q1_jan_fx_total), 2) AS business_change_at_jan_fx,
	   ROUND((q2_usd_total - q1_usd_total) - (q2_jan_fx_total - q1_jan_fx_total), 2) AS actual_business_vs_dollar_change,
	   q1_missing_fx,
	   q2_missing_fx,
	   q1_missing_jan,
	   q2_missing_jan,
	   q1_fallback_fx,
	   q2_fallback_fx
FROM usd_totals


-- 4. Board of Directors — Merchant Retention & Revenue Growth by Cohort --
--Every Merchant's 1st Successfull Payment Month--
WITH merchant_first_month AS
(
SELECT merchant_id,
       DATE_TRUNC('month', MIN(event_date_clean))::DATE AS first_payment_mth
FROM stg_ledger_events l
WHERE event_type = 'PAYMENT'
AND status_clean = 'SETTLED'
GROUP BY 1
),
--Every Individual's Monthly Activity In Dollars--
every_merchant_active_payment AS
(
SELECT l.merchant_id,
       DATE_TRUNC('month', l.event_date_clean)::DATE AS mth_activity,
	   SUM(CASE 
	        WHEN event_type IN ('REFUND', 'CHARGEBACK') THEN 
			-ABS(l.amount_clean) ELSE ABS(l.amount_clean) END * f.rate_to_usd) AS amount_per_mth_usd,
	   COUNT(*) FILTER (WHERE event_type = 'PAYMENT') AS active_payment_count,
	   SUM(CASE 
	     WHEN event_type = 'PAYMENT' THEN (l.amount_clean * f.rate_to_usd) ELSE 0 END) AS payment_total
FROM stg_ledger_events l
LEFT JOIN stg_fx_rates f
 ON l.currency_clean = f.currency_code
AND DATE_TRUNC('month', l.event_date_clean)::DATE = f.effective_month
WHERE event_type IN ('PAYMENT', 'REFUND', 'CHARGEBACK')
AND status_clean = 'SETTLED'
GROUP BY 1, 2
),
--First 6 Individuall Months--
 merchant_6_month_activity AS
(
SELECT f.merchant_id,
       f.first_payment_mth,
	   next_mth_numb,
	   (f.first_payment_mth + make_interval(months := next_mth_numb))::DATE AS mth_activity,
	   COALESCE(a.amount_per_mth_usd, 0) AS amount_per_mth_usd,
 	   COALESCE(a.active_payment_count, 0)::numeric AS active_payment_count,
	   FIRST_VALUE(COALESCE(a.amount_per_mth_usd, 0)) OVER (
	    PARTITION BY f.merchant_id ORDER BY next_mth_numb) AS first_ever_payment
FROM merchant_first_month f
CROSS JOIN generate_series(0, 5) AS next_mth_numb
LEFT JOIN every_merchant_active_payment a
 ON f.merchant_id = a.merchant_id
AND (f.first_payment_mth + make_interval(months := next_mth_numb)) = mth_activity
WHERE (f.first_payment_mth + make_interval(months := next_mth_numb)) <= '2026-06-01'
)
-- Totals According To The Start Month --
SELECT first_payment_mth,
       next_mth_numb,
	   ROUND(COUNT(*) FILTER (WHERE active_payment_count > 0) * 100.0 / COUNT(*), 2) AS active_payment_percent,
	   ROUND(SUM(GREATEST(0, LEAST(amount_per_mth_usd, first_ever_payment))) * 
	    100.0 / NULLIF(SUM(first_ever_payment), 0), 2) AS capped_percent,
	   ROUND(SUM(amount_per_mth_usd) * 100.0 / NULLIF(SUM(first_ever_payment), 0), 2) net_dollar_retention
FROM merchant_6_month_activity
GROUP BY 1,2
ORDER BY 1,2
