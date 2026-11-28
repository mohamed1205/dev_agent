-- raw_pos.inventory: new table, from bigquery_tables/raw_pos/inventory.sql
CREATE TABLE IF NOT EXISTS raw_pos.inventory (
  branch_code STRING OPTIONS(description = "Branch code as in the file (inventory_<branch>_<YYYYMMDD>.csv)"),
  snapshot_date STRING OPTIONS(description = "End-of-day snapshot date, YYYY-MM-DD, as in the file"),
  product_sku STRING OPTIONS(description = "Product SKU as in the file"),
  on_hand_qty STRING OPTIONS(description = "Units on hand at the end of the day, as in the file")
)
PARTITION BY _PARTITIONDATE
OPTIONS(description = "End-of-day stock files as they arrive, one ingestion-time partition per retail/<date>/ folder. A branch whose file is missing has no rows that day. Loaded by pos-branch-margin-daily.");
