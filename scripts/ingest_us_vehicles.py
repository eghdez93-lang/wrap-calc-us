#!/usr/bin/env python3
"""
WrapCalc US — Vehicle Dimensions Ingestion Pipeline
===================================================
Builds and synchronizes US-market vehicle dimension catalogs into:
  1. CSV (compatible with WrapCalc US in-app CSV importer)
  2. SQLite database (matching lib/data/database/app_database.dart)
  3. PostgreSQL UPSERT SQL script (matching sql/postgres_schema.sql)
  4. Bundled Flutter seed JSON (assets/data/us_vehicles_seed.json)

Zero third-party dependencies (Python 3.10+ standard library only).

Examples:
  # Generate PostgreSQL seed SQL & CSV from the curated US seed catalog
  python3 scripts/ingest_us_vehicles.py \\
    --source seed \\
    --out-csv build/us_vehicles.csv \\
    --out-sqlite build/wrap_calc_us.db \\
    --out-postgres-sql sql/seed_postgres.sql

  # Fetch live US models from NHTSA vPIC API and enrich with known dimensions
  python3 scripts/ingest_us_vehicles.py \\
    --source nhtsa \\
    --makes Toyota,Ford,Honda,Tesla,Chevrolet \\
    --years 2023-2026 \\
    --out-csv build/nhtsa_enriched.csv \\
    --out-postgres-sql build/nhtsa_postgres.sql

  # Import & normalize an external CSV (supports inches OR millimeters)
  python3 scripts/ingest_us_vehicles.py \\
    --source csv \\
    --input external_us_specs.csv \\
    --out-sqlite build/wrap_calc_us.db
"""

from __future__ import annotations

import argparse
import csv
import dataclasses
import datetime as dt
import json
import pathlib
import sqlite3
import sys
import urllib.error
import urllib.parse
import urllib.request
from typing import Any

MM_PER_INCH = 25.4

BODY_STYLE_DEFAULTS: dict[str, tuple[float, float, float]] = {
    "sedan": (190.0, 72.5, 57.0),
    "hatchback": (175.0, 71.0, 57.5),
    "coupe": (185.0, 74.5, 53.5),
    "convertible": (178.0, 72.0, 52.0),
    "wagon": (192.0, 73.5, 59.5),
    "compact_suv": (183.0, 73.0, 66.0),
    "midsize_suv": (196.0, 77.5, 69.5),
    "full_size_suv": (212.0, 81.0, 76.0),
    "midsize_pickup": (213.0, 75.5, 72.0),
    "full_size_pickup": (232.0, 80.5, 77.5),
    "minivan": (204.0, 79.0, 69.5),
    "cargo_van": (235.0, 81.0, 99.0),
}

CSV_HEADERS = [
    "make",
    "model",
    "year_start",
    "year_end",
    "trim",
    "body_style",
    "length_in",
    "width_in",
    "height_in",
    "wheelbase_in",
    "notes",
]


@dataclasses.dataclass
class VehicleRecord:
    make: str
    model: str
    year_start: int
    year_end: int
    trim: str
    body_style: str
    length_in: float
    width_in: float
    height_in: float
    wheelbase_in: float | None = None
    source: str = "seed"
    notes: str | None = None

    @property
    def identity_key(self) -> tuple[str, str, int, int, str]:
        return (
            self.make.strip().lower(),
            self.model.strip().lower(),
            self.year_start,
            self.year_end,
            self.trim.strip().lower(),
        )


