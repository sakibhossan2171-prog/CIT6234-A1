# CIT6234 Advanced Database - Assignment 1

Data warehouse (openGauss column-store), ETL, advanced SQL, storage benchmark and a vector DB / RAG pipeline.

## Datasets
- Tasks 1-5: Kaggle "IMDb Movies by Year (1920-2026)" (raedaddala). Only 1990-2026 is loaded (37,000 movies).
- Task 6: Hugging Face UDA NQ (orgrctera/uda_nq_qa).
- The raw CSV files are NOT stored in this repo (too large). Download them from the links above.

## Repo layout
```
sql/member1/          Task 2 (star schema, dim_date) and Task 3 (ETL) scripts
sql/member2/          Task 4 and 5 scripts
rag/                  Task 6 scripts
screenshots/member1/  execution screenshots for Task 2 and 3
report/               final report and contribution statements
```

## Member 1 - run order (Docker container og7e, database imdb_dw)
1. `task2_ddl_imdb.sql`        star schema (column-store) + dim_date with US federal holidays
2. `task3_1_staging.sql`       staging table, error log, load 37 CSV files
3. `task3_2_dq_simulation.sql` insert 2 simulated bad rows
4. `task3_3_etl.sql`           clean, dimensions, fact load, error logging
5. `task3_4_dq_proof.sql`      proof that the issues were fixed or rejected
6. `task3_cleanup.sql`         remove test rows, then run step 4 again for the final load
7. `task3_5_verify.sql`        row counts, orphan check, date range, holiday comparison

Copy the CSV folder to `/tmp/imdb` inside the container and the SQL files to `/tmp`, then run each file with
`docker exec og7e su - omm -c "gsql -d imdb_dw -f /tmp/<file>.sql"`.

## Expected results (final load)
| Check | Result |
|---|---|
| Staging / fact / rejected | 37000 / 37000 / 0 |
| Holiday rows in dim_date | 376 (Q1 111, Q2 43, Q3 74, Q4 148) |
| Fixed by ETL | 2148 partial dates + 30 out-of-range dates |
| Orphans in all 4 dimensions | 0 |
| Releases per day | holiday 0.995, normal weekday 1.919, weekend 0.331 |

## Notes
- openGauss in Oracle-style mode treats an empty string as NULL, so ETL filters use `IS NOT NULL` / `length()` instead of `<> ''`.
