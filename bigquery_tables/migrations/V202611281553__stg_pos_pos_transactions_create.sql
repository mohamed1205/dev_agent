-- stg_pos.pos_transactions: new table, from bigquery_tables/stg_pos/pos_transactions.sql
CREATE TABLE IF NOT EXISTS stg_pos.pos_transactions (
  transaction_id STRING NOT NULL OPTIONS(description = "POS transaction id; unique in this table (a re-sent file never counts twice)"),
  branch_code STRING NOT NULL OPTIONS(description = "Branch: RUH (Riyadh), JED (Jeddah) or DMM (Dammam)"),
  transaction_date DATE NOT NULL OPTIONS(description = "Day of the sale or refund"),
  transaction_time TIME OPTIONS(description = "Time of the sale or refund, branch local time (Asia/Riyadh), not converted"),
  transaction_type STRING NOT NULL OPTIONS(description = "SALE or REFUND"),
  product_sku STRING NOT NULL OPTIONS(description = "Product SKU"),
  quantity INT64 NOT NULL OPTIONS(description = "Units; negative for refunds"),
  unit_price NUMERIC OPTIONS(description = "Unit price in SAR"),
  amount NUMERIC NOT NULL OPTIONS(description = "Line amount in SAR; negative for refunds"),
  currency STRING NOT NULL OPTIONS(description = "Currency code; always SAR"),
  payment_method STRING OPTIONS(description = "Payment method"),
  customer_phone STRING OPTIONS(description = "Customer phone number as received, for customer service look-ups. Personal data: never copied to the sales dataset or the AWS exports"),
  cashier_id STRING OPTIONS(description = "Cashier id"),
  folder_date DATE NOT NULL OPTIONS(description = "Date of the retail/<date>/ folder the row last arrived in"),
  _source_uri STRING OPTIONS(description = "The source folder the row was loaded from"),
  _load_id STRING OPTIONS(description = "The Airflow run that loaded the row"),
  _loaded_at TIMESTAMP OPTIONS(description = "When the row was loaded, UTC")
)
PARTITION BY transaction_date
CLUSTER BY transaction_id
OPTIONS(description = "Clean, typed POS transactions, one row per transaction_id. Merged on transaction_id by pos-branch-margin-daily.");