def normalize_body_style(raw: str, model_name: str = "") -> str:
    code = (raw or "").strip().lower().replace(" ", "_")
    if code in BODY_STYLE_DEFAULTS:
        return code

    text = f"{raw} {model_name}".lower()
    if any(k in text for k in ("cargo van", "transit", "sprinter", "promaster", "express")):
        return "cargo_van"
    if any(k in text for k in ("minivan", "odyssey", "sienna", "pacifica", "carnival")):
        return "minivan"
    if any(k in text for k in ("f-150", "f-250", "f-350", "silverado", "sierra", "tundra", "cybertruck", "1500", "2500")):
        return "full_size_pickup"
    if any(k in text for k in ("tacoma", "ranger", "colorado", "canyon", "frontier", "maverick", "gladiator", "ridgeline")):
        return "midsize_pickup"
    if "pickup" in text or "truck" in text:
        return "full_size_pickup"
    if any(k in text for k in ("tahoe", "suburban", "yukon", "escalade", "expedition", "sequoia", "wagoneer")):
        return "full_size_suv"
    if any(k in text for k in ("convertible", "roadster", "cabriolet", "miata")):
        return "convertible"
    if any(k in text for k in ("coupe", "mustang", "camaro", "corvette", "911", "supra")):
        return "coupe"
    if any(k in text for k in ("hatchback", "liftback", "gti", "prius", "cooper")):
        return "hatchback"
    if "wagon" in text or "outback" in text:
        return "wagon"
    if any(k in text for k in ("suv", "sport utility", "mpv", "crossover", "rav4", "cr-v", "explorer", "highlander", "pilot", "wrangler", "bronco", "model y", "model x")):
        return "midsize_suv"
    return "sedan"


def title_case_make(name: str) -> str:
    clean = name.strip()
    if len(clean) <= 3:
        return clean
    if clean.isupper():
        return " ".join(w.capitalize() for w in clean.split())
    return clean


def load_seed_json(path: pathlib.Path) -> list[VehicleRecord]:
    raw_items: list[dict[str, Any]] = json.loads(path.read_text(encoding="utf-8"))
    records: list[VehicleRecord] = []
    for item in raw_items:
        records.append(
            VehicleRecord(
                make=str(item["make"]).strip(),
                model=str(item["model"]).strip(),
                year_start=int(item["year_start"]),
                year_end=int(item["year_end"]),
                trim=str(item.get("trim", "")).strip(),
                body_style=normalize_body_style(str(item["body_style"]), str(item["model"])),
                length_in=round(float(item["length_in"]), 2),
                width_in=round(float(item["width_in"]), 2),
                height_in=round(float(item["height_in"]), 2),
                wheelbase_in=(
                    round(float(item["wheelbase_in"]), 2)
                    if item.get("wheelbase_in") is not None
                    else None
                ),
                source=str(item.get("source", "seed")),
                notes=item.get("notes"),
            )
        )
    return records


def _parse_dim_in(row: dict[str, str], in_key: str, mm_key: str) -> float | None:
    raw_in = (row.get(in_key) or "").strip()
    if raw_in:
        return float(raw_in.replace(",", "."))
    raw_mm = (row.get(mm_key) or "").strip()
    if raw_mm:
        return float(raw_mm.replace(",", ".")) / MM_PER_INCH
    return None


def load_external_csv(path: pathlib.Path) -> list[VehicleRecord]:
    records: list[VehicleRecord] = []
    with path.open("r", encoding="utf-8-sig", newline="") as fh:
        reader = csv.DictReader(fh)
        for idx, raw_row in enumerate(reader, start=2):
            row = {
                (k or "").strip().lower().replace(" ", "_"): (v or "").strip()
                for k, v in raw_row.items()
            }
            make = row.get("make", "")
            model = row.get("model", "")
            if not make or not model:
                print(f"[warn] skipping CSV row {idx}: missing make/model", file=sys.stderr)
                continue

            year_start = int(row.get("year_start") or row.get("year") or dt.date.today().year)
            year_end = int(row.get("year_end") or year_start)
            if year_end < year_start:
                year_end = year_start

            body_style = normalize_body_style(row.get("body_style", ""), model)
            length_in = _parse_dim_in(row, "length_in", "length_mm")
            width_in = _parse_dim_in(row, "width_in", "width_mm")
            height_in = _parse_dim_in(row, "height_in", "height_mm")
            if not length_in or not width_in or not height_in or min(length_in, width_in, height_in) <= 0:
                print(f"[warn] skipping CSV row {idx} ({make} {model}): invalid dimensions", file=sys.stderr)
                continue

            wheelbase_in = _parse_dim_in(row, "wheelbase_in", "wheelbase_mm")
            records.append(
                VehicleRecord(
                    make=title_case_make(make),
                    model=model,
                    year_start=year_start,
                    year_end=year_end,
                    trim=row.get("trim", ""),
                    body_style=body_style,
                    length_in=round(length_in, 2),
                    width_in=round(width_in, 2),
                    height_in=round(height_in, 2),
                    wheelbase_in=round(wheelbase_in, 2) if wheelbase_in else None,
                    source="csv_import",
                    notes=row.get("notes") or None,
                )
            )
    return records


