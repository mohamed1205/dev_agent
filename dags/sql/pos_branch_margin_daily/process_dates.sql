-- pos-branch-margin-daily: one BigQuery script per run. Spec: pipelines/pos-branch-margin-daily/pipeline.yaml
--
-- Processes each folder gs://atlantean-land-415108-dev-data/retail/<date>/ after the watermark, oldest
-- first, one date at a time. The watermark moves only after a date has fully succeeded; a failure stops
-- the run at that date, so the next run retries it. Every write replaces or merges, so a retry is safe.
-- Error messages carry dates and counts only, never values from the files.

DECLARE first_date DATE DEFAULT DATE '2026-11-01';
DECLARE run_last_date DATE DEFAULT DATE '{{ ds }}';
DECLARE from_text STRING DEFAULT '{{ params.from_date or "" }}';
DECLARE to_text STRING DEFAULT '{{ params.to_date or "" }}';
DECLARE load_id STRING DEFAULT '{{ run_id }}';
DECLARE watermark DATE;
DECLARE d DATE;
DECLARE last_date DATE;
DECLARE folder STRING;
DECLARE day_nodash STRING;
DECLARE folder_uri STRING;
DECLARE affected ARRAY<DATE>;
DECLARE i INT64;
DECLARE n_untyped INT64;
DECLARE n_not_sar INT64;
DECLARE n_too_late INT64;
DECLARE n_no_cost INT64;

SET watermark = (
  SELECT MAX(last_processed_date)
  FROM `atlantean-land-415108.stg_pos.load_watermark`
  WHERE pipeline_id = 'pos-branch-margin-daily'
);

IF from_text != '' OR to_text != '' THEN
  -- A manual backfill: reprocess from_date..to_date; the watermark never moves backwards.
  SET d = SAFE.PARSE_DATE('%Y-%m-%d', from_text);
  SET last_date = SAFE.PARSE_DATE('%Y-%m-%d', to_text);
  IF d IS NULL OR last_date IS NULL OR d > last_date THEN
    RAISE USING MESSAGE = 'A backfill needs both from_date and to_date as YYYY-MM-DD, with from_date <= to_date.';
  END IF;
ELSE
  -- A scheduled run: every folder after the watermark, up to the run's date (the day before the run).
  SET d = IFNULL(DATE_ADD(watermark, INTERVAL 1 DAY), first_date);
  SET last_date = run_last_date;
END IF;

