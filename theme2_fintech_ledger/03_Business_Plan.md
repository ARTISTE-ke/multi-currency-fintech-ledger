## QUESTION 7 PLAN

#### 7. @Risk_Ops:
> *"Hey, can you pull a running USD balance per merchant across all settled ledger events so we can flag anyone whose balance ever dipped negative? Also show the exact event where they hit their lowest point."*

#### Solution:
* Risk_Ops wants a running USD balance per merchant across all settled events to flag any merchant whose balance ever dropped below zero.
* All settled ledger events are included: `PAYMENT`, `REFUND`, `CHARGEBACK`, and `PAYOUT`.
* The running USD balance is evaluated on every single settled transaction event per merchant—not aggregated daily or monthly—so we catch any intraday negative dip and pinpoint the exact event where they hit their lowest point.

### CTE PLANNING
* **Final Query:** `merchant_id`, `business_name`, running USD balance per event, negative-dip flag (`Yes` / `No`), and the exact event (`lowest_point`) where the merchant hit their lowest balance.

#### CTE 4: Ranking & Flagging
* Flag any merchant whose running USD balance ever dipped below `0` using a merchant-level window check (`MIN(running_balance) OVER (PARTITION BY merchant_id) < 0`).
* Rank each merchant's events using `ROW_NUMBER()` ordered by `running_balance ASC` with deterministic timestamp tie-breakers to isolate the exact lowest-point event.

#### CTE 3: Running USD Balance
* Calculate the cumulative running USD balance per merchant across all settled events using `SUM(...) OVER (PARTITION BY merchant_id ORDER BY ... ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)`.
* Join deduplicated current merchants to the settled ledger events.

#### CTE 2: FX Conversion
* Filter `stg_ledger_events` to `SETTLED` events only.
* `LEFT JOIN` `stg_fx_rates` on currency and truncated month (`DATE_TRUNC('month', ...)`) to convert all amounts to USD.

#### CTE 1: Merchant Deduplication (SCD Type 2)
* Deduplicate `stg_merchants` using `DISTINCT ON` to retain strictly the latest active record per merchant and prevent join fan-out.

### FINDINGS:
* No merchant ever dipped below `$0` across Q1–Q2 2026, demonstrating steady positive liquidity across all active merchant accounts.

### RECOMMENDATIONS:
* No liquidity intervention is required; all merchants maintained a positive USD balance throughout Q1–Q2 2026.