def parse_year_range(spec: str) -> list[int]:
    if "-" in spec:
        start_s, end_s = spec.split("-", 1)
        start, end = int(start_s), int(end_s)
        return list(range(min(start, end), max(start, end) + 1))
    return [int(y.strip()) for y in spec.split(",") if y.strip()]


def fetch_nhtsa_models(
    makes: list[str],
    years: list[int],
    reference_records: list[VehicleRecord],
) -> list[VehicleRecord]:
    """Queries live US NHTSA vPIC API and enriches matches with known OEM dimensions."""
    ref_lookup: dict[tuple[str, str], VehicleRecord] = {
        (r.make.lower(), r.model.lower()): r for r in reference_records
    }

    # Aggregate years per (make, model) so consecutive years merge cleanly.
    grouped_years: dict[tuple[str, str], set[int]] = {}
    canonical_names: dict[tuple[str, str], tuple[str, str]] = {}

    for make in makes:
        for year in years:
            encoded = urllib.parse.quote(make.strip())
            url = (
                "https://vpic.nhtsa.dot.gov/api/vehicles/"
                f"GetModelsForMakeYear/make/{encoded}/modelyear/{year}?format=json"
            )
            try:
                req = urllib.request.Request(url, headers={"Accept": "application/json"})
                with urllib.request.urlopen(req, timeout=15) as resp:
                    payload = json.loads(resp.read().decode("utf-8"))
            except (urllib.error.URLError, TimeoutError) as exc:
                print(f"[warn] NHTSA request failed for {make} {year}: {exc}", file=sys.stderr)
                continue

            for item in payload.get("Results", []):
                m_name = title_case_make(str(item.get("Make_Name") or make))
                model_name = str(item.get("Model_Name") or "").strip()
                if not model_name:
                    continue
                key = (m_name.lower(), model_name.lower())
                grouped_years.setdefault(key, set()).add(year)
                canonical_names[key] = (m_name, model_name)

    results: list[VehicleRecord] = []
    for key, yrs in sorted(grouped_years.items()):
        m_name, model_name = canonical_names[key]
        year_start, year_end = min(yrs), max(yrs)
        ref = ref_lookup.get(key)
        if ref is not None:
            results.append(
                VehicleRecord(
                    make=ref.make,
                    model=ref.model,
                    year_start=min(year_start, ref.year_start),
                    year_end=max(year_end, ref.year_end),
                    trim=ref.trim,
                    body_style=ref.body_style,
                    length_in=ref.length_in,
                    width_in=ref.width_in,
                    height_in=ref.height_in,
                    wheelbase_in=ref.wheelbase_in,
                    source="seed",
                    notes=ref.notes,
                )
            )
        else:
            style = normalize_body_style("", model_name)
            l_in, w_in, h_in = BODY_STYLE_DEFAULTS[style]
            results.append(
                VehicleRecord(
                    make=m_name,
                    model=model_name,
                    year_start=year_start,
                    year_end=year_end,
                    trim="",
                    body_style=style,
                    length_in=l_in,
                    width_in=w_in,
                    height_in=h_in,
                    wheelbase_in=None,
                    source="nhtsa_estimated",
                    notes="Dimensiones promedio de carroceria (NHTSA vPIC).",
                )
            )
    return results


