-- sales.daily_branch_margin: new table, from bigquery_tables/sales/daily_branch_margin.sql
CREATE TABLE IF NOT EXISTS sales.daily_branch_margin (
  sales_date DATE NOT NULL OPTIONS(description = "Day of the sales"),
  branch_code STRING NOT NULL OPTIONS(description = "Branch: RUH (Riyadh), JED (Jeddah) or DMM (Dammam)"),
  revenue_sar NUMERIC NOT NULL OPTIONS(description = "Sum of amount in SAR, sales and refunds together (refunds negative)"),
  cost_sar NUMERIC NOT NULL OPTIONS(description = "Sum of quantity x unit_cost_sar of the product version valid on the sale's date"),
  gross_margin_sar NUMERIC NOT NULL OPTIONS(description = "revenue_sar - cost_sar"),
  margin_pct NUMERIC OPTIONS(description = "gross_margin_sar / revenue_sar x 100, rounded to 1 decimal; NULL when revenue_sar is 0"),
  promo_revenue_sar NUMERIC NOT NULL OPTIONS(description = "Revenue in SAR from products with a promotion active on the day for the branch or ALL, net of refunds"),
  transaction_count INT64 NOT NULL OPTIONS(description = "sale_count + refund_count"),
  sale_count INT64 NOT NULL OPTIONS(description = "Number of SALE transactions"),
  refund_count INT64 NOT NULL OPTIONS(description = "Number of REFUND transactions"),
  _source_uri STRING OPTIONS(description = "The source folder whose processing last rebuilt the row"),
  _load_id STRING OPTIONS(description = "The Airflow run that last rebuilt the row"),
  _loaded_at TIMESTAMP OPTIONS(description = "When the row was last rebuilt, UTC")
)
PARTITION BY sales_date
CLUSTER BY branch_code
OPTIONS(description = "Revenue, cost and gross margin per day and branch, one row per branch and day for RUH, JED and DMM. Written by pos-branch-margin-daily.");
