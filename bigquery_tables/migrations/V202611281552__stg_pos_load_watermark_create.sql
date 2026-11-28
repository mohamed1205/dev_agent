-- stg_pos.load_watermark: new table, from bigquery_tables/stg_pos/load_watermark.sql
CREATE TABLE IF NOT EXISTS stg_pos.load_watermark (
  pipeline_id STRING NOT NULL OPTIONS(description = "The pipeline the watermark belongs to"),
  last_processed_date DATE NOT NULL OPTIONS(description = "The last retail/<date>/ folder the pipeline fully processed, with every earlier date processed too"),
  _source_uri STRING OPTIONS(description = "The source folder of the last processed date"),
  _load_id STRING OPTIONS(description = "The Airflow run that moved the watermark"),
  _loaded_at TIMESTAMP OPTIONS(description = "When the watermark moved, UTC")
)
OPTIONS(description = "Control table: one row per pipeline with the last date it fully processed. Written by pos-branch-margin-daily.");
