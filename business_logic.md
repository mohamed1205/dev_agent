<!--
Business rules and quality standards your pipelines must meet.

The governance agent checks every pipeline against these rules, from the data lake to the gold layer,
by reading the pipeline's code and the tables' schemas (never the data). It proposes a fix for any
pipeline that doesn't meet one. The pipeline builder also builds new pipelines to meet them.

Write each rule as a bullet, in plain words, below this comment. Name the tables or columns it covers
when you can. While this file holds only comments, the check is skipped.

Changes to this file go through a normal PR, and its code owners review them.
-->


## Retail margin and stock (Finance and Operations)

Layers: raw (raw_pos), staging (stg_pos), gold (sales), plus the exports to AWS. Raw keeps the files as they arrive.

- transaction_id is unique in stg_pos.pos_transactions: a re-sent file never counts twice. Applies to: staging, gold
  - Example: RUH-20261102-0001 in pos_ruh_20261102.csv and pos_ruh_20261102_resend.csv is one sale
- A sale's cost uses the product version valid on its transaction_date. Applies to: gold
  - Example: 2 units of a product whose cost was 60.00 on 1 Nov and 62.50 from 2 Nov, sold on 1 Nov, cost 120.00
- Sales that arrive late (up to 3 days) are added to their own day, and that day's margin is rebuilt. Applies to: gold
  - Example: a 1 Nov sale found in the 2 Nov files changes the 1 Nov margin, not the 2 Nov margin
- Refunds reduce revenue and cost: gross_margin_sar = revenue_sar - cost_sar. Applies to: gold
- sales.dim_product has exactly one current version per sku, and a new version only when a value changes. Applies to: gold
- sales.daily_branch_margin has one row per branch and day for RUH, JED and DMM. Applies to: gold, export
- A missing inventory file is never treated as zero stock. Applies to: gold, export
- Customer phone numbers never reach the gold tables or the AWS exports. Applies to: gold, export
- Customer phone numbers never reach the staging layer: stg_pos keeps only a SHA-256 customer_key, never the phone itself. Applies to: staging
  - Example: the fictional phone +12025550123 (US 555-01xx fiction range) in raw_pos becomes customer_key d5ab8b77e69a81dfc634c3556c620d5d6753df6fc28c73c88c79a9332b705382 in stg_pos.pos_transactions
