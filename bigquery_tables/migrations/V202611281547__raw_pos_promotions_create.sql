-- raw_pos.promotions: new table, from bigquery_tables/raw_pos/promotions.sql
CREATE TABLE IF NOT EXISTS raw_pos.promotions (
  promo_id STRING OPTIONS(description = "Promotion id as in the file (promotions_<YYYYMMDD>.csv)"),
  product_sku STRING OPTIONS(description = "Product SKU the promotion applies to, as in the file"),
  branch_code STRING OPTIONS(description = "Branch code the promotion applies to, or ALL, as in the file"),
  start_date STRING OPTIONS(description = "First day of the promotion, YYYY-MM-DD, inclusive, as in the file"),
  end_date STRING OPTIONS(description = "Last day of the promotion, YYYY-MM-DD, inclusive, as in the file"),
  discount_pct STRING OPTIONS(description = "Discount in percent (0-100), as in the file")
)
PARTITION BY _PARTITIONDATE
OPTIONS(description = "Promotions active each day as they arrive, one ingestion-time partition per retail/<date>/ folder (empty when the day has no file). Loaded by pos-branch-margin-daily.");
