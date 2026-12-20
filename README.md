# Multi-Currency Fintech Ledger & Merchant Analytics

A PostgreSQL data-cleaning and financial analytics project simulating a multi-currency payment processor (`USD`, `KES`, `GBP`). Raw, inconsistent ledger events, FX rates, and Slowly Changing Dimension (SCD) merchant records are cleaned into staging views and queried to answer executive finance and risk questions.

## Architecture & Data Lineage

```mermaid
flowchart TD
    subgraph Raw["1. Raw Layer (00_schema_and_seed.sql)"]
        R1["raw_fx_rates"]
        R2["raw_ledger_events"]
        R3["raw_merchants"]
    end

    subgraph Staging["2. Staging Views (01_staging_views.sql)"]
        S1["stg_fx_rates<br/>(Standardized monthly rates)"]
        S2["stg_ledger_events<br/>(Deduplicated, signed amounts, unified statuses)"]
        S3["stg_merchants<br/>(Deduplicated SCD history)"]
    end

    subgraph Analytics["3. Business Analytics (02_business_questions.sql)"]
        B1["VP of Finance<br/>Net Sales & Remaining Balances (Jan–Jun 2026)"]
        B2["Head of Billing<br/>Platform Fee Audit by Industry & Country"]
    end

    R1 --> S1
    R2 --> S2
    R3 --> S3

    S1 & S2 --> B1
    S1 & S2 & S3 --> B2
```

## How to Recreate from Scratch

1. Clone this repository:
   ```bash
   git clone https://github.com
   ```
2. Open **pgAdmin 4** or **`psql`**, create a new database, and execute the scripts in order:
   1. **`00_schema_and_seed.sql`** — Creates the raw tables (`raw_fx_rates`, `raw_ledger_events`, `raw_merchants`) and loads the messy seed data.
   2. **`01_staging_views.sql`** — Builds the cleaned staging views (`stg_fx_rates`, `stg_ledger_events`, `stg_merchants`).
   3. **`02_business_questions.sql`** — Runs the analytical queries answering the executive finance and billing questions.

## Data Cleaning Highlights (`01_staging_views.sql`)

- **Currency & Amount Standardization:** Normalizes mixed currency symbols (`$`, `KES`, `KSH`, `£`) into ISO codes and enforces consistent accounting signs (positive for `PAYMENT`, negative for `REFUND`, `CHARGEBACK`, and `PAYOUT`).
- **Status Normalization:** Maps inconsistent transaction states (`COMPLETED`, `SETTLED`) into a unified `SETTLED` status.
- **Deduplication & SCD Prep:** Uses `ROW_NUMBER()` window functions to deduplicate raw ledger events by `event_id` and clean merchant historical snapshots by `updated_at`.

## Business Questions (`02_business_questions.sql`)

1. **VP of Finance — Net Sales & Remaining Merchant Balances (Jan–Jun 2026):**
   Calculates total successful sales, refunds/disputes, net sales, settled payouts, and remaining unpaid merchant balances—converted to `USD` using the transaction month's FX rate.
2. **Head of Billing — Platform Fee Audit by Industry & Country:**
   Calculates payment processing, cross-border, and chargeback fees by applying each merchant's lifetime-volume pricing tier alongside their point-in-time historical industry classification.

