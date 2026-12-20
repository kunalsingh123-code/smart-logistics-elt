
import pandas as pd
import os
import uuid

from pathlib import Path
from dotenv import load_dotenv
from sqlalchemy import create_engine, text, URL, inspect


# ==========================================
# 1. PROJECT CONFIGURATION
# ==========================================

BASE_DIR = Path(__file__).resolve().parent.parent
DATA_DIR = BASE_DIR / "data"

load_dotenv(BASE_DIR / ".env")

DB_HOST = os.getenv("DB_HOST")
DB_PORT = int(os.getenv("DB_PORT", 5432))
DB_NAME = os.getenv("DB_NAME")
DB_USER = os.getenv("DB_USER")
DB_PASSWORD = os.getenv("DB_PASSWORD")

if not all([DB_HOST, DB_NAME, DB_USER, DB_PASSWORD]):
    raise ValueError("Database configuration is missing in .env")


# ==========================================
# 2. DATABASE CONNECTION
# ==========================================

database_url = URL.create(
    drivername="postgresql+psycopg2",
    username=DB_USER,
    password=DB_PASSWORD,
    host=DB_HOST,
    port=DB_PORT,
    database=DB_NAME
)

engine = create_engine(database_url)

print("\nConnected to PostgreSQL:", DB_NAME)


# ==========================================
# 3. DEFINE SOURCE FILES AND TABLES
# ==========================================

source_tables = {
    "customers.csv": "customers_raw",
    "products.csv": "products_raw",
    "inventory.csv": "inventory_raw",
    "orders.csv": "orders_raw",
    "shipments.csv": "shipments_raw"
}


# ==========================================
# 4. GENERATE BATCH INFORMATION
# ==========================================

batch_id = str(uuid.uuid4())
ingestion_time = pd.Timestamp.now(tz="UTC")


# ==========================================
# 5. CHECK EXISTING TABLES
# ==========================================

inspector = inspect(engine)

existing_tables = [
    table
    for table in source_tables.values()
    if inspector.has_table(table, schema="bronze")
]

if existing_tables:
    raise RuntimeError(
        "Bronze tables already exist: "
        + ", ".join(existing_tables)
        + ". Loading stopped to prevent accidental replacement."
    )


# ==========================================
# 6. LOAD DATA INTO BRONZE
# ==========================================

load_summary = []

with engine.begin() as connection:

    connection.execute(
        text("CREATE SCHEMA IF NOT EXISTS bronze")
    )

    for file_name, table_name in source_tables.items():

        file_path = DATA_DIR / file_name

        if not file_path.exists():
            raise FileNotFoundError(
                f"Source file not found: {file_path}"
            )

        df = pd.read_csv(file_path)

        source_record_count = len(df)

        # Add ingestion metadata
        df["source_file"] = file_name
        df["ingested_at"] = ingestion_time
        df["batch_id"] = batch_id

        # Load original records into PostgreSQL
        df.to_sql(
            name=table_name,
            con=connection,
            schema="bronze",
            if_exists="fail",
            index=False
        )

        load_summary.append({
            "table_name": table_name,
            "records_loaded": source_record_count
        })

        print(
            f"Loaded {source_record_count} records "
            f"into bronze.{table_name}"
        )


# ==========================================
# 7. VERIFY DATABASE RECORD COUNTS
# ==========================================

print("\n========== BRONZE LOAD VERIFICATION ==========")

with engine.connect() as connection:

    total_loaded = 0

    for item in load_summary:

        table_name = item["table_name"]

        result = connection.execute(
            text(
                f'SELECT COUNT(*) FROM bronze."{table_name}"'
            )
        )

        database_count = result.scalar_one()

        print(
            f"{table_name}: "
            f"{database_count} records"
        )

        total_loaded += database_count

print("\nTotal records loaded:", total_loaded)

print("\n========== BRONZE LOAD COMPLETED ==========")

engine.dispose()
