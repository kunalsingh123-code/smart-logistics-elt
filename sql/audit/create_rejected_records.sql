CREATE TABLE IF NOT EXISTS audit.rejected_records (
    reject_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    source_table VARCHAR(100) NOT NULL,
    record_id VARCHAR(100),

    rejection_reason TEXT NOT NULL,
    raw_record JSONB NOT NULL,

    batch_id TEXT,
    rejected_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX IF NOT EXISTS idx_rejected_source
ON audit.rejected_records(source_table);

CREATE INDEX IF NOT EXISTS idx_rejected_batch
ON audit.rejected_records(batch_id);