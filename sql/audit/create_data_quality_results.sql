-- ==========================================
-- AUDIT: DATA QUALITY RESULTS
-- ==========================================

CREATE TABLE IF NOT EXISTS audit.data_quality_results (

    quality_result_id BIGINT
        GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    run_id BIGINT NOT NULL
        REFERENCES audit.pipeline_runs(run_id),

    data_layer VARCHAR(20) NOT NULL,

    table_name VARCHAR(100) NOT NULL,

    check_name VARCHAR(150) NOT NULL,

    records_checked BIGINT NOT NULL DEFAULT 0,

    failed_records BIGINT NOT NULL DEFAULT 0,

    check_status VARCHAR(10) NOT NULL,

    details TEXT,

    checked_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT chk_quality_layer
        CHECK (data_layer IN ('BRONZE', 'SILVER', 'GOLD')),

    CONSTRAINT chk_quality_status
        CHECK (check_status IN ('PASS', 'FAIL')),

    CONSTRAINT chk_quality_counts
        CHECK (
            records_checked >= 0
            AND failed_records >= 0
            AND failed_records <= records_checked
        ),

    CONSTRAINT uq_quality_run
        UNIQUE (run_id, table_name, check_name)
);