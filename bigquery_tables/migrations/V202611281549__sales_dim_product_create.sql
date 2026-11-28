-- sales.dim_product: new table, from bigquery_tables/sales/dim_product.sql
CREATE TABLE IF NOT EXISTS sales.dim_product (
  sku STRING NOT NULL OPTIONS(description = "Product SKU"),
  name STRING OPTIONS(description = "Product name in this version"),
  category STRING OPTIONS(description = "Product category in this version"),
  unit_cost_sar NUMERIC NOT NULL OPTIONS(description = "Unit cost in SAR in this version"),
  list_price_sar NUMERIC OPTIONS(description = "List price in SAR in this version"),
  valid_from DATE NOT NULL OPTIONS(description = "First day this version is valid"),
  valid_to DATE NOT NULL OPTIONS(description = "Last day this version is valid, inclusive; 9999-12-31 for the current version"),
  is_current BOOL NOT NULL OPTIONS(description = "True for the one current version of the SKU"),
  _source_uri STRING OPTIONS(description = "The product snapshot file the version was first seen in"),
  _load_id STRING OPTIONS(description = "The Airflow run that last wrote the row"),
  _loaded_at TIMESTAMP OPTIONS(description = "When the row was last written, UTC")
)
CLUSTER BY sku
OPTIONS(description = "Product history, SCD type 2: a new version only when cost, price, name or category changes. Written by pos-branch-margin-daily.");
