# Theme 2: Multi-Currency Fintech Ledger & Merchant Analytics

A PostgreSQL data-cleaning and financial analytics project simulating a multi-currency payment processor (`USD`, `KES`, `GBP`). Raw, inconsistent ledger events, FX rates, and merchant records are cleaned into staging views and queried to answer executive finance and risk questions.

## Data Pipeline

```mermaid
flowchart TD
    A["00_schema_and_seed.sql"] --> B["Raw tables and seed data"]
    B --> C["01_staging_views.sql"]
    C --> D["Cleaned stg_* views"]
    D --> E["02_business_questions.sql"]
    E --> F["Business-question results"]
```

## How to Recreate from Scratch

Run the SQL files in order in **pgAdmin 4** or **`psql`**:

1. **`00_schema_and_seed.sql`** — Creates the raw tables (`raw_fx_rates`, `raw_ledger_events`, `raw_merchants`) and loads the messy seed data.
2. **`01_staging_views.sql`** — Builds the cleaned staging views (`stg_fx_rates`, `stg_ledger_events`, `stg_merchants`) with standardized currencies, dates, signs, and deduplication.
3. **`02_business_questions.sql`** — Runs the analytical queries against the staging views to answer the business questions.

## Data Cleaning Highlights (`01_staging_views.sql`)

- **Currency & Amount Standardization:** Normalizes symbols (`$`, `KES`, `KSH`, `£`) and enforces consistent signs (positive for `PAYMENT`, negative for `REFUND`, `CHARGEBACK`, and `PAYOUT`).
- **Status Normalization:** Maps `COMPLETED` and `SETTLED` into a unified `SETTLED` status.
- **Deduplication:** Uses `ROW_NUMBER()` to deduplicate raw ledger events by `event_id` and merchant history by `updated_at`.

## Business Questions (`02_business_questions.sql`)

1. **VP of Finance — Net Sales & Remaining Merchant Balances (Jan–Jun 2026):**
   Calculates total successful sales, refunds/disputes, net sales, settled payouts, and remaining unpaid merchant balances—all converted to USD using the transaction month's FX rate.

3. **CFO — Q2 Kenya Growth vs. Currency Fluctuations:**
   Compares Q1 and Q2 net revenue in actual USD with the result at frozen January 2026 FX rates, separating the constant-rate business change from the FX effect.
