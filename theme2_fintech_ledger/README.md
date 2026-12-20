# Theme 2: Multi-Currency Fintech Ledger & Merchant Analytics

A PostgreSQL data-cleaning and financial analytics project simulating a multi-currency payment processor (`USD`, `KES`, `GBP`). Raw, inconsistent ledger events, FX rates, and Slowly Changing Dimension (SCD) merchant records are cleaned into staging views and queried to answer executive finance and risk questions.

## Architecture & Data Lineage

The numbered scripts run from raw seed data, through cleaned staging views, to business analysis:

```mermaid
flowchart TD
    subgraph Seed["1. Schema and seed (00_schema_and_seed.sql)"]
        R1["raw_fx_rates"]
        R2["raw_ledger_events"]
        R3["raw_merchants"]
    end

    subgraph Staging["2. Staging views (01_staging_views.sql)"]
        S1["stg_fx_rates<br/>(Standardized monthly rates)"]
        S2["stg_ledger_events<br/>(Deduplicated, signed amounts, unified statuses)"]
        S3["stg_merchants<br/>(Merchant records and country)"]
    end

    subgraph Analytics["3. Business questions (02_business_questions.sql)"]
        B1["1. Net sales and merchant balances"]
        B2["2. Platform fee audit"]
        B3["3. Q2 growth vs. FX movement"]
    end

    R1 --> S1
    R2 --> S2
    R3 --> S3
    S1 & S2 & S3 --> B1
    S1 & S2 & S3 --> B2
    S1 & S2 --> B3
    R3 --> B2
```

## How to Recreate from Scratch

1. Clone this repository:
   ```bash
   git clone https://github.com/ARTISTE-ke/multi-currency-fintech-ledger.git
   ```
2. Open **pgAdmin 4** or **`psql`**, create a database, and run the SQL files in order:
   1. **`00_schema_and_seed.sql`** — Creates the raw tables (`raw_fx_rates`, `raw_ledger_events`, `raw_merchants`) and loads the seed data.
   2. **`01_staging_views.sql`** — Builds the cleaned staging views with standardized currencies, dates, signs, statuses, and deduplication.
   3. **`02_business_questions.sql`** — Runs the analytical queries against the staging views.

## Data Cleaning Highlights (`01_staging_views.sql`)

- **Currency & Amount Standardization:** Normalizes mixed currency symbols (`$`, `KES`, `KSH`, `£`) into ISO codes and enforces consistent accounting signs (positive for `PAYMENT`, negative for `REFUND`, `CHARGEBACK`, and `PAYOUT`).
- **Status Normalization:** Maps inconsistent transaction states (`COMPLETED`, `SETTLED`) into a unified `SETTLED` status.
- **Deduplication & SCD Prep:** Uses `ROW_NUMBER()` window functions to deduplicate raw ledger events by `event_id` and clean merchant historical snapshots by `updated_at`.

## Business Questions (`02_business_questions.sql`)

1. **VP of Finance — Net Sales & Remaining Merchant Balances (Jan–Jun 2026):** Calculates successful sales, refunds/disputes, net sales, payouts, and remaining balances in USD.
2. **Head of Billing — Platform Fee Audit by Industry & Country:** Calculates processing, cross-border, and chargeback fees using historical merchant industry and lifetime-volume pricing tiers.
3. **CFO — Q2 Kenya Growth vs. Currency Fluctuations:** Compares actual Q1/Q2 USD revenue with January-rate revenue, separating constant-rate business change from the FX effect.