def dedupe_records(records: list[VehicleRecord]) -> list[VehicleRecord]:
    by_key: dict[tuple[str, str, int, int, str], VehicleRecord] = {}
    for rec in records:
        by_key[rec.identity_key] = rec
    return sorted(by_key.values(), key=lambda r: (r.make.lower(), r.model.lower(), -r.year_end))


def write_csv(records: list[VehicleRecord], path: pathlib.Path) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("w", encoding="utf-8", newline="") as fh:
        writer = csv.writer(fh)
        writer.writerow(CSV_HEADERS)
        for r in records:
            writer.writerow(
                [
                    r.make,
                    r.model,
                    r.year_start,
                    r.year_end,
                    r.trim,
                    r.body_style,
                    f"{r.length_in:.1f}",
                    f"{r.width_in:.1f}",
                    f"{r.height_in:.1f}",
                    "" if r.wheelbase_in is None else f"{r.wheelbase_in:.1f}",
                    r.notes or "",
                ]
            )


def write_sqlite(records: list[VehicleRecord], path: pathlib.Path) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    conn = sqlite3.connect(path)
    try:
        conn.executescript(
            """
            CREATE TABLE IF NOT EXISTS vehicles (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              make TEXT NOT NULL,
              model TEXT NOT NULL,
              year_start INTEGER NOT NULL,
              year_end INTEGER NOT NULL,
              trim TEXT NOT NULL DEFAULT '',
              body_style TEXT NOT NULL,
              length_in REAL NOT NULL,
              width_in REAL NOT NULL,
              height_in REAL NOT NULL,
              wheelbase_in REAL,
              source TEXT NOT NULL DEFAULT 'seed',
              notes TEXT,
              updated_at TEXT NOT NULL,
              UNIQUE(make, model, year_start, year_end, trim)
            );
            CREATE INDEX IF NOT EXISTS idx_vehicles_make_model
              ON vehicles (make COLLATE NOCASE, model COLLATE NOCASE);
            CREATE INDEX IF NOT EXISTS idx_vehicles_body_style
              ON vehicles (body_style);
            """
        )
        now_iso = dt.datetime.now(dt.timezone.utc).isoformat()
        with conn:
            conn.executemany(
                """
                INSERT INTO vehicles (
                  make, model, year_start, year_end, trim, body_style,
                  length_in, width_in, height_in, wheelbase_in, source, notes, updated_at
                ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                ON CONFLICT(make, model, year_start, year_end, trim) DO UPDATE SET
                  body_style = excluded.body_style,
                  length_in = excluded.length_in,
                  width_in = excluded.width_in,
                  height_in = excluded.height_in,
                  wheelbase_in = excluded.wheelbase_in,
                  source = excluded.source,
                  notes = excluded.notes,
                  updated_at = excluded.updated_at
                """,
                [
                    (
                        r.make,
                        r.model,
                        r.year_start,
                        r.year_end,
                        r.trim,
                        r.body_style,
                        r.length_in,
                        r.width_in,
                        r.height_in,
                        r.wheelbase_in,
                        r.source,
                        r.notes,
                        now_iso,
                    )
                    for r in records
                ],
            )
    finally:
        conn.close()


def _pg_str(val: str | None) -> str:
    if val is None:
        return "NULL"
    return "'" + val.replace("'", "''") + "'"


