
import os
import uuid
from pathlib import Path

import pandas as pd
from dotenv import load_dotenv
from sqlalchemy import URL, create_engine, text

from logger_config import get_logger


# ==========================================
# CONFIGURATION
# ==========================================

PROJECT_ROOT = Path(__file__).resolve().parents[1]
DATA_DIR = PROJECT_ROOT / "data"

load_dotenv(PROJECT_ROOT / ".env")

# Initialize logger
logger = get_logger("bronze_incremental")


FILES = {
    "customers.csv": "customers_raw",
    "products.csv": "products_raw",
    "inventory.csv": "inventory_raw",
    "orders.csv": "orders_raw",
    "shipments.csv": "shipments_raw"
}


# ==========================================
# DATABASE CONNECTION
# ==========================================

def get_engine():

    required = ["DB_HOST", "DB_NAME", "DB_USER"]

    missing = [key for key in required if not os.getenv(key)]

    if missing:
        logger.error("Missing database settings: %s", missing)

        raise ValueError(
            f"Missing database settings in .env: {missing}"
        )

    db_url = URL.create(
        drivername="postgresql+psycopg2",
        username=os.getenv("DB_USER"),
        password=os.getenv("DB_PASSWORD", ""),
        host=os.getenv("DB_HOST"),
        port=int(os.getenv("DB_PORT", "5432")),
        database=os.getenv("DB_NAME")
    )

    logger.info("Creating Bronze database connection")

    return create_engine(db_url, pool_pre_ping=True)


# ==========================================
# INCREMENTAL BRONZE LOADING
# ==========================================

def main():

    engine = get_engine()

    records_read = 0
    records_inserted = 0
    load_summary = []

    logger.info("Bronze incremental loading started")

    try:

        # One transaction for all five source tables.
        with engine.begin() as conn:

            result = conn.execute(
                text("""
                    INSERT INTO audit.pipeline_runs (
                        pipeline_name,
                        run_status
                    )
                    VALUES (
                        'incremental_bronze_load',
                        'RUNNING'
                    )
                    RETURNING run_id
                """)
            )

            run_id = result.scalar_one()

            logger.info(
                "Bronze pipeline audit started. Run ID: %s",
                run_id
            )

            for filename, table_name in FILES.items():

                logger.info(
                    "Processing source file: %s",
                    filename
                )

                csv_path = DATA_DIR / filename
                watermark_name = f"bronze.{table_name}"

                if not csv_path.exists():
                    raise FileNotFoundError(
                        f"Source CSV not found: {csv_path}"
                    )

                # Read CSV source
                df = pd.read_csv(csv_path)

                logger.info(
                    "%s: Source contains %s records",
                    filename,
                    len(df)
                )

                # Get existing watermark
                watermark = conn.execute(
                    text("""
                        SELECT last_source_row_count
                        FROM audit.table_watermarks
                        WHERE table_name = :table_name
                    """),
                    {"table_name": watermark_name}
                ).scalar_one_or_none()

                if watermark is None:
                    raise ValueError(
                        f"Watermark not initialized: {watermark_name}"
                    )

                last_count = int(watermark)

                # Protect against source file replacement/truncation
                if len(df) < last_count:
                    raise ValueError(
                        f"{filename} has fewer rows than its watermark. "
                        "Append-only source assumption is broken."
                    )

                # Verify Bronze and watermark are synchronized
                bronze_count = conn.execute(
                    text(f"""
                        SELECT COUNT(*)
                        FROM bronze.{table_name}
                    """)
                ).scalar_one()

                if bronze_count != last_count:
                    raise ValueError(
                        f"{watermark_name}: Bronze count "
                        f"({bronze_count}) does not match watermark "
                        f"({last_count})."
                    )

                # Extract only newly appended rows
                new_rows = df.iloc[last_count:].copy()

                new_count = len(new_rows)
                records_read += new_count

                logger.info(
                    "%s: %s new records detected",
                    filename,
                    new_count
                )

                if new_count == 0:

                    logger.info(
                        "%s: No new records to load",
                        filename
                    )

                    load_summary.append(
                        (filename, 0, len(df))
                    )

                    continue

                # Create batch metadata
                batch_id = str(uuid.uuid4())
                ingested_at = pd.Timestamp.now(tz="UTC")

                new_rows["source_file"] = filename
                new_rows["ingested_at"] = ingested_at
                new_rows["batch_id"] = batch_id

                # Append new records into Bronze
                new_rows.to_sql(
                    name=table_name,
                    con=conn,
                    schema="bronze",
                    if_exists="append",
                    index=False,
                    chunksize=1000
                )

                records_inserted += new_count

                logger.info(
                    "%s: %s records inserted into Bronze",
                    filename,
                    new_count
                )

                # Update watermark only after successful insertion
                conn.execute(
                    text("""
                        UPDATE audit.table_watermarks
                        SET
                            last_successful_ingested_at = :ingested_at,
                            last_batch_id = :batch_id,
                            last_source_row_count = :source_row_count,
                            updated_at = CURRENT_TIMESTAMP
                        WHERE table_name = :table_name
                    """),
                    {
                        "ingested_at": ingested_at,
                        "batch_id": batch_id,
                        "source_row_count": len(df),
                        "table_name": watermark_name
                    }
                )

                logger.info(
                    "%s: Watermark updated to %s records",
                    watermark_name,
                    len(df)
                )

                load_summary.append(
                    (filename, new_count, len(df))
                )

            # Mark pipeline execution successful
            conn.execute(
                text("""
                    UPDATE audit.pipeline_runs
                    SET
                        end_time = CURRENT_TIMESTAMP,
                        run_status = 'SUCCESS',
                        records_read = :records_read,
                        records_inserted = :records_inserted
                    WHERE run_id = :run_id
                """),
                {
                    "records_read": records_read,
                    "records_inserted": records_inserted,
                    "run_id": run_id
                }
            )

        # Transaction committed successfully
        logger.info(
            "Bronze incremental loading completed successfully. "
            "Records read: %s, Records inserted: %s",
            records_read,
            records_inserted
        )

        print("\n========== INCREMENTAL LOAD SUMMARY ==========")

        for filename, inserted, total in load_summary:
            print(
                f"{filename}: {inserted} new rows inserted "
                f"(source total: {total})"
            )

        print("----------------------------------------------")
        print(f"New records read: {records_read}")
        print(f"New records inserted: {records_inserted}")
        print("Pipeline Status: SUCCESS")

    except Exception as error:

        # Failed transaction is rolled back.
        # Record the failure in a separate transaction.

        logger.exception("Bronze incremental loading failed")

        try:
            with engine.begin() as conn:

                conn.execute(
                    text("""
                        INSERT INTO audit.pipeline_runs (
                            pipeline_name,
                            end_time,
                            run_status,
                            records_read,
                            records_inserted,
                            error_message
                        )
                        VALUES (
                            'incremental_bronze_load',
                            CURRENT_TIMESTAMP,
                            'FAILED',
                            :records_read,
                            0,
                            :error_message
                        )
                    """),
                    {
                        "records_read": records_read,
                        "error_message": str(error)
                    }
                )

        except Exception as audit_error:

            logger.exception(
                "Could not save Bronze failure audit: %s",
                audit_error
            )

            print("Could not save failure audit:", audit_error)

        print("\nIncremental load failed:", error)
        raise

    finally:

        engine.dispose()

        logger.info(
            "Bronze database connection resources closed"
        )


if __name__ == "__main__":
    main()
