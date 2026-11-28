-- raw_pos.pos_transactions: new table, from bigquery_tables/raw_pos/pos_transactions.sql
CREATE TABLE IF NOT EXISTS raw_pos.pos_transactions (
  transaction_id STRING OPTIONS(description = "Transaction id as in the file (pos_<branch>_<YYYYMMDD>*.csv)"),
  branch_code STRING OPTIONS(description = "Branch code as in the file"),
  transaction_date STRING OPTIONS(description = "Transaction date as in the file: YYYY-MM-DD, or DD/MM/YYYY for JED from 2026-11-02"),
  transaction_time STRING OPTIONS(description = "Transaction time as in the file, HH:MM:SS, branch local time (Asia/Riyadh)"),
  transaction_type STRING OPTIONS(description = "SALE or REFUND, as in the file"),
  product_sku STRING OPTIONS(description = "Product SKU as in the file"),
  quantity STRING OPTIONS(description = "Units as in the file; negative for refunds"),
  unit_price STRING OPTIONS(description = "Unit price in SAR as in the file"),
  amount STRING OPTIONS(description = "Line amount in SAR as in the file; negative for refunds"),
  currency STRING OPTIONS(description = "Currency code as in the file; always SAR"),
  payment_method STRING OPTIONS(description = "Payment method as in the file"),
  customer_phone STRING OPTIONS(description = "Customer phone number as in the file. Personal data: never copied to the sales dataset or the AWS exports"),
  cashier_id STRING OPTIONS(description = "Cashier id as in the file")
)
PARTITION BY _PARTITIONDATE
OPTIONS(description = "POS sales files as they arrive, one ingestion-time partition per retail/<date>/ folder. Loaded by pos-branch-margin-daily.");
