# Azure Synapse Analytics Pipeline — REST API Ingestion & NYC Taxi Delta Lake

Two complementary Azure Synapse Analytics pipelines: a **metadata-driven REST API ingestion framework** that loads JSONPlaceholder data into Azure SQL Database, and a **NYC Yellow Taxi Delta Lake pipeline** that lands trip data in Databricks, exposes it through Synapse Serverless SQL, and reports on it in Power BI.

![Architecture](architecture.png)

## Overview

| | |
|---|---|
| **Part 1 source** | JSONPlaceholder REST API — posts, comments, users, albums, todos |
| **Part 1 sink** | Azure SQL Database (`db-project3`) — 5 Gold tables |
| **Part 2 source** | NYC TLC Yellow Taxi Parquet files (Jan–Apr) |
| **Part 2 sink** | Delta Lake → Synapse Serverless SQL views → Power BI |
| **Workspace** | `synapse-project3` (Canada Central) |
| **Storage** | ADLS Gen2 — raw container (`rest_api/`, `yellow_taxi/`) |

## Part 1 — Metadata-Driven REST API Ingestion

The pipeline `PL_REST_API_Ingestion` iterates over a **hardcoded JSON array of endpoint configs** (`RelativeURL`, `TargetFile`, `TargetTable`) inside a single `ForEach` activity, so adding a new API endpoint only means adding one line to the array — no new pipeline activities required.

For each endpoint:
1. **Copy Activity** pulls JSON from the REST linked service and lands it in ADLS Gen2 (`raw/rest_api/<endpoint>/<file>.json`).
2. **Data Flow `DF_REST_To_SQL`** (parameterised by `target_file` / `target_table`) reads the JSON inline, auto-maps columns, and truncate-loads it into the matching Azure SQL table.

All 10 activities (5 Copy + 5 Data Flow) run end-to-end with no manual steps; row counts were verified against the source API (100 posts, 500 comments, 10 users, 100 albums, 200 todos — all matched).

## Part 2 — NYC Yellow Taxi Delta Lake Pipeline

1. Four months of Yellow Taxi Parquet files are staged in ADLS Gen2 under a `year/month` folder hierarchy.
2. Databricks (`01_connectivity` → Service Principal OAuth via Key Vault, `02_yellow_taxi_delta`) reads all four files, derives `trip_year`/`trip_month` partition columns from the pickup timestamp, filters out out-of-range records found during validation (some rows belonged to 2001/2008/2009/May 2026), and writes an **external Delta table** partitioned by year and month directly to ADLS Gen2.
3. Synapse Serverless SQL creates an external data source and a view over the Delta table using `OPENROWSET(... FORMAT = DELTA)`, so the data is queryable with zero data movement.
4. **Power BI** connects to the Serverless SQL view to power a dashboard with KPI cards (total trips, revenue, average fare/distance, tip %), monthly trip/revenue trends, a pickup-hour distribution chart, and a payment-type breakdown — with Month and Payment Type slicers.

## Repository Structure

```
├── architecture.png            # Full architecture: Part 1 (REST) + Part 2 (Taxi Delta Lake)
├── synapse/PL_REST_API_Ingestion/   # Exported Synapse pipeline, data flow, datasets, linked services
├── notebooks/                  # Databricks notebooks: connectivity + Parquet-to-Delta conversion
├── docs/documentation.pdf      # Full write-up: setup, SQL scripts, lessons learned
└── screenshots/                # Synapse Studio, pipeline runs, Delta validation, Power BI dashboard
```

## Key Engineering Decisions

- **Reusable, parameter-driven pipeline**: one pipeline + one Data Flow handle all five REST endpoints; scaling to a sixth endpoint is a config change, not new pipeline development.
- **External (not managed) Delta tables**: writing Delta directly to ADLS Gen2 rather than Unity Catalog managed storage, so Synapse Serverless SQL can query the files in place.
- **Validated, don't assume**: out-of-range dates and partition-column choice were caught by inspecting the data rather than trusting the source description — see `documentation.pdf` for the full lessons-learned log, including RBAC propagation delays and `item()` scoping inside `ForEach`.

## Tech Stack

Azure Synapse Analytics · Azure Data Lake Storage Gen2 · Azure SQL Database · Azure Databricks · PySpark · Delta Lake · Synapse Serverless SQL Pool · Power BI

---
**Author:** Shrey Parmar
