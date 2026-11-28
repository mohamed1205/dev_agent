-- sales.stock_cover_alerts: new table, from bigquery_tables/sales/stock_cover_alerts.sql
CREATE TABLE IF NOT EXISTS sales.stock_cover_alerts (
  alert_date DATE NOT NULL OPTIONS(description = "Day of the end-of-day stock snapshot"),
  branch_code STRING NOT NULL OPTIONS(description = "Branch: RUH, JED or DMM"),
  product_sku STRING NOT NULL OPTIONS(description = "Product SKU"),
  on_hand_qty INT64 NOT NULL OPTIONS(description = "Units on hand at the end of the day"),
  avg_daily_units NUMERIC NOT NULL OPTIONS(description = "Net units sold (sales minus refunds) at the branch over the 7 days ending on alert_date, divided by 7, rounded to 2 decimals"),
  days_cover NUMERIC OPTIONS(description = "on_hand_qty / avg_daily_units, rounded to 1 decimal; NULL when avg_daily_units is 0 or less"),
  reason STRING NOT NULL OPTIONS(description = "out_of_stock (on_hand_qty <= 0) or low_cover (days_cover < 3)"),
  _source_uri STRING OPTIONS(description = "The source folder of the stock snapshot"),
  _load_id STRING OPTIONS(description = "The Airflow run that wrote the row"),
  _loaded_at TIMESTAMP OPTIONS(description = "When the row was written, UTC")
)
PARTITION BY alert_date
CLUSTER BY branch_code, product_sku
OPTIONS(description = "Products out of stock or running out within 3 days, per day and branch. A branch without a stock file that day has no rows. Written by pos-branch-margin-daily.");
