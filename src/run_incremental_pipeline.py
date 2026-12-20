
import os
import sys
import subprocess
from pathlib import Path

from dotenv import load_dotenv
from sqlalchemy import URL, create_engine, text
from logger_config import get_logger


# ==========================================
# CONFIGURATION
# ==========================================

PROJECT_ROOT = Path(__file__).resolve().parents[1]

load_dotenv(PROJECT_ROOT / ".env")

# Initialize logger
logger = get_logger("incremental_pipeline")


SQL_FILES = [
    "sql/silver/clean_customers.sql",
    "sql/silver/clean_products.sql",
    "sql/silver/clean_inventory.sql",
    "sql/silver/clean_orders.sql",
    "sql/silver/clean_shipments.sql",

    # Capture rejected records
    "sql/audit/capture_rejected_records.sql",

    # Gold layer
    "sql/gold/load_dimensions.sql",
    "sql/gold/customer_scd2.sql",
    "sql/gold/load_fact_tables.sql",

    # Data quality results
    "sql/audit/record_data_quality_results.sql"
]


# ==========================================
# DATABASE CONNECTION
# ==========================================

def get_engine():

    db_url = URL.create(
        drivername="postgresql+psycopg2",
        username=os.getenv("DB_USER"),
        password=os.getenv("DB_PASSWORD", ""),
        host=os.getenv("DB_HOST"),
        port=int(os.getenv("DB_PORT", "5432")),
        database=os.getenv("DB_NAME")
    )

    logger.info("Creating PostgreSQL database connection")

    return create_engine(db_url, pool_pre_ping=True)


# ==========================================
# EXECUTE SQL FILES
# ==========================================

def execute_sql_file(conn, filename):

    file_path = PROJECT_ROOT / filename

    if not file_path.exists():
        raise FileNotFoundError(
            f"SQL file not found: {filename}"
        )

    sql_code = file_path.read_text(encoding="utf-8").strip()

    if not sql_code:
        raise ValueError(f"SQL file is empty: {filename}")

    conn.exec_driver_sql(sql_code)

    logger.info("Executed SQL file successfully: %s", filename)


# ==========================================
# VALIDATE SILVER AND GOLD COUNTS
# ==========================================

def validate_counts(conn):

    checks = [
        (
            "Customers",
            "SELECT COUNT(*) FROM silver.customers",
            "SELECT COUNT(*) FROM gold.dim_customer WHERE is_current = TRUE"
        ),
        (
            "Products",
            "SELECT COUNT(*) FROM silver.products",
            "SELECT COUNT(*) FROM gold.dim_product"
        ),
        (
            "Orders",
            "SELECT COUNT(*) FROM silver.orders",
            "SELECT COUNT(*) FROM gold.fact_orders"
        ),
        (
            "Shipments",
            "SELECT COUNT(*) FROM silver.shipments",
            "SELECT COUNT(*) FROM gold.fact_shipments"
        ),
        (
            "Inventory",
            "SELECT COUNT(*) FROM silver.inventory",
            "SELECT COUNT(*) FROM gold.fact_inventory"
        ),
        (
            "Warehouses",
            "SELECT COUNT(DISTINCT warehouse_id) FROM silver.inventory",
            "SELECT COUNT(*) FROM gold.dim_warehouse"
        )
    ]

    print("\n========== SILVER-GOLD RECONCILIATION ==========")

    logger.info("Starting Silver-Gold reconciliation")

    for name, silver_query, gold_query in checks:

        silver_count = conn.execute(
            text(silver_query)
        ).scalar_one()

        gold_count = conn.execute(
            text(gold_query)
        ).scalar_one()

        print(
            f"{name}: Silver={silver_count}, "
            f"Gold={gold_count}"
        )

        logger.info(
            "%s reconciliation: Silver=%s, Gold=%s",
            name,
            silver_count,
            gold_count
        )

        if silver_count != gold_count:

            logger.error(
                "Reconciliation failed for %s",
                name
            )

            raise ValueError(
                f"Reconciliation failed for {name}"
            )

    print("\nAll reconciliation checks passed!")

    logger.info("All reconciliation checks passed")


