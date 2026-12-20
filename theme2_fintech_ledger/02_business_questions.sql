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

-- AI SOLUTION --
-- 3. CFO — Q2 Kenya Growth vs. Currency Fluctuations
WITH eligible_events AS (
    SELECT
        l.merchant_id,
        l.event_date_clean,
        l.currency_clean,
        l.amount_clean,
        CASE
            WHEN l.event_date_clean < DATE '2026-04-01' THEN 'Q1'
            ELSE 'Q2'
        END AS quarter_name
    FROM stg_ledger_events AS l
    WHERE l.country_clean = 'KE'
      AND l.status_clean = 'SETTLED'
      AND l.event_type IN ('PAYMENT', 'REFUND', 'CHARGEBACK')
      AND l.event_date_clean >= DATE '2026-01-01'
      AND l.event_date_clean <  DATE '2026-07-01'
),
events_with_fx AS (
    SELECT
        e.*,
        actual_fx.rate_to_usd AS actual_rate,
        actual_fx.effective_month AS actual_rate_month,
        jan_fx.rate_to_usd AS january_rate
    FROM eligible_events AS e
    LEFT JOIN LATERAL (
        SELECT
            f.rate_to_usd,
            f.effective_month
        FROM stg_fx_rates AS f
        WHERE f.currency_code = e.currency_clean
          AND f.effective_month <=
              DATE_TRUNC('month', e.event_date_clean)::DATE
        ORDER BY f.effective_month DESC
        LIMIT 1
    ) AS actual_fx ON TRUE
    LEFT JOIN LATERAL (
        SELECT f.rate_to_usd
        FROM stg_fx_rates AS f
        WHERE f.currency_code = e.currency_clean
          AND f.effective_month = DATE '2026-01-01'
        LIMIT 1
    ) AS jan_fx ON TRUE
),
merchant_totals AS (
    SELECT
        merchant_id,

        CASE
            WHEN COUNT(*) FILTER (
                WHERE quarter_name = 'Q1' AND actual_rate IS NULL
            ) > 0 THEN NULL
            ELSE COALESCE(
                SUM(amount_clean * actual_rate)
                    FILTER (WHERE quarter_name = 'Q1'),
                0
            )
        END AS q1_actual_usd,

        CASE
            WHEN COUNT(*) FILTER (
                WHERE quarter_name = 'Q2' AND actual_rate IS NULL
            ) > 0 THEN NULL
            ELSE COALESCE(
                SUM(amount_clean * actual_rate)
                    FILTER (WHERE quarter_name = 'Q2'),
                0
            )
        END AS q2_actual_usd,

        CASE
            WHEN COUNT(*) FILTER (
                WHERE quarter_name = 'Q1' AND january_rate IS NULL
            ) > 0 THEN NULL
            ELSE COALESCE(
                SUM(amount_clean * january_rate)
                    FILTER (WHERE quarter_name = 'Q1'),
                0
            )
        END AS q1_january_fx_usd,

        CASE
            WHEN COUNT(*) FILTER (
                WHERE quarter_name = 'Q2' AND january_rate IS NULL
            ) > 0 THEN NULL
            ELSE COALESCE(
                SUM(amount_clean * january_rate)
                    FILTER (WHERE quarter_name = 'Q2'),
                0
            )
        END AS q2_january_fx_usd,

        COUNT(*) FILTER (
            WHERE quarter_name = 'Q1' AND actual_rate IS NULL
        ) AS q1_missing_fx_rows,

        COUNT(*) FILTER (
            WHERE quarter_name = 'Q2' AND actual_rate IS NULL
        ) AS q2_missing_fx_rows,

        COUNT(*) FILTER (
            WHERE quarter_name = 'Q1'
              AND actual_rate_month <
                  DATE_TRUNC('month', event_date_clean)::DATE
        ) AS q1_fallback_fx_rows,

        COUNT(*) FILTER (
            WHERE quarter_name = 'Q2'
              AND actual_rate_month <
                  DATE_TRUNC('month', event_date_clean)::DATE
        ) AS q2_fallback_fx_rows,

        COUNT(*) FILTER (
            WHERE quarter_name = 'Q1' AND january_rate IS NULL
        ) AS q1_missing_january_rate_rows,

        COUNT(*) FILTER (
            WHERE quarter_name = 'Q2' AND january_rate IS NULL
        ) AS q2_missing_january_rate_rows

    FROM events_with_fx
    GROUP BY merchant_id
)
SELECT
    merchant_id,
    ROUND(q1_actual_usd, 2) AS q1_actual_usd,
    ROUND(q2_actual_usd, 2) AS q2_actual_usd,
    ROUND(q1_january_fx_usd, 2) AS q1_at_january_rates_usd,
    ROUND(q2_january_fx_usd, 2) AS q2_at_january_rates_usd,

    ROUND(q2_actual_usd - q1_actual_usd, 2)
        AS actual_q2_vs_q1_change_usd,

    ROUND(q2_january_fx_usd - q1_january_fx_usd, 2)
        AS business_change_at_january_rates_usd,

    ROUND(
        (q2_actual_usd - q2_january_fx_usd)
        - (q1_actual_usd - q1_january_fx_usd),
        2
    ) AS fx_effect_on_q1_to_q2_change_usd,

    q1_missing_fx_rows,
    q2_missing_fx_rows,
    q1_fallback_fx_rows,
    q2_fallback_fx_rows,
    q1_missing_january_rate_rows,
    q2_missing_january_rate_rows
FROM merchant_totals
ORDER BY merchant_id;
