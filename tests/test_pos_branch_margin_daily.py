"""Tests for pipeline pos-branch-margin-daily (dags/pos_branch_margin_daily.py).

Every expectation comes from the spec (pipelines/pos-branch-margin-daily/pipeline.yaml), its request
(https://github.com/mohamed1205/dev_agent/issues/43) and .platform-agents/conventions.yaml, not from the code.
Nothing here reaches Composer, BigQuery, Cloud Storage or S3: the DAG is only loaded, and the callable is
called with made-up params.
"""
from __future__ import annotations

import datetime
import pathlib

import pytest
from airflow.models import DagBag
from hypothesis import given, strategies as st

import pos_branch_margin_daily as module  # dags/ is on the Python path
from pos_branch_margin_daily import _is_scheduled_run

DAG_ID = "pos_branch_margin_daily"
WAITS = ["wait_for_pos_ruh", "wait_for_pos_jed", "wait_for_pos_dmm", "wait_for_products"]
AFTER_PROCESS = ["export_margin_to_s3", "export_stock_alerts_to_s3", "check_transaction_id_unique"]
# pipelines/pos-branch-margin-daily/pipeline.yaml: steps
STEPS = ["is_scheduled_run", *WAITS, "process_dates", *AFTER_PROCESS]

SOURCE_BUCKET = "atlantean-land-415108-dev-data"
S3_BUCKET = "pa-demo-exports-897729105732"


@pytest.fixture(scope="module")
def dag():
    bag = DagBag(dag_folder="dags", include_examples=False)  # composer-dev's repo_path; tests run from the repo root
    assert not bag.import_errors, bag.import_errors
    assert DAG_ID in bag.dags
    # The DAG under test is the one the imported module builds, so the checks' mutation run, which maps a test
    # to the modules it imports, sees these assertions as tests of dags/pos_branch_margin_daily.py.
    assert module.dag.dag_id == DAG_ID
    return module.dag


def task(dag, task_id):
    return dag.get_task(task_id)


# ------------------------------------------------------------------------------------------ steps and order
def test_the_dag_has_exactly_the_spec_steps(dag):
    assert sorted(dag.task_ids) == sorted(STEPS)


def test_is_scheduled_run_comes_first_and_gates_every_wait(dag):
    first = task(dag, "is_scheduled_run")
    assert first.upstream_task_ids == set()
    assert first.downstream_task_ids == set(WAITS)


@pytest.mark.parametrize("wait_id", WAITS)
def test_each_wait_sits_between_is_scheduled_run_and_process_dates(dag, wait_id):
    wait = task(dag, wait_id)
    assert wait.upstream_task_ids == {"is_scheduled_run"}
    assert wait.downstream_task_ids == {"process_dates"}


def test_process_dates_waits_for_all_four_files(dag):
    assert task(dag, "process_dates").upstream_task_ids == set(WAITS)


def test_exports_and_the_check_run_after_process_dates(dag):
    assert task(dag, "process_dates").downstream_task_ids == set(AFTER_PROCESS)
    for task_id in AFTER_PROCESS:
        assert task(dag, task_id).upstream_task_ids == {"process_dates"}
        assert task(dag, task_id).downstream_task_ids == set()


# spec, is_scheduled_run: "False on a manual backfill (from_date/to_date), which skips the waits and never
# waits for files"; process_dates must still run then. Spec, wait_for_pos_ruh: "Waits until 06:30 UTC
# (4 hours), then fails; the watermark stays", so process_dates must not run after a failed wait.
def test_a_backfill_skips_only_the_waits_and_still_processes(dag):
    gate = task(dag, "is_scheduled_run")
    assert type(gate).__name__ == "ShortCircuitOperator"
    assert gate.ignore_downstream_trigger_rules is False
    assert task(dag, "process_dates").trigger_rule in ("none_failed", "none_failed_min_one_success")


# ------------------------------------------------------------------------------------------ schedule and conventions
def test_schedule_is_0230_utc_daily(dag):
    # spec: schedule "30 2 * * *", timezone UTC
    assert dag.timetable.summary == "30 2 * * *"
    assert dag.timezone.name == "UTC"


def test_conventions(dag):
    # spec owner, and conventions.yaml defaults
    assert dag.owner == "data-platform"
    assert not dag.catchup
    assert dag.max_active_runs == 1
    assert "pipeline:pos-branch-margin-daily" in dag.tags
    assert "owner:data-platform" in dag.tags


@pytest.mark.parametrize("task_id", STEPS)
def test_every_step_retries_twice_five_minutes_apart(dag, task_id):
    t = task(dag, task_id)
    assert t.owner == "data-platform"
    assert t.retries == 2
    assert t.retry_delay == datetime.timedelta(minutes=5)


def test_a_backfill_takes_from_date_and_to_date_and_a_normal_run_needs_neither(dag):
    # spec: "a manual run with from_date/to_date reprocesses a range"
    assert {"from_date", "to_date"} <= set(dag.params.keys())
    assert dag.params["from_date"] is None
    assert dag.params["to_date"] is None


# ------------------------------------------------------------------------------------------ the waits
@pytest.mark.parametrize("wait_id, prefix", [
    ("wait_for_pos_ruh", "retail/{{ ds }}/pos_ruh_{{ ds_nodash }}"),
    ("wait_for_pos_jed", "retail/{{ ds }}/pos_jed_{{ ds_nodash }}"),
    ("wait_for_pos_dmm", "retail/{{ ds }}/pos_dmm_{{ ds_nodash }}"),
])
def test_each_branch_wait_looks_for_its_own_pos_file_in_the_run_date_folder(dag, wait_id, prefix):
    # spec inputs: gs://atlantean-land-415108-dev-data/retail/{{ ds }}/pos_<branch>_{{ ds_nodash }}*
    # (a prefix, so a re-sent ..._resend.csv also counts)
    wait = task(dag, wait_id)
    assert wait.bucket == SOURCE_BUCKET
    assert wait.prefix == prefix


