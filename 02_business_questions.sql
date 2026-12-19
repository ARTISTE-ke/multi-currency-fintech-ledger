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
    FROM stg_ledger_events l
    LEFT JOIN stg_fx_rates f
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
    FROM platform_fees p
    INNER JOIN raw_merchants m
        ON p.merchant_id = UPPER(TRIM(m.merchant_id))
       AND m.updated_at::DATE <= p.event_date_clean
    INNER JOIN stg_merchants s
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