def write_postgres_sql(records: list[VehicleRecord], path: pathlib.Path) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    lines = [
        "-- Auto-generated by scripts/ingest_us_vehicles.py",
        f"-- Total vehicles: {len(records)}",
        "BEGIN;",
        "",
    ]
    for r in records:
        wb = "NULL" if r.wheelbase_in is None else f"{r.wheelbase_in:.2f}"
        lines.append(
            "INSERT INTO vehicles "
            "(make, model, year_start, year_end, trim, body_style, "
            "length_in, width_in, height_in, wheelbase_in, source, notes) VALUES "
            f"({_pg_str(r.make)}, {_pg_str(r.model)}, {r.year_start}, {r.year_end}, "
            f"{_pg_str(r.trim)}, {_pg_str(r.body_style)}, "
            f"{r.length_in:.2f}, {r.width_in:.2f}, {r.height_in:.2f}, {wb}, "
            f"{_pg_str(r.source)}, {_pg_str(r.notes)}) "
            "ON CONFLICT (make, model, year_start, year_end, trim) DO UPDATE SET "
            "body_style = EXCLUDED.body_style, length_in = EXCLUDED.length_in, "
            "width_in = EXCLUDED.width_in, height_in = EXCLUDED.height_in, "
            "wheelbase_in = EXCLUDED.wheelbase_in, source = EXCLUDED.source, "
            "notes = EXCLUDED.notes, updated_at = NOW();"
        )
    lines.extend(["", "COMMIT;", ""])
    path.write_text("\n".join(lines), encoding="utf-8")


def write_json(records: list[VehicleRecord], path: pathlib.Path) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    payload = [
        {
            "make": r.make,
            "model": r.model,
            "year_start": r.year_start,
            "year_end": r.year_end,
            "trim": r.trim,
            "body_style": r.body_style,
            "length_in": r.length_in,
            "width_in": r.width_in,
            "height_in": r.height_in,
            **({"wheelbase_in": r.wheelbase_in} if r.wheelbase_in is not None else {}),
            **({"notes": r.notes} if r.notes else {}),
        }
        for r in records
    ]
    path.write_text(json.dumps(payload, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="WrapCalc US vehicle ingestion pipeline")
    parser.add_argument(
        "--source",
        choices=["seed", "csv", "nhtsa"],
        default="seed",
        help="Input source type",
    )
    parser.add_argument(
        "--seed-file",
        type=pathlib.Path,
        default=pathlib.Path("assets/data/us_vehicles_seed.json"),
        help="Path to base US seed JSON",
    )
    parser.add_argument("--input", type=pathlib.Path, help="Input CSV path when --source csv")
    parser.add_argument(
        "--makes",
        default="Toyota,Honda,Ford,Chevrolet,Tesla",
        help="Comma-separated makes when --source nhtsa",
    )
    parser.add_argument(
        "--years",
        default="2024-2026",
        help="Year or year range (e.g. 2022-2026) when --source nhtsa",
    )
    parser.add_argument("--out-csv", type=pathlib.Path, help="Output CSV file path")
    parser.add_argument("--out-sqlite", type=pathlib.Path, help="Output SQLite DB path")
    parser.add_argument("--out-postgres-sql", type=pathlib.Path, help="Output PostgreSQL SQL path")
    parser.add_argument("--out-json", type=pathlib.Path, help="Output JSON file path")

    args = parser.parse_args(argv)

    reference = load_seed_json(args.seed_file) if args.seed_file.exists() else []

    if args.source == "seed":
        records = reference
    elif args.source == "csv":
        if not args.input:
            parser.error("--input is required when --source csv")
        records = load_external_csv(args.input)
    else:
        makes = [m.strip() for m in args.makes.split(",") if m.strip()]
        years = parse_year_range(args.years)
        records = fetch_nhtsa_models(makes, years, reference)

    records = dedupe_records(records)
    print(f"Prepared {len(records)} unique US vehicle records.")

    if args.out_csv:
        write_csv(records, args.out_csv)
        print(f"Wrote CSV -> {args.out_csv}")
    if args.out_sqlite:
        write_sqlite(records, args.out_sqlite)
        print(f"Wrote SQLite -> {args.out_sqlite}")
    if args.out_postgres_sql:
        write_postgres_sql(records, args.out_postgres_sql)
        print(f"Wrote PostgreSQL SQL -> {args.out_postgres_sql}")
    if args.out_json:
        write_json(records, args.out_json)
        print(f"Wrote JSON -> {args.out_json}")

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