def test_wait_for_products_looks_for_the_day_snapshot(dag):
    # spec input: gs://atlantean-land-415108-dev-data/retail/{{ ds }}/products_{{ ds_nodash }}.jsonl
    wait = task(dag, "wait_for_products")
    assert wait.bucket == SOURCE_BUCKET
    assert wait.object == "retail/{{ ds }}/products_{{ ds_nodash }}.jsonl"


@pytest.mark.parametrize("wait_id", WAITS)
def test_each_wait_gives_up_after_four_hours_without_holding_a_worker(dag, wait_id):
    # request Q9: "4 hours for the schedule"; spec: "Waits until 06:30 UTC (4 hours), then fails"
    wait = task(dag, wait_id)
    assert wait.timeout == 4 * 60 * 60
    assert wait.deferrable is True


# ------------------------------------------------------------------------------------------ process_dates
def test_process_dates_runs_the_spec_sql_file_in_us(dag):
    # spec: file dags/sql/pos_branch_margin_daily/process_dates.sql, on bigquery-dev (location US)
    step = task(dag, "process_dates")
    query = step.configuration["query"]
    assert "sql/pos_branch_margin_daily/process_dates.sql" in query["query"]
    assert query["useLegacySql"] is False
    assert step.location == "US"
    assert step.project_id == "atlantean-land-415108"
    assert pathlib.Path("dags/sql/pos_branch_margin_daily/process_dates.sql").is_file()


# ------------------------------------------------------------------------------------------ exports to S3
@pytest.mark.parametrize("task_id, path", [
    ("export_margin_to_s3", "finance/daily_branch_margin/*/daily_branch_margin_*.parquet"),
    ("export_stock_alerts_to_s3", "exports/stock_alerts/*/stock_alerts_*.parquet"),
])
def test_each_export_copies_its_own_files_to_the_spec_s3_keys(dag, task_id, path):
    # spec: gs://atlantean-land-415108-dev-data/<path> -> s3://pa-demo-exports-897729105732/<path>
    # (the copy keeps the object path in the S3 key), overwritten on a rerun, over aws_default (request Q8)
    step = task(dag, task_id)
    assert step.gcs_bucket == SOURCE_BUCKET
    assert step.match_glob == path
    assert path.startswith(step.prefix)
    assert step.dest_s3_key.rstrip("/") == f"s3://{S3_BUCKET}"
    assert step.dest_aws_conn_id == "aws_default"
    assert step.replace is True


def test_the_margin_export_never_picks_up_the_stock_alerts_and_the_other_way_round(dag):
    margin = task(dag, "export_margin_to_s3")
    alerts = task(dag, "export_stock_alerts_to_s3")
    assert not alerts.match_glob.startswith(margin.prefix)
    assert not margin.match_glob.startswith(alerts.prefix)


# ------------------------------------------------------------------------------------------ the check
def test_the_check_tests_transaction_id_unique_in_staging(dag):
    # spec: check_transaction_id_unique, input stg_pos.pos_transactions; business_logic.md: "transaction_id is
    # unique in stg_pos.pos_transactions"
    check = task(dag, "check_transaction_id_unique")
    assert type(check).__name__ == "BigQueryCheckOperator"
    assert "atlantean-land-415108.stg_pos.pos_transactions" in check.sql
    assert "transaction_id" in check.sql
    assert check.use_legacy_sql is False


# ------------------------------------------------------------------------------------------ _is_scheduled_run
def test_a_scheduled_run_waits_for_files():
    assert _is_scheduled_run(params={"from_date": None, "to_date": None}) is True


def test_a_backfill_with_both_dates_skips_the_waits():
    assert _is_scheduled_run(params={"from_date": "2026-01-01", "to_date": "2026-01-02"}) is False


def test_a_backfill_with_only_from_date_skips_the_waits():
    assert _is_scheduled_run(params={"from_date": "2026-01-01", "to_date": None}) is False


def test_a_backfill_with_only_to_date_skips_the_waits():
    assert _is_scheduled_run(params={"from_date": None, "to_date": "2026-01-02"}) is False


def test_the_rest_of_the_context_is_ignored():
    # spec: "Reads only the run's params"
    assert _is_scheduled_run(params={"from_date": None, "to_date": None}, ds="2026-01-01", run_id="run-1") is True


# spec, is_scheduled_run: "False on a manual backfill (from_date/to_date), which skips the waits and never
# waits for files": whichever date is given, and whatever it is, a backfill never waits.
@given(day=st.dates(), which=st.sampled_from(["from_date", "to_date", "both"]))
def test_any_backfill_never_waits_for_files(day, which):
    params = {"from_date": None, "to_date": None}
    for key in (["from_date", "to_date"] if which == "both" else [which]):
        params[key] = day.isoformat()
    assert _is_scheduled_run(params=params) is False


# ---------------------------------------------------------------------- poke interval and start date
# Not in the spec: the builder's choices, pinned so any change to them is deliberate.
@pytest.mark.parametrize("wait_id", WAITS)
def test_each_wait_checks_for_its_file_every_five_minutes(dag, wait_id):
    assert task(dag, wait_id).poke_interval == 5 * 60


def test_the_dag_starts_on_2026_11_28_utc(dag):
    assert dag.start_date == datetime.datetime(2026, 11, 28, tzinfo=datetime.timezone.utc)