WHILE d <= last_date DO
  SET folder = FORMAT_DATE('%Y-%m-%d', d);
  SET day_nodash = FORMAT_DATE('%Y%m%d', d);
  SET folder_uri = CONCAT('gs://atlantean-land-415108-dev-data/retail/', folder, '/');

  -- 1. Raw layer: replace the date's partition with the folder's files, as they arrive. Each load names
  -- the table's columns, so BigQuery never infers a type (a date-looking text column stays STRING).
  -- POS files of all three branches are required (a _resend file is picked up too); a missing one fails the date.
  EXECUTE IMMEDIATE FORMAT("""
    LOAD DATA INTO `atlantean-land-415108.raw_pos.pos_transactions`
    OVERWRITE PARTITIONS (_PARTITIONTIME = TIMESTAMP '%s')
      (transaction_id STRING, branch_code STRING, transaction_date STRING, transaction_time STRING,
       transaction_type STRING, product_sku STRING, quantity STRING, unit_price STRING, amount STRING,
       currency STRING, payment_method STRING, customer_phone STRING, cashier_id STRING)
    FROM FILES (
      format = 'CSV',
      skip_leading_rows = 1,
      uris = ['gs://atlantean-land-415108-dev-data/retail/%s/pos_ruh_%s*.csv',
              'gs://atlantean-land-415108-dev-data/retail/%s/pos_jed_%s*.csv',
              'gs://atlantean-land-415108-dev-data/retail/%s/pos_dmm_%s*.csv']
    )""", folder, folder, day_nodash, folder, day_nodash, folder, day_nodash);

  -- The product snapshot is required.
  EXECUTE IMMEDIATE FORMAT("""
    LOAD DATA INTO `atlantean-land-415108.raw_pos.products`
    OVERWRITE PARTITIONS (_PARTITIONTIME = TIMESTAMP '%s')
      (sku STRING, name STRING, category STRING, unit_cost_sar NUMERIC, list_price_sar NUMERIC)
    FROM FILES (
      format = 'JSON',
      uris = ['gs://atlantean-land-415108-dev-data/retail/%s/products_%s.jsonl']
    )""", folder, folder, day_nodash);

  -- Promotions are optional: no file leaves the date's partition empty.
  BEGIN
    EXECUTE IMMEDIATE FORMAT("""
      LOAD DATA INTO `atlantean-land-415108.raw_pos.promotions`
      OVERWRITE PARTITIONS (_PARTITIONTIME = TIMESTAMP '%s')
          (promo_id STRING, product_sku STRING, branch_code STRING, start_date STRING, end_date STRING,
           discount_pct STRING)
      FROM FILES (
        format = 'CSV',
        skip_leading_rows = 1,
        uris = ['gs://atlantean-land-415108-dev-data/retail/%s/promotions_%s.csv']
      )""", folder, folder, day_nodash);
  EXCEPTION WHEN ERROR THEN
    IF NOT REGEXP_CONTAINS(@@error.message, r'(?i)not found') THEN
      RAISE;
    END IF;
    DELETE FROM `atlantean-land-415108.raw_pos.promotions` WHERE _PARTITIONDATE = d;
  END;

  -- Inventory is optional per branch: the branches whose file is there are loaded; none leaves the partition empty.
  BEGIN
    EXECUTE IMMEDIATE FORMAT("""
      LOAD DATA INTO `atlantean-land-415108.raw_pos.inventory`
      OVERWRITE PARTITIONS (_PARTITIONTIME = TIMESTAMP '%s')
          (branch_code STRING, snapshot_date STRING, product_sku STRING, on_hand_qty STRING)
      FROM FILES (
        format = 'CSV',
        skip_leading_rows = 1,
        uris = ['gs://atlantean-land-415108-dev-data/retail/%s/inventory_*_%s.csv']
      )""", folder, folder, day_nodash);
  EXCEPTION WHEN ERROR THEN
    IF NOT REGEXP_CONTAINS(@@error.message, r'(?i)not found') THEN
      RAISE;
    END IF;
    DELETE FROM `atlantean-land-415108.raw_pos.inventory` WHERE _PARTITIONDATE = d;
  END;

  -- 2. Type the date's POS rows. JED sends DD/MM/YYYY from 2026-11-02 on; the others YYYY-MM-DD.
  CREATE OR REPLACE TEMP TABLE pos_typed AS
  SELECT
    NULLIF(TRIM(transaction_id), '') AS transaction_id,
    IF(UPPER(TRIM(branch_code)) IN ('RUH', 'JED', 'DMM'), UPPER(TRIM(branch_code)), NULL) AS branch_code,
    COALESCE(SAFE.PARSE_DATE('%Y-%m-%d', TRIM(transaction_date)),
             SAFE.PARSE_DATE('%d/%m/%Y', TRIM(transaction_date))) AS transaction_date,
    NULLIF(TRIM(transaction_time), '') AS raw_time,
    SAFE.PARSE_TIME('%H:%M:%S', TRIM(transaction_time)) AS transaction_time,
    IF(UPPER(TRIM(transaction_type)) IN ('SALE', 'REFUND'), UPPER(TRIM(transaction_type)), NULL) AS transaction_type,
    NULLIF(TRIM(product_sku), '') AS product_sku,
    SAFE_CAST(TRIM(quantity) AS INT64) AS quantity,
    NULLIF(TRIM(unit_price), '') AS raw_unit_price,
    SAFE_CAST(TRIM(unit_price) AS NUMERIC) AS unit_price,
    SAFE_CAST(TRIM(amount) AS NUMERIC) AS amount,
    UPPER(TRIM(currency)) AS currency,
    payment_method,
    customer_phone,
    cashier_id
  FROM `atlantean-land-415108.raw_pos.pos_transactions`
  WHERE _PARTITIONDATE = d;

  SET (n_untyped, n_not_sar, n_too_late) = (
    SELECT AS STRUCT
      COUNTIF(transaction_id IS NULL OR branch_code IS NULL OR transaction_date IS NULL
              OR transaction_type IS NULL OR product_sku IS NULL OR quantity IS NULL OR amount IS NULL
              OR (raw_time IS NOT NULL AND transaction_time IS NULL)
              OR (raw_unit_price IS NOT NULL AND unit_price IS NULL)),
      COUNTIF(IFNULL(currency, '') != 'SAR'),
      COUNTIF(transaction_date < DATE_SUB(d, INTERVAL 3 DAY))
    FROM pos_typed
  );
  IF n_untyped > 0 THEN
    RAISE USING MESSAGE = FORMAT('Folder %s: %d POS rows have a missing or unreadable id, branch, date, time, type, product, quantity, price or amount. The date was not processed.', folder, n_untyped);
  END IF;
  IF n_not_sar > 0 THEN
    RAISE USING MESSAGE = FORMAT('Folder %s: %d POS rows have a currency other than SAR. The date was not processed.', folder, n_not_sar);
  END IF;
  IF n_too_late > 0 THEN
    RAISE USING MESSAGE = FORMAT('Folder %s: %d POS rows are dated more than 3 days before the folder date. The date was not processed.', folder, n_too_late);
  END IF;

  -- Type the date's product snapshot, promotions and inventory; anything unreadable fails the date.
  SET n_untyped = (
    SELECT COUNTIF(NULLIF(TRIM(sku), '') IS NULL OR unit_cost_sar IS NULL)
      + (COUNT(*) - COUNT(DISTINCT TRIM(sku)))
    FROM `atlantean-land-415108.raw_pos.products`
    WHERE _PARTITIONDATE = d
  );
  IF n_untyped > 0 THEN
    RAISE USING MESSAGE = FORMAT('Folder %s: %d product snapshot rows have no SKU, no unit cost, or a repeated SKU. The date was not processed.', folder, n_untyped);
  END IF;

  SET n_untyped = (
    SELECT COUNTIF(NULLIF(TRIM(product_sku), '') IS NULL
                   OR UPPER(TRIM(branch_code)) NOT IN ('RUH', 'JED', 'DMM', 'ALL') OR branch_code IS NULL
                   OR SAFE.PARSE_DATE('%Y-%m-%d', TRIM(start_date)) IS NULL
                   OR SAFE.PARSE_DATE('%Y-%m-%d', TRIM(end_date)) IS NULL)
    FROM `atlantean-land-415108.raw_pos.promotions`
    WHERE _PARTITIONDATE = d
  );
  IF n_untyped > 0 THEN
    RAISE USING MESSAGE = FORMAT('Folder %s: %d promotion rows have a missing or unreadable product, branch, start or end date. The date was not processed.', folder, n_untyped);
  END IF;

  CREATE OR REPLACE TEMP TABLE inventory_typed AS
  SELECT
    SAFE.PARSE_DATE('%Y-%m-%d', TRIM(snapshot_date)) AS snapshot_date,
    IF(UPPER(TRIM(branch_code)) IN ('RUH', 'JED', 'DMM'), UPPER(TRIM(branch_code)), NULL) AS branch_code,
    NULLIF(TRIM(product_sku), '') AS product_sku,
    SAFE_CAST(TRIM(on_hand_qty) AS INT64) AS on_hand_qty
  FROM `atlantean-land-415108.raw_pos.inventory`
  WHERE _PARTITIONDATE = d;

  SET n_untyped = (
    SELECT COUNTIF(snapshot_date IS NULL OR branch_code IS NULL OR product_sku IS NULL OR on_hand_qty IS NULL)
    FROM inventory_typed
  );
  IF n_untyped > 0 THEN
    RAISE USING MESSAGE = FORMAT('Folder %s: %d inventory rows have a missing or unreadable branch, date, product or quantity. The date was not processed.', folder, n_untyped);
  END IF;

  -- The days whose margin this folder changes: the folder's own day, its sales' days (late sales, up to
  -- 3 days back), and the earlier day of any transaction that was already in staging under another date.
  SET affected = (
    SELECT ARRAY_AGG(DISTINCT x ORDER BY x)
    FROM (
      SELECT d AS x
      UNION ALL
      SELECT transaction_date FROM pos_typed
      UNION ALL
      SELECT t.transaction_date
      FROM `atlantean-land-415108.stg_pos.pos_transactions` AS t
      JOIN pos_typed AS p ON t.transaction_id = p.transaction_id
    )
  );

  -- 3. Staging: one row per transaction_id. A re-sent file merges onto the rows it repeats.
  MERGE `atlantean-land-415108.stg_pos.pos_transactions` AS t
  USING (
    SELECT transaction_id, branch_code, transaction_date, transaction_time, transaction_type, product_sku,
      quantity, unit_price, amount, currency, payment_method, customer_phone, cashier_id
    FROM pos_typed
    QUALIFY ROW_NUMBER() OVER (
      PARTITION BY transaction_id
      ORDER BY transaction_date, transaction_time, branch_code, product_sku, quantity, amount) = 1
  ) AS s
  ON t.transaction_id = s.transaction_id
  WHEN MATCHED THEN UPDATE SET
    branch_code = s.branch_code, transaction_date = s.transaction_date, transaction_time = s.transaction_time,
    transaction_type = s.transaction_type, product_sku = s.product_sku, quantity = s.quantity,
    unit_price = s.unit_price, amount = s.amount, currency = s.currency, payment_method = s.payment_method,
    customer_phone = s.customer_phone, cashier_id = s.cashier_id, folder_date = d,
    _source_uri = folder_uri, _load_id = load_id, _loaded_at = CURRENT_TIMESTAMP()
  WHEN NOT MATCHED THEN INSERT (
    transaction_id, branch_code, transaction_date, transaction_time, transaction_type, product_sku, quantity,
    unit_price, amount, currency, payment_method, customer_phone, cashier_id, folder_date,
    _source_uri, _load_id, _loaded_at)
  VALUES (
    s.transaction_id, s.branch_code, s.transaction_date, s.transaction_time, s.transaction_type, s.product_sku,
    s.quantity, s.unit_price, s.amount, s.currency, s.payment_method, s.customer_phone, s.cashier_id, d,
    folder_uri, load_id, CURRENT_TIMESTAMP());

  MERGE `atlantean-land-415108.stg_pos.inventory` AS t
  USING (
    SELECT snapshot_date, branch_code, product_sku, on_hand_qty
    FROM inventory_typed
    QUALIFY ROW_NUMBER() OVER (PARTITION BY snapshot_date, branch_code, product_sku ORDER BY on_hand_qty) = 1
  ) AS s
  ON t.snapshot_date = s.snapshot_date AND t.branch_code = s.branch_code AND t.product_sku = s.product_sku
  WHEN MATCHED THEN UPDATE SET
    on_hand_qty = s.on_hand_qty, folder_date = d,
    _source_uri = folder_uri, _load_id = load_id, _loaded_at = CURRENT_TIMESTAMP()
  WHEN NOT MATCHED THEN INSERT (
    snapshot_date, branch_code, product_sku, on_hand_qty, folder_date, _source_uri, _load_id, _loaded_at)
  VALUES (s.snapshot_date, s.branch_code, s.product_sku, s.on_hand_qty, d, folder_uri, load_id, CURRENT_TIMESTAMP())
  WHEN NOT MATCHED BY SOURCE AND t.folder_date = d THEN DELETE;

  -- 4. Gold: sales.dim_product, SCD type 2, rebuilt from every snapshot loaded so far, so a backfill
  -- of an older date keeps the history in order. A new version starts only when a value changes;
  -- the last version of each SKU is the one current version.
  MERGE `atlantean-land-415108.sales.dim_product` AS t
  USING (
    WITH snapshots AS (
      SELECT
        _PARTITIONDATE AS snapshot_date,
        TRIM(sku) AS sku,
        name,
        category,
        unit_cost_sar,
        list_price_sar,
        TO_JSON_STRING(STRUCT(name, category, unit_cost_sar, list_price_sar)) AS attributes
      FROM `atlantean-land-415108.raw_pos.products`
      WHERE _PARTITIONDATE IS NOT NULL
    ),
    marked AS (
      SELECT snapshot_date, sku, name, category, unit_cost_sar, list_price_sar,
        IF(LAG(attributes) OVER (PARTITION BY sku ORDER BY snapshot_date) = attributes, 0, 1) AS is_new_version
      FROM snapshots
    ),
    numbered AS (
      SELECT snapshot_date, sku, name, category, unit_cost_sar, list_price_sar,
        SUM(is_new_version) OVER (PARTITION BY sku ORDER BY snapshot_date) AS version_no
      FROM marked
    ),
    versions AS (
      SELECT
        sku,
        version_no,
        MIN(snapshot_date) AS valid_from,
        ANY_VALUE(name) AS name,
        ANY_VALUE(category) AS category,
        ANY_VALUE(unit_cost_sar) AS unit_cost_sar,
        ANY_VALUE(list_price_sar) AS list_price_sar
      FROM numbered
      GROUP BY sku, version_no
    )
    SELECT
      sku,
      name,
      category,
      unit_cost_sar,
      list_price_sar,
      valid_from,
      IFNULL(DATE_SUB(LEAD(valid_from) OVER (PARTITION BY sku ORDER BY valid_from), INTERVAL 1 DAY),
             DATE '9999-12-31') AS valid_to,
      LEAD(valid_from) OVER (PARTITION BY sku ORDER BY valid_from) IS NULL AS is_current,
      CONCAT('gs://atlantean-land-415108-dev-data/retail/', FORMAT_DATE('%Y-%m-%d', valid_from),
             '/products_', FORMAT_DATE('%Y%m%d', valid_from), '.jsonl') AS source_uri
    FROM versions
  ) AS s
  ON t.sku = s.sku AND t.valid_from = s.valid_from
  WHEN MATCHED AND TO_JSON_STRING(STRUCT(t.name, t.category, t.unit_cost_sar, t.list_price_sar, t.valid_to, t.is_current))
                != TO_JSON_STRING(STRUCT(s.name, s.category, s.unit_cost_sar, s.list_price_sar, s.valid_to, s.is_current)) THEN
    UPDATE SET
      name = s.name, category = s.category, unit_cost_sar = s.unit_cost_sar, list_price_sar = s.list_price_sar,
      valid_to = s.valid_to, is_current = s.is_current,
      _source_uri = s.source_uri, _load_id = load_id, _loaded_at = CURRENT_TIMESTAMP()
  WHEN NOT MATCHED THEN INSERT (
    sku, name, category, unit_cost_sar, list_price_sar, valid_from, valid_to, is_current,
    _source_uri, _load_id, _loaded_at)
  VALUES (
    s.sku, s.name, s.category, s.unit_cost_sar, s.list_price_sar, s.valid_from, s.valid_to, s.is_current,
    s.source_uri, load_id, CURRENT_TIMESTAMP())
  WHEN NOT MATCHED BY SOURCE THEN DELETE;

  -- Every sale of the affected days needs the product version valid on its date. Never guess a cost.
  SET n_no_cost = (
    SELECT COUNT(*)
    FROM `atlantean-land-415108.stg_pos.pos_transactions` AS s
    LEFT JOIN `atlantean-land-415108.sales.dim_product` AS p
      ON p.sku = s.product_sku AND s.transaction_date BETWEEN p.valid_from AND p.valid_to
    WHERE s.transaction_date IN UNNEST(affected) AND p.sku IS NULL
  );
  IF n_no_cost > 0 THEN
    RAISE USING MESSAGE = FORMAT('Folder %s: %d sales have no product version valid on their date, so their cost is unknown. The date was not processed.', folder, n_no_cost);
  END IF;

  -- 5. Gold: sales.daily_branch_margin. Rebuilds every affected day: one row per branch and day for
  -- RUH, JED and DMM, zeros when a branch had no sales. customer_phone is never selected.
  MERGE `atlantean-land-415108.sales.daily_branch_margin` AS t
  USING (
    WITH promotions AS (
      SELECT
        TRIM(product_sku) AS product_sku,
        UPPER(TRIM(branch_code)) AS branch_code,
        SAFE.PARSE_DATE('%Y-%m-%d', TRIM(start_date)) AS start_date,
        SAFE.PARSE_DATE('%Y-%m-%d', TRIM(end_date)) AS end_date
      FROM `atlantean-land-415108.raw_pos.promotions`
      WHERE _PARTITIONDATE IS NOT NULL
    ),
    day_sales AS (
      SELECT transaction_id, transaction_date, branch_code, transaction_type, product_sku, quantity, amount
      FROM `atlantean-land-415108.stg_pos.pos_transactions`
      WHERE transaction_date IN UNNEST(affected)
    ),
    promo_sales AS (
      SELECT DISTINCT s.transaction_id
      FROM day_sales AS s
      JOIN promotions AS pr
        ON pr.product_sku = s.product_sku
        AND pr.branch_code IN (s.branch_code, 'ALL')
        AND s.transaction_date BETWEEN pr.start_date AND pr.end_date
    ),
    priced AS (
      SELECT
        s.transaction_date,
        s.branch_code,
        s.transaction_type,
        s.amount,
        s.quantity * p.unit_cost_sar AS cost,
        ps.transaction_id IS NOT NULL AS is_promo
      FROM day_sales AS s
      JOIN `atlantean-land-415108.sales.dim_product` AS p
        ON p.sku = s.product_sku AND s.transaction_date BETWEEN p.valid_from AND p.valid_to
      LEFT JOIN promo_sales AS ps ON ps.transaction_id = s.transaction_id
    ),
    branch_days AS (
      SELECT affected_day, branch
      FROM UNNEST(affected) AS affected_day
      CROSS JOIN UNNEST(['RUH', 'JED', 'DMM']) AS branch
    ),
    totals AS (
      SELECT
        g.affected_day AS sales_date,
        g.branch AS branch_code,
        IFNULL(SUM(x.amount), 0) AS revenue_sar,
        IFNULL(SUM(x.cost), 0) AS cost_sar,
        IFNULL(SUM(IF(x.is_promo, x.amount, 0)), 0) AS promo_revenue_sar,
        COUNTIF(x.transaction_type = 'SALE') AS sale_count,
        COUNTIF(x.transaction_type = 'REFUND') AS refund_count
      FROM branch_days AS g
      LEFT JOIN priced AS x ON x.transaction_date = g.affected_day AND x.branch_code = g.branch
      GROUP BY g.affected_day, g.branch
    )
    SELECT
      sales_date,
      branch_code,
      revenue_sar,
      cost_sar,
      revenue_sar - cost_sar AS gross_margin_sar,
      ROUND(SAFE_DIVIDE(revenue_sar - cost_sar, revenue_sar) * 100, 1) AS margin_pct,
      promo_revenue_sar,
      sale_count + refund_count AS transaction_count,
      sale_count,
      refund_count
    FROM totals
  ) AS s
  ON t.sales_date = s.sales_date AND t.branch_code = s.branch_code
  WHEN MATCHED THEN UPDATE SET
    revenue_sar = s.revenue_sar, cost_sar = s.cost_sar, gross_margin_sar = s.gross_margin_sar,
    margin_pct = s.margin_pct, promo_revenue_sar = s.promo_revenue_sar,
    transaction_count = s.transaction_count, sale_count = s.sale_count, refund_count = s.refund_count,
    _source_uri = folder_uri, _load_id = load_id, _loaded_at = CURRENT_TIMESTAMP()
  WHEN NOT MATCHED THEN INSERT (
    sales_date, branch_code, revenue_sar, cost_sar, gross_margin_sar, margin_pct, promo_revenue_sar,
    transaction_count, sale_count, refund_count, _source_uri, _load_id, _loaded_at)
  VALUES (
    s.sales_date, s.branch_code, s.revenue_sar, s.cost_sar, s.gross_margin_sar, s.margin_pct, s.promo_revenue_sar,
    s.transaction_count, s.sale_count, s.refund_count, folder_uri, load_id, CURRENT_TIMESTAMP())
  WHEN NOT MATCHED BY SOURCE AND t.sales_date IN UNNEST(affected) THEN DELETE;

  -- 6. Gold: sales.stock_cover_alerts for the folder's day. Only stock rows that arrived count: a branch
  -- without an inventory file has no alerts that day, never zero stock.
  MERGE `atlantean-land-415108.sales.stock_cover_alerts` AS t
  USING (
    WITH units AS (
      SELECT branch_code, product_sku, CAST(SUM(quantity) AS NUMERIC) / 7 AS avg_daily_units
      FROM `atlantean-land-415108.stg_pos.pos_transactions`
      WHERE transaction_date BETWEEN DATE_SUB(d, INTERVAL 6 DAY) AND d
      GROUP BY branch_code, product_sku
    ),
    cover AS (
      SELECT
        i.snapshot_date AS alert_date,
        i.branch_code,
        i.product_sku,
        i.on_hand_qty,
        IFNULL(u.avg_daily_units, 0) AS avg_daily_units,
        IF(u.avg_daily_units > 0, ROUND(i.on_hand_qty / u.avg_daily_units, 1), NULL) AS days_cover
      FROM `atlantean-land-415108.stg_pos.inventory` AS i
      LEFT JOIN units AS u ON u.branch_code = i.branch_code AND u.product_sku = i.product_sku
      WHERE i.snapshot_date = d
    )
    SELECT
      alert_date,
      branch_code,
      product_sku,
      on_hand_qty,
      ROUND(avg_daily_units, 2) AS avg_daily_units,
      days_cover,
      IF(on_hand_qty <= 0, 'out_of_stock', 'low_cover') AS reason
    FROM cover
    WHERE on_hand_qty <= 0 OR days_cover < 3
  ) AS s
  ON t.alert_date = s.alert_date AND t.branch_code = s.branch_code AND t.product_sku = s.product_sku
  WHEN MATCHED THEN UPDATE SET
    on_hand_qty = s.on_hand_qty, avg_daily_units = s.avg_daily_units, days_cover = s.days_cover, reason = s.reason,
    _source_uri = folder_uri, _load_id = load_id, _loaded_at = CURRENT_TIMESTAMP()
  WHEN NOT MATCHED THEN INSERT (
    alert_date, branch_code, product_sku, on_hand_qty, avg_daily_units, days_cover, reason,
    _source_uri, _load_id, _loaded_at)
  VALUES (
    s.alert_date, s.branch_code, s.product_sku, s.on_hand_qty, s.avg_daily_units, s.days_cover, s.reason,
    folder_uri, load_id, CURRENT_TIMESTAMP())
  WHEN NOT MATCHED BY SOURCE AND t.alert_date = d THEN DELETE;

  -- 7. Exports, one Parquet file per day at a fixed name, overwritten on a rerun. They are written to the
  -- same keys in Cloud Storage that they get in S3; the DAG's export_*_to_s3 tasks copy them.
  -- Business columns only: no customer_phone, no provenance.
  SET i = 0;
  WHILE i < ARRAY_LENGTH(affected) DO
    EXECUTE IMMEDIATE FORMAT("""
      EXPORT DATA OPTIONS (
        uri = 'gs://atlantean-land-415108-dev-data/finance/daily_branch_margin/%s/daily_branch_margin_*.parquet',
        format = 'PARQUET',
        overwrite = true
      ) AS
      SELECT sales_date, branch_code, revenue_sar, cost_sar, gross_margin_sar, margin_pct, promo_revenue_sar,
        transaction_count, sale_count, refund_count
      FROM `atlantean-land-415108.sales.daily_branch_margin`
      WHERE sales_date = DATE '%s'
      ORDER BY branch_code""",
      FORMAT_DATE('%Y-%m-%d', affected[OFFSET(i)]), FORMAT_DATE('%Y-%m-%d', affected[OFFSET(i)]));
    SET i = i + 1;
  END WHILE;

  EXECUTE IMMEDIATE FORMAT("""
    EXPORT DATA OPTIONS (
      uri = 'gs://atlantean-land-415108-dev-data/exports/stock_alerts/%s/stock_alerts_*.parquet',
      format = 'PARQUET',
      overwrite = true
    ) AS
    SELECT alert_date, branch_code, product_sku, on_hand_qty, avg_daily_units, days_cover, reason
    FROM `atlantean-land-415108.sales.stock_cover_alerts`
    WHERE alert_date = DATE '%s'
    ORDER BY branch_code, product_sku""", folder, folder);

  -- 8. The date succeeded: move the watermark, only forwards and only without leaving a gap.
  IF d = IFNULL(DATE_ADD(watermark, INTERVAL 1 DAY), first_date) THEN
    MERGE `atlantean-land-415108.stg_pos.load_watermark` AS t
    USING (SELECT 'pos-branch-margin-daily' AS pipeline_id) AS s
    ON t.pipeline_id = s.pipeline_id
    WHEN MATCHED THEN UPDATE SET
      last_processed_date = d, _source_uri = folder_uri, _load_id = load_id, _loaded_at = CURRENT_TIMESTAMP()
    WHEN NOT MATCHED THEN INSERT (pipeline_id, last_processed_date, _source_uri, _load_id, _loaded_at)
    VALUES (s.pipeline_id, d, folder_uri, load_id, CURRENT_TIMESTAMP());
    SET watermark = d;
  END IF;

  SET d = DATE_ADD(d, INTERVAL 1 DAY);
END WHILE;
