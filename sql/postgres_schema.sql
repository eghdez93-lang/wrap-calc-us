-- PostgreSQL schema mirror of the local SQLite database (`lib/data/database/app_database.dart`).
-- Designed for seamless future migration of WrapCalc US to a centralized PostgreSQL backend.

CREATE TABLE IF NOT EXISTS vehicles (
    id BIGSERIAL PRIMARY KEY,
    make TEXT NOT NULL,
    model TEXT NOT NULL,
    year_start INTEGER NOT NULL CHECK (year_start BETWEEN 1950 AND 2100),
    year_end INTEGER NOT NULL CHECK (year_end >= year_start AND year_end <= 2100),
    trim TEXT NOT NULL DEFAULT '',
    body_style TEXT NOT NULL CHECK (
        body_style IN (
            'sedan',
            'hatchback',
            'coupe',
            'convertible',
            'wagon',
            'compact_suv',
            'midsize_suv',
            'full_size_suv',
            'midsize_pickup',
            'full_size_pickup',
            'minivan',
            'cargo_van'
        )
    ),
    length_in NUMERIC(6, 2) NOT NULL CHECK (length_in > 0),
    width_in NUMERIC(6, 2) NOT NULL CHECK (width_in > 0),
    height_in NUMERIC(6, 2) NOT NULL CHECK (height_in > 0),
    wheelbase_in NUMERIC(6, 2) CHECK (wheelbase_in IS NULL OR wheelbase_in > 0),
    source TEXT NOT NULL DEFAULT 'seed' CHECK (
        source IN ('seed', 'nhtsa_estimated', 'manual', 'csv_import')
    ),
    notes TEXT,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT uq_vehicles_identity UNIQUE (make, model, year_start, year_end, trim)
);

CREATE INDEX IF NOT EXISTS idx_vehicles_make_model ON vehicles (make, model);
CREATE INDEX IF NOT EXISTS idx_vehicles_body_style ON vehicles (body_style);
CREATE INDEX IF NOT EXISTS idx_vehicles_years ON vehicles (year_start, year_end);