# ==========================================
# MAIN PIPELINE
# ==========================================

def main():

    engine = get_engine()
    run_id = None
    rejected_before = 0

    try:

        logger.info("Incremental pipeline started")

        # ==================================
        # CREATE PIPELINE AUDIT RECORD
        # ==================================

        with engine.begin() as conn:

            run_id = conn.execute(
                text("""
                    INSERT INTO audit.pipeline_runs (
                        pipeline_name,
                        run_status
                    )
                    VALUES (
                        'incremental_silver_gold_load',
                        'RUNNING'
                    )
                    RETURNING run_id
                """)
            ).scalar_one()

            # Capture rejected records BEFORE this run
            rejected_before = conn.execute(
                text("""
                    SELECT COUNT(*)
                    FROM audit.rejected_records
                """)
            ).scalar_one()

        logger.info(
            "Pipeline run started. Run ID: %s",
            run_id
        )

        # ==================================
        # STEP 1: BRONZE
        # ==================================

        print("\n========== STEP 1: BRONZE ==========")

        logger.info("Starting Bronze incremental loading")

        subprocess.run(
            [
                sys.executable,
                str(
                    PROJECT_ROOT / "src" /
                    "load_bronze_incremental.py"
                )
            ],
            cwd=PROJECT_ROOT,
            check=True
        )

        logger.info("Bronze incremental loading completed")

        # ==================================
        # STEP 2: SILVER AND GOLD
        # ==================================

        print("\n========== STEP 2: SILVER AND GOLD ==========")

        logger.info("Starting Silver and Gold processing")

        with engine.begin() as conn:

            for filename in SQL_FILES:
                execute_sql_file(conn, filename)

            # STEP 3: RECONCILIATION
            validate_counts(conn)

        # ==================================
        # STEP 4: FINAL PIPELINE AUDIT
        # ==================================

        with engine.begin() as conn:

            rejected_after = conn.execute(
                text("""
                    SELECT COUNT(*)
                    FROM audit.rejected_records
                """)
            ).scalar_one()

            records_rejected = max(
                0,
                rejected_after - rejected_before
            )

            conn.execute(
                text("""
                    UPDATE audit.pipeline_runs
                    SET
                        end_time = CURRENT_TIMESTAMP,
                        run_status = 'SUCCESS',
                        records_rejected = :records_rejected
                    WHERE run_id = :run_id
                """),
                {
                    "run_id": run_id,
                    "records_rejected": records_rejected
                }
            )

        logger.info(
            "New rejected records captured: %s",
            records_rejected
        )

        logger.info(
            "Pipeline run %s completed successfully",
            run_id
        )

        print("\n==========================================")
        print("COMPLETE INCREMENTAL PIPELINE SUCCESSFUL")
        print("==========================================")

    except Exception as error:

        logger.exception("Incremental pipeline failed")

        if run_id is not None:

            try:

                with engine.begin() as conn:

                    conn.execute(
                        text("""
                            UPDATE audit.pipeline_runs
                            SET
                                end_time = CURRENT_TIMESTAMP,
                                run_status = 'FAILED',
                                error_message = :error
                            WHERE run_id = :run_id
                        """),
                        {
                            "run_id": run_id,
                            "error": str(error)
                        }
                    )

                logger.info(
                    "Failed pipeline run recorded. Run ID: %s",
                    run_id
                )

            except Exception as audit_error:

                logger.exception(
                    "Could not update pipeline failure audit: %s",
                    audit_error
                )

        print("\nPIPELINE FAILED:", error)

        raise

    finally:

        engine.dispose()

        logger.info("Database connection resources closed")


if __name__ == "__main__":
    main()
