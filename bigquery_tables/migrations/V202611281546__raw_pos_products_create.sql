-- raw_pos.products: new table, from bigquery_tables/raw_pos/products.sql
CREATE TABLE IF NOT EXISTS raw_pos.products (
  sku STRING OPTIONS(description = "Product SKU as in the file (products_<YYYYMMDD>.jsonl)"),
  name STRING OPTIONS(description = "Product name as in the file"),
  category STRING OPTIONS(description = "Product category as in the file"),
  unit_cost_sar NUMERIC OPTIONS(description = "Unit cost in SAR on the snapshot day, as in the file"),
  list_price_sar NUMERIC OPTIONS(description = "List price in SAR on the snapshot day, as in the file")
)
PARTITION BY _PARTITIONDATE
OPTIONS(description = "Daily full product snapshots as they arrive, one ingestion-time partition per retail/<date>/ folder. Loaded by pos-branch-margin-daily.");
