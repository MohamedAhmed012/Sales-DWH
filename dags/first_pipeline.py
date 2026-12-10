from datetime import datetime, timedelta
from airflow.sdk import DAG
from airflow.providers.common.sql.operators.sql import SQLExecuteQueryOperator

default_args = {
    "owner": "mohamed",
    "retries": 2,
    "retry_delay": timedelta(minutes=1),
}

with DAG(
    dag_id="sales_dwh_etl",
    description="Sales DWH: Staging -> Dimensions -> Fact -> Quality check",
    start_date=datetime(2026, 1, 1),
    schedule="@daily",
    catchup=False,
    default_args=default_args,
    tags=["sales", "dwh"],
) as dag:

    load_staging = SQLExecuteQueryOperator(
        task_id="load_staging",
        conn_id="sales_mssql",
        sql="EXEC etl.load_staging",
        autocommit=True,
    )

    load_dimensions = SQLExecuteQueryOperator(
        task_id="load_dimensions",
        conn_id="sales_mssql",
        sql="EXEC etl.Load_Dimensions",
        autocommit=True,
    )

    load_fact = SQLExecuteQueryOperator(
        task_id="load_fact",
        conn_id="sales_mssql",
        sql="EXEC etl.Load_FactSales",
        autocommit=True,
    )

    check_quality = SQLExecuteQueryOperator(
        task_id="check_quality",
        conn_id="sales_mssql",
        sql="EXEC etl.Check_Quality",
        autocommit=True,
        retries=0,
    )

    load_staging >> load_dimensions >> load_fact >> check_quality