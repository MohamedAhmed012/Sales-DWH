# Sales Data Warehouse with Airflow

A batch ETL pipeline that loads sales data from an OLTP source database into a **star-schema data warehouse** on SQL Server, orchestrated by **Apache Airflow** running in Docker.



## Architecture

```mermaid
flowchart LR
    A[(Sales_Source<br/>OLTP)] -->|Load Staging| B[(Staging Schema)]
    B -->|Load Dimensions| C[(DimCustomer<br/>DimProduct<br/>DimDate)]
    B -->|Load FactSales| D[(FactSales)]
    C --> D
    D -->|Check Quality| E{{Data Quality Checks}}

    classDef database fill:#DBEAFE,stroke:#2563EB,color:#000000,stroke-width:2px
    classDef quality fill:#EDE9FE,stroke:#7C3AED,color:#4C1D95,stroke-width:2px

    class A,B,C,D database
    class E quality

    linkStyle default stroke:#2563EB,stroke-width:2px,color:#FFFFFF
```


### Airflow DAG

The `sales_dwh_etl` DAG runs on a daily schedule.

```text
load_staging
     |
load_dimensions
     |
load_fact
     |
check_quality
```

Each task executes a SQL Server stored procedure through the Airflow connection `sales_mssql`.

## Data Model

The warehouse follows a **Star Schema** design.

The grain of the fact table is **one row per product line within an order**.

```mermaid
erDiagram
    DimCustomer ||--o{ FactSales : CustomerKey
    DimProduct  ||--o{ FactSales : Products_Key
    DimDate     ||--o{ FactSales : Date_Key

    FactSales {
        int SalesKey PK
        int OrderDetailID UK
        int OrderID
        int ProductKey FK
        int CustomerKey FK
        int Date_Key FK
        int Quantity
        decimal UnitPrice
        decimal SalesAmount
    }
```

### Dimension Tables

- `DimCustomer`
- `DimProduct`
- `DimDate`

### Fact Table

- `FactSales`

### Key Design Details

- `CustomerKey` and `Products_Key` are surrogate keys generated using `IDENTITY`.
- `Date_Key` uses the `YYYYMMDD` format.
- `DimDate` is generated using a recursive CTE covering 2025–2030.
- Foreign key constraints maintain relationships between the fact and dimension tables.
- A unique constraint on `OrderDetailID` prevents duplicate sales line identifiers in the fact table.

## ETL Design Decisions

- **Re-runnable ETL:** Staging tables are truncated and reloaded on every run. Dimensions use `NOT EXISTS` to avoid inserting existing records. The fact table prevents duplicate sales line identifiers through its unique constraint and loading logic.
- **Stable surrogate keys:** Dimension tables are not truncated during ETL runs, preserving the keys referenced by `FactSales`.
- **Transactions and error handling:** The staging ETL procedure uses `BEGIN TRY / BEGIN CATCH` and transaction handling to roll back changes on failure and re-throw errors.
- **Data quality:** A dedicated `etl.Check_Quality` procedure validates the warehouse data before the pipeline finishes.

## Tech Stack

- Microsoft SQL Server (T-SQL)
- Apache Airflow 3.1.3
- Docker Compose
- PostgreSQL (Airflow metadata database)
- Python

## Project Structure

```text
.
├── dags/
│   └── first_pipeline.py
│
├── sql/
│   ├── Create_Source/
│   │   └── Source database creation scripts
│   ├── Create_DWH/
│   │   └── Data Warehouse creation scripts
│   ├── Stored_Procedures/
│   │   └── ETL and data quality procedures
│   └── analytical_queries/
│       └── Sales analysis queries
│
├── Dockerfile
├── docker-compose.yaml
├── .env.example
├── .gitignore
└── README.md
```

## How to Run

### Requirements

- Docker Desktop
- Microsoft SQL Server
- SQL Server Management Studio (SSMS)
- SQL Server with **TCP/IP enabled on port 1433** (required for the Airflow container to connect).
- SQL Server Authentication enabled.

### 1. Create the Databases

Run the SQL scripts in SSMS in the following order:

1. `sql/Create_Source/`
2. `sql/Create_DWH/`
3. `sql/Stored_Procedures/` (ETL procedures, then the data quality procedure).

### 2. Create a SQL Login for Airflow

Create a dedicated SQL Server login and grant it the required permissions.

Replace `YourStrongPassword` with your own password.

```sql
CREATE LOGIN airflow_etl WITH PASSWORD = 'YourStrongPassword';

USE Sales_Source;
CREATE USER airflow_etl FOR LOGIN airflow_etl;
ALTER ROLE db_datareader ADD MEMBER airflow_etl;

USE Sales_DWH;
CREATE USER airflow_etl FOR LOGIN airflow_etl;
ALTER ROLE db_owner ADD MEMBER airflow_etl;
```

### 3. Configure Environment Variables

Copy `.env.example` to `.env` and provide the required values:

```env
AIRFLOW_JWT_SECRET=<random string>
MSSQL_PASSWORD=<password of airflow_etl>
```

Generate a secure JWT secret using:

```bash
python -c "import secrets; print(secrets.token_urlsafe(32))"
```

**Important:** Never commit your `.env` file or expose database credentials and secret keys.

### 4. Build and Start Airflow

Run the following commands from the project directory:

```bash
docker compose build
docker compose up airflow-init
docker compose up -d
```

### 5. Run the Pipeline

Open the Airflow web interface:

`http://localhost:8080`

Enable and trigger the `sales_dwh_etl` DAG.

The pipeline executes four tasks in sequence:

1. Load Staging
2. Load Dimensions
3. Load Fact Sales
4. Check Data Quality

### 6. Explore the Results

Run the analytical SQL queries in:

`sql/analytical_queries/`

These queries cover:

- Overall sales performance.
- Monthly sales analysis.
- Top-selling products.
- Sales by country.
- Top customers by sales.

> **Note:** The current Airflow authentication configuration is intended for local development, not production deployment. The `sales_mssql` connection is defined in `docker-compose.yaml` and reads its password from `.env`.

## Possible Next Steps

- Implement SCD Type 2 for `DimCustomer`.
- Introduce incremental extraction instead of a full staging reload.
- Build a Power BI dashboard on top of the warehouse.
- Add alerting for failed Airflow tasks.
