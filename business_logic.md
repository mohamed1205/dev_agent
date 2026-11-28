<!--
Business rules and quality standards your pipelines must meet.

The governance agent checks every pipeline against these rules, from the data lake to the gold layer,
by reading the pipeline's code and the tables' schemas (never the data). It proposes a fix for any
pipeline that doesn't meet one. The pipeline builder also builds new pipelines to meet them.

Write each rule as a bullet, in plain words, below this comment. Name the tables or columns it covers
when you can. While this file holds only comments, the check is skipped.

Changes to this file go through a normal PR, and its code owners review them.
-->

## Branch sales (Finance)

Layers are the ones in .platform-agents/conventions.yaml: raw (raw_pos), gold (sales), plus the export to AWS.
The raw layer keeps the files as they arrive, re-sent files and phone numbers included, so no rule below
applies to raw_pos unless it says so.

- transaction_id is unique in sales.pos_transactions: a file the POS vendor sends twice must not count twice. Applies to: gold
  - Example: the same transaction_id RUH-20261102-0001 in two files of the same day is counted once
- Refunds count as negative sales: daily revenue includes REFUND rows with their negative amount. Applies to: gold
  - Example: a sale of 100.00 SAR and a refund of -30.00 SAR on the same day give revenue 70.00 SAR
- amount is never null in sales.pos_transactions, and is stored as an exact decimal (NUMERIC) in SAR. Applies to: gold
- branch_code is one of RUH, JED, DMM in sales.pos_transactions. Applies to: gold
- transaction_date is never null in sales.pos_transactions, whatever date format the branch's POS sends. Applies to: gold
- Customer phone numbers never reach sales.pos_transactions or sales.daily_branch_sales. Applies to: gold (raw_pos keeps them, restricted)
- Customer phone numbers never reach the AWS export for Finance HQ. Applies to: export
- sales.daily_branch_sales has one row per branch and day, and is refreshed every day by 04:00 UTC. Applies to: gold
- In Finance HQ's AWS copy (finance_hq.daily_branch_sales), branch_code is one of RUH, JED, DMM, revenue_sar is never null, and there is one row per branch and day. Applies to: export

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
- Customer phone numbers never reach staging, gold or AWS; staging holds only a SHA-256 customer_key. Applies to: staging, gold, export
