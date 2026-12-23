# Multi-Currency Fintech Ledger & Merchant Analytics

A PostgreSQL data-cleaning and financial analytics project that simulates a real-world payment company handling multiple currencies (`USD`, `KES`, and `GBP`).

In this project, messy raw transaction logs, currency exchange rates, and merchant profile histories are cleaned into reliable staging views, then used to answer real executive questions from Finance, Billing, Risk, and the Board of Directors.

---

## How This Project Works (Step-by-Step)

The project is organized into three numbered SQL files that build on top of each other in order:

1. **`00_schema_and_seed.sql` (The Raw Data):** Builds the starting database tables and loads messy, uncleaned sample data—including duplicate transactions, mixed currency symbols, missing values, and test accounts.
2. **`01_staging_views.sql` (The Cleanup Layer):** Cleans and standardizes the raw tables into trustworthy views so our final reports don't break or miscalculate money.
3. **`02_business_questions.sql` (The Executive Reports):** Uses the clean views to answer complex business, revenue, and retention questions.

---

## How to Recreate This Project Yourself

Anyone can run this entire project on their own computer in under 5 minutes:

1. **Download the code:**
   ```bash
   git clone https://github.com
   ```
2. **Open PostgreSQL:** Launch **pgAdmin 4** (or the `psql` command line) and create a new, empty database.
3. **Run the 3 files in exact order:**
   * **First:** Open and run `00_schema_and_seed.sql` to create the raw tables (`raw_fx_rates`, `raw_ledger_events`, `raw_merchants`) and load the data.
   * **Second:** Open and run `01_staging_views.sql` to build the clean views (`stg_fx_rates`, `stg_ledger_events`, `stg_merchants`).
   * **Third:** Open and run `02_business_questions.sql` to view the answers to each business question.

---

## What Was Cleaned in the Data (`01_staging_views.sql`)

Before answering any business questions, the raw data required several real-world fixes:

* **Standardizing Currencies & Money Signs:** Converted messy symbols like `$`, `KES`, `KSH`, and `£` into standard 3-letter codes (`USD`, `KES`, `GBP`). Enforced strict accounting signs so incoming customer payments are always positive (`+`), while refunds, chargebacks, and merchant payouts are always negative (`-`).
* **Unifying Transaction Statuses:** Combined inconsistent labels like `COMPLETED` and `SETTLED` into one clear `SETTLED` status, while keeping failed attempts separated as `FAILED`.
* **Removing Duplicates & Test Accounts:** Filtered out internal QA test accounts (`TEST-001`) and ghost records, and removed duplicate transaction rows so no payment gets counted twice.
* **Tracking Merchant History:** Preserved historical snapshots whenever a merchant changed their business category so past transactions stay tied to the category they were in at the time.

---

## Business Questions Answered (`02_business_questions.sql`)

### 1. VP of Finance — Net Sales & Remaining Merchant Balances
* **What Finance Needed:** A 6-month summary (Jan–Jun 2026) for every active merchant showing total successful sales, total refunds/disputes, net sales, total payouts already sent, and how much money we still owe them.
* **Key Business Rules:** Every transaction must be converted to `USD` using the exact exchange rate from the month that specific transaction happened—not a single flat rate.
* **How It Was Solved:** Filtered for settled events, converted amounts to `USD` by matching each transaction month to `stg_fx_rates`, and subtracted payouts and refunds from gross sales to find the remaining balance owed.

### 2. Head of Billing — Platform Fee Audit by Industry & Country
* **What Billing Needed:** A breakdown of how much fee revenue our platform earned across different merchant industries and countries.
* **Key Business Rules:**
  * Standard processing fee is `2.9% + $0.30` per successful payment until a merchant crosses `$10,000` in lifetime successful sales, after which their rate drops to `2.4% + $0.30` on future payments.
  * Any payment not made in `USD` gets an extra `1.5%` cross-border fee.
  * Processing fees are never refunded when a customer gets a refund.
  * Every chargeback hits the merchant with a flat `$15` penalty.
  * Past transactions must reflect the industry the merchant belonged to *at the exact time of that transaction*.
* **How It Was Solved:** Calculated running lifetime volume per merchant using window functions (`SUM() OVER`) to trigger the `2.4%` discount at the right moment, and matched each transaction date against the merchant's historical category timeline.

### 3. CFO — Q2 Kenya Growth vs. Currency Fluctuations
* **What the CFO Needed:** Kenyan (`KE`) merchant revenue looked much higher in Q2 than Q1, so the CFO needed to know how much of that dollar jump came from real business growth versus swings in the Kenyan Shilling (`KES`) exchange rate.
* **Key Business Rules:** Compare Q1 vs. Q2 net revenue in actual `USD` against what it would have been if exchange rates had stayed frozen at January 2026 levels. Also, make sure the exchange rate lookup will never drop future rows if new transactions arrive before next month's rates are uploaded.
* **How It Was Solved:** Built a side-by-side comparison using actual monthly FX rates versus frozen January rates, and used a `LEFT JOIN` with a `COALESCE` fallback so missing future exchange rates safely default to the most recent known rate instead of deleting transactions.

### 4. Board of Directors — Merchant Retention & Revenue Growth by Cohort
* **What the Board Needed:** Group merchants by the month they processed their very first successful payment (`Month 0`) and track how each group performed over their first 6 months (`Month 0` to `Month 5`).
* **Key Business Rules:**
  * **Active Merchant Retention (%):** What percentage of the original group is still processing successful payments each month.
  * **Capped Dollar Retention (%):** How much of their original `Month 0` revenue we kept, capped at `100%` per merchant so a single big spender growing fast doesn't inflate the score and hide other merchants leaving.
  * **Net Dollar Retention (NDR %):** True revenue retention including expansion from merchants who grew their sales above `Month 0`.
  * Merchants who had a quiet month with `$0` in sales must still appear in the table as `0%` rather than disappearing.
* **How It Was Solved:** Found each merchant's starting cohort month, built a full 6-month calendar grid (`Month 0` to `Month 5`) using `generate_series` so zero-sale months stay visible, and calculated both capped (`LEAST()`) and uncapped retention ratios in `USD`.
