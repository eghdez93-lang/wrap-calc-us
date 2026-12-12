# WrapCalc US

Aplicación móvil **Flutter** para calcular la superficie exterior y la cantidad de material de vinilo (wrapping / PPF) necesaria para vehículos comercializados en Estados Unidos, con base de datos local **SQLite**, migración lista a **PostgreSQL**, consulta en vivo al catálogo oficial **NHTSA vPIC**, estimador de costos y presupuestos en **PDF / WhatsApp**.

## Características principales

- **Catálogo USA pre-cargado (SQLite)**: 147 modelos populares de 27 marcas vendidas en EE. UU. con dimensiones OEM reales (`length_in`, `width_in`, `height_in`, `wheelbase_in`).
- **Integración oficial NHTSA vPIC**: búsqueda en vivo por **Marca + Año** y decodificación de **VIN de 17 caracteres** (`vpic.nhtsa.dot.gov`) para agregar cualquier modelo del mercado estadounidense.
- **Carga manual e importación/exportación CSV**: soporte RFC-4180 para columnas en pulgadas (`length_in`) o milímetros (`length_mm`).
- **Calculador de wrapping completo y parcial**:
  - Estimación geométrica por tipo de carrocería y 10 zonas/paneles individuales con mapa visual superior en tiempo real.
  - Presets rápidos (`Wrap completo`, `Sin techo`, `Frente`, `Capó + Techo`) + opción de marcos de puertas (`+12%`).
  - Ancho de rollo (`48"`, `54"`, `60"` / `1.22 m`, `1.37 m`, `1.52 m`), margen de desperdicio (`5%–35%`) y equivalencia en rollos estándar (`75 ft / 22.86 m`).
  - Cambio instantáneo entre **Imperial (`in / ft / sq ft`)** y **Métrico (`mm / m / m²`)**.
- **Estimador de costos y presupuestos PDF / WhatsApp**:
  - Tipos de vinilo (`Gloss`, `Matte`, `Satin`, `Color-Shift`, `Chrome`, `PPF`) con precios editables, sugerencia automática de mano de obra, insumos e impuestos.
  - Generación de presupuesto en **PDF** listo para cliente y envío/copia formateada para **WhatsApp** (`wa.me`).
- **Pipeline de ingesta de datos (`scripts/ingest_us_vehicles.py`)**:
  - Script en Python (sin dependencias externas) para poblar CSV, SQLite y scripts SQL de **PostgreSQL** (`sql/postgres_schema.sql` + `sql/seed_postgres.sql`) desde el catálogo semilla, CSV externos o la API oficial NHTSA.

## Cómo ejecutar la app

```bash
flutter pub get
flutter run
```

## Cómo ejecutar tests y análisis estático

```bash
dart analyze --fatal-infos
flutter test
```

## Pipeline de ingesta de vehículos USA (CSV / SQLite / PostgreSQL)

```bash
# Generar CSV, SQLite y SQL para PostgreSQL desde el catálogo semilla
python3 scripts/ingest_us_vehicles.py \
  --source seed \
  --out-csv build/us_vehicles.csv \
  --out-sqlite build/wrap_calc_us.db \
  --out-postgres-sql sql/seed_postgres.sql

# Consultar NHTSA vPIC en vivo y enriquecer con medidas conocidas
python3 scripts/ingest_us_vehicles.py \
  --source nhtsa \
  --makes Toyota,Honda,Ford,Chevrolet,Tesla \
  --years 2023-2026 \
  --out-csv build/nhtsa_enriched.csv
```

## Estructura del proyecto

```text
lib/
├── data/
│   ├── database/       # SQLite (AppDatabase)
│   ├── repositories/   # VehicleRepository
│   └── services/       # NHTSA API, CSV import/export, PDF & WhatsApp export
├── domain/
│   ├── models/         # Vehicle, BodyStyle, WrapPanel, UnitSystem, VinylType, Quotes
│   └── use_cases/      # CalculateWrapMaterial, CalculateWrapQuote
└── ui/
    ├── core/           # Tema Material 3 y widgets compartidos
    └── features/
        ├── catalog/    # Catálogo USA, NHTSA lookup, CRUD manual y CSV
        └── calculator/ # Calculador, blueprint visual y presupuestos PDF/WhatsApp
scripts/
└── ingest_us_vehicles.py
sql/
├── postgres_schema.sql
└── seed_postgres.sql
```
