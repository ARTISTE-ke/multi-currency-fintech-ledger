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
