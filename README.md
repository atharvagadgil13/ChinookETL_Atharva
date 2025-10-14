# ChinookETL_Atharva
ETL pipeline project using Snowflake and Azure Data Factory for the Chinook database.
# Chinook ETL Project with Snowflake and Azure Data Factory

## Project Overview
This project replicates the ETL pipeline for the Chinook dataset using:
- **Snowflake** for data warehouse
- **Azure Data Factory (ADF)** for orchestration
- **SQL Scripts** to create schemas, dimensions, and fact tables

## Steps
1. Created `DW` and `STAGE` schemas in Snowflake
2. Populated `DATE_DIM` and `TIME_DIM`
3. Built ADF pipelines to copy data from SQL Server → Snowflake
4. Implemented hashing logic in ADF dataflow using `sha2(256, … )` for change detection in `CUSTOMER_DIM`
5. Used `MERGE` statements for incremental loads

## Deliverables
- **SQL Scripts**: [sql_scripts/](./sql_scripts)
- **ADF Screenshots**: [screenshots/](./screenshots)
- **Hash Logic in Dataflow**: Implemented via SHA-256 on concatenated customer fields

## Author
Atharva Gadgil
