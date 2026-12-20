# Smart Logistics Data Platform – End-to-End ELT Pipeline

## Project Overview

Built an end-to-end logistics data engineering platform using Python, PostgreSQL and SQL. The project processes logistics and inventory data through a Medallion Architecture (Bronze, Silver and Gold), transforming raw CSV files into clean, business-ready warehouse tables.

The pipeline includes incremental data ingestion, data quality validation, rejected-record management, customer history tracking using SCD Type 2, audit logging and automated reconciliation.

## Technology Stack

- **Programming:** Python
- **Data Processing:** Pandas, NumPy
- **Database:** PostgreSQL
- **Database Connectivity:** SQLAlchemy, psycopg2
- **Query Language:** SQL
- **Configuration:** Python dotenv
- **Logging:** Python logging module
- **Version Control:** Git and GitHub

## Architecture

CSV Source Files → Python Incremental Ingestion → PostgreSQL Bronze → Silver → Gold → Audit and Monitoring

### 1. Source Layer

Five logistics CSV datasets:

| Dataset | Initial Records |
|---|---:|
| Customers | 301 |
| Products | 50 |
| Inventory | 500 |
| Orders | 2,000 |
| Shipments | 1,095 |
| **Total** | **3,946** |

Additional records were subsequently appended to test incremental ingestion.

### 2. Bronze Layer – Raw Data

- Loads source CSV files into PostgreSQL.
- Preserves source records and ingestion metadata.
- Generates batch IDs and ingestion timestamps.
- Uses row-count watermarks to identify newly appended records.
- Tracks ingestion history.

### 3. Silver Layer – Cleansing and Transformation

Five cleaned business tables:

- Customers
- Products
- Inventory
- Orders
- Shipments

Data quality operations include:

- Duplicate identification and removal.
- Missing and invalid value handling.
- Data type conversions.
- Referential integrity validation.
- Inventory stock calculations.
- Order amount validation.
- Shipment status validation.

Invalid records are preserved separately in the audit schema.

### 4. Gold Layer – Data Warehouse

Implemented a Star Schema containing:

**Dimension tables**
- dim_customer
- dim_product
- dim_warehouse
- dim_date

**Fact tables**
- fact_orders
- fact_shipments
- fact_inventory

Implemented Customer Slowly Changing Dimension Type 2 (SCD Type 2) to preserve historical customer information.

### 5. Incremental Loading and Automation

Developed Python-based incremental loading using source row-count watermarks.

Features:
- Detects newly appended CSV records.
- Avoids duplicate Bronze ingestion.
- Updates watermarks after successful insertion.
- Automates Silver and Gold processing.
- Executes SQL transformation scripts through Python.
- Supports transaction rollback for downstream processing failures.

### 6. Data Quality and Audit Framework

Implemented PostgreSQL audit tables:

- pipeline_runs
- table_watermarks
- rejected_records
- data_quality_results

Features:
- Pipeline execution history.
- Successful and failed run tracking.
- Rejected-record storage with JSONB.
- Automated data quality results.
- Silver-to-Gold reconciliation.
- Record-level processing counts.

### 7. Logging and Monitoring

Implemented Python logging to track:

- Pipeline execution.
- CSV processing.
- New records detected.
- Database loading activity.
- SQL execution.
- Reconciliation results.
- Errors and exception tracebacks.

Log file: `logs/elt_pipeline.log`

## Project Structure

```text
elt-logistics/
│
├── data/
│   ├── customers.csv
│   ├── products.csv
│   ├── inventory.csv
│   ├── orders.csv
│   └── shipments.csv
│
├── src/
│   ├── generate_all_data.py
│   ├── validate_data.py
│   ├── load_bronze.py
│   ├── load_bronze_incremental.py
│   ├── run_incremental_pipeline.py
│   └── logger_config.py
│
├── sql/
│   ├── bronze/
│   ├── silver/
│   ├── gold/
│   └── audit/
│
├── logs/
│   └── elt_pipeline.log
│
├── .env
├── .gitignore
└── README.md
```

## Database Schemas

| Schema | Responsibility |
|---|---|
| bronze | Raw source data |
| silver | Cleaned and validated data |
| gold | Business-ready warehouse |
| audit | Pipeline history and data quality |

## Setup and Execution

### 1. Clone the repository

```bash
git clone YOUR_GITHUB_REPOSITORY_URL
cd elt-logistics
```

### 2. Create a virtual environment

```powershell
python -m venv venv
venv\Scripts\activate
```

### 3. Install dependencies

```powershell
pip install pandas numpy sqlalchemy psycopg2-binary python-dotenv Faker
```

### 4. Configure database credentials

Create a `.env` file in the project root:

```env
DB_HOST=localhost
DB_PORT=5432
DB_NAME=smart_logistic_db
DB_USER=postgres
DB_PASSWORD=YOUR_LOCAL_PASSWORD
```

Never commit `.env` to GitHub.

### 5. Execute the pipeline

After configuring PostgreSQL and creating the required schemas, tables, and initial watermarks, execute:

```powershell
python src/run_incremental_pipeline.py
```

The script runs Bronze incremental ingestion, Silver transformations, rejected-record capture, Gold loading, quality checks and reconciliation.

## Final Project Results

The latest validated warehouse contained:

| Component | Records |
|---|---:|
| Silver Customers | 300 |
| Silver Products | 52 |
| Silver Inventory | 499 |
| Silver Orders | 1,998 |
| Silver Shipments | 1,092 |
| Gold Customers | 300 |
| Gold Products | 52 |
| Gold Warehouses | 10 |
| Gold Fact Orders | 1,998 |
| Gold Fact Shipments | 1,092 |
| Gold Fact Inventory | 499 |

### Validation Results

- 5 Silver data quality checks passed.
- 6 Gold reconciliation checks passed.
- Zero failed checks in the latest validated run.
- 9 initial rejected records captured and preserved.
- Incremental ingestion tested with additional products and orders.
- Duplicate prevention and repeated pipeline execution tested.
- Python logging integrated into Bronze ingestion and pipeline orchestration.

## Key Learning Outcomes

- End-to-end ELT pipeline development.
- PostgreSQL schema and data warehouse design.
- Medallion Architecture.
- Star Schema modelling.
- Incremental data ingestion and watermarks.
- SQL-based data cleansing and transformations.
- Slowly Changing Dimension Type 2.
- Data quality validation and reconciliation.
- Python database connectivity using SQLAlchemy.
- Pipeline auditing, logging and error handling.

---

**Project:** Smart Logistics Data Platform  
**Category:** Data Engineering / ELT  
**Primary Stack:** Python, SQL, PostgreSQL, Pandas
