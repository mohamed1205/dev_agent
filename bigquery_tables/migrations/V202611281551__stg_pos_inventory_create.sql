-- stg_pos.inventory: new table, from bigquery_tables/stg_pos/inventory.sql
CREATE TABLE IF NOT EXISTS stg_pos.inventory (
  snapshot_date DATE NOT NULL OPTIONS(description = "End-of-day snapshot date"),
  branch_code STRING NOT NULL OPTIONS(description = "Branch: RUH, JED or DMM"),
  product_sku STRING NOT NULL OPTIONS(description = "Product SKU"),
  on_hand_qty INT64 NOT NULL OPTIONS(description = "Units on hand at the end of the day"),
  folder_date DATE NOT NULL OPTIONS(description = "Date of the retail/<date>/ folder the row arrived in"),
  _source_uri STRING OPTIONS(description = "The source folder the row was loaded from"),
  _load_id STRING OPTIONS(description = "The Airflow run that loaded the row"),
  _loaded_at TIMESTAMP OPTIONS(description = "When the row was loaded, UTC")
)
PARTITION BY snapshot_date
CLUSTER BY branch_code, product_sku
OPTIONS(description = "Typed end-of-day stock per branch and product. A branch whose file is missing has no rows that day (never zero stock). Written by pos-branch-margin-daily.");
