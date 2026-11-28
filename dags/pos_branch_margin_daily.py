"""Daily branch margin and stock cover

Loads each day's POS, product, promotion and inventory files into raw_pos, keeps clean sales and stock in
stg_pos, builds product history, daily branch margin and stock cover alerts in sales, and copies the margin
and the alerts to S3 for Finance HQ and Operations.

Built by the pipeline builder for https://github.com/mohamed1205/dev_agent/issues/43. Spec: pipelines/pos-branch-margin-daily/pipeline.yaml.
Change it with a pipeline request or by asking @claude on its PR, so the spec stays in step.
"""
from __future__ import annotations

import pendulum

from airflow import DAG
from airflow.models.param import Param
from airflow.operators.python import ShortCircuitOperator
from airflow.providers.amazon.aws.transfers.gcs_to_s3 import GCSToS3Operator
from airflow.providers.google.cloud.operators.bigquery import BigQueryCheckOperator, BigQueryInsertJobOperator
from airflow.providers.google.cloud.sensors.gcs import GCSObjectExistenceSensor, GCSObjectsWithPrefixExistenceSensor
from airflow.utils.trigger_rule import TriggerRule

# Write every table and bucket out in full; the checks compare them with the allow-lists in .platform-agents/tools.yaml.
PROJECT = "atlantean-land-415108"
LOCATION = "US"
BUCKET = "atlantean-land-415108-dev-data"
S3_EXPORTS = "s3://pa-demo-exports-897729105732/"
AWS_CONN_ID = "aws_default"

# Files arrive by 02:00 UTC; the run starts at 02:30 UTC and waits until 06:30 UTC before failing.
WAIT_SECONDS = 4 * 60 * 60
DATE_PATTERN = r"^\d{4}-\d{2}-\d{2}$"

default_args = {
    "owner": "data-platform",
    "retries": 2,
    "retry_delay": pendulum.duration(minutes=5),
}


def _is_scheduled_run(params, **_):
    """False for a manual backfill (from_date/to_date given), which never waits for files. Reads only the run's params."""
    return not (params.get("from_date") or params.get("to_date"))


with DAG(
    dag_id="pos_branch_margin_daily",
    description="Daily branch margin and stock cover",
    schedule="30 2 * * *",
    start_date=pendulum.datetime(2026, 11, 28, tz="UTC"),
    catchup=False,
    max_active_runs=1,
    default_args=default_args,
    params={
        "from_date": Param(
            None, type=["null", "string"], format="date", pattern=DATE_PATTERN,
            description="Backfill only: first retail/<date>/ folder to reprocess (YYYY-MM-DD). Leave empty for a normal run.",
        ),
        "to_date": Param(
            None, type=["null", "string"], format="date", pattern=DATE_PATTERN,
            description="Backfill only: last retail/<date>/ folder to reprocess (YYYY-MM-DD). Leave empty for a normal run.",
        ),
    },
    tags=["pipeline:pos-branch-margin-daily", "owner:data-platform"],
) as dag:
    is_scheduled_run = ShortCircuitOperator(
        task_id="is_scheduled_run",
        python_callable=_is_scheduled_run,
        ignore_downstream_trigger_rules=False,
        show_return_value_in_logs=False,
    )
    wait_for_pos_ruh = GCSObjectsWithPrefixExistenceSensor(
        task_id="wait_for_pos_ruh",
        bucket=BUCKET,
        prefix="retail/{{ ds }}/pos_ruh_{{ ds_nodash }}",
        deferrable=True,
        poke_interval=300,
        timeout=WAIT_SECONDS,
    )
    wait_for_pos_jed = GCSObjectsWithPrefixExistenceSensor(
        task_id="wait_for_pos_jed",
        bucket=BUCKET,
        prefix="retail/{{ ds }}/pos_jed_{{ ds_nodash }}",
        deferrable=True,
        poke_interval=300,
        timeout=WAIT_SECONDS,
    )
    wait_for_pos_dmm = GCSObjectsWithPrefixExistenceSensor(
        task_id="wait_for_pos_dmm",
        bucket=BUCKET,
        prefix="retail/{{ ds }}/pos_dmm_{{ ds_nodash }}",
        deferrable=True,
        poke_interval=300,
        timeout=WAIT_SECONDS,
    )
    wait_for_products = GCSObjectExistenceSensor(
        task_id="wait_for_products",
        bucket=BUCKET,
        object="retail/{{ ds }}/products_{{ ds_nodash }}.jsonl",
        deferrable=True,
        poke_interval=300,
        timeout=WAIT_SECONDS,
    )
    # Runs after the waits, or straight away on a backfill (the waits are skipped). Fails on a sensor timeout.
    process_dates = BigQueryInsertJobOperator(
        task_id="process_dates",
        configuration={
            "query": {
                "query": "{% include 'sql/pos_branch_margin_daily/process_dates.sql' %}",
                "useLegacySql": False,
            }
        },
        location=LOCATION,
        project_id=PROJECT,
        trigger_rule=TriggerRule.NONE_FAILED,
    )
    # The copies run even when process_dates failed part-way, so the dates it finished reach S3; the
    # run still fails through check_transaction_id_unique. replace=True overwrites each day's file.
    export_margin_to_s3 = GCSToS3Operator(
        task_id="export_margin_to_s3",
        gcs_bucket=BUCKET,
        prefix="finance/daily_branch_margin/",
        match_glob="finance/daily_branch_margin/*/daily_branch_margin_*.parquet",
        dest_aws_conn_id=AWS_CONN_ID,
        dest_s3_key=S3_EXPORTS,
        replace=True,
        trigger_rule=TriggerRule.ALL_DONE,
    )
    export_stock_alerts_to_s3 = GCSToS3Operator(
        task_id="export_stock_alerts_to_s3",
        gcs_bucket=BUCKET,
        prefix="exports/stock_alerts/",
        match_glob="exports/stock_alerts/*/stock_alerts_*.parquet",
        dest_aws_conn_id=AWS_CONN_ID,
        dest_s3_key=S3_EXPORTS,
        replace=True,
        trigger_rule=TriggerRule.ALL_DONE,
    )
    # The one data quality check the request asks for: transaction_id is unique in staging.
    check_transaction_id_unique = BigQueryCheckOperator(
        task_id="check_transaction_id_unique",
        sql="SELECT COUNT(*) = COUNT(DISTINCT transaction_id) FROM `atlantean-land-415108.stg_pos.pos_transactions`",
        use_legacy_sql=False,
        location=LOCATION,
    )

    waits = [wait_for_pos_ruh, wait_for_pos_jed, wait_for_pos_dmm, wait_for_products]
    is_scheduled_run >> waits
    waits >> process_dates
    process_dates >> [export_margin_to_s3, export_stock_alerts_to_s3, check_transaction_id_unique]
