# EPAM Data Analytics Engineering Training (2026)

My work from EPAM's Data Analytics Engineering program: relational database design, analytical SQL, dimensional modeling and Python.

## Highlights

| Project | What it shows |
|---|---|
| [Real estate agency database](sql/real_estate) | 12-table normalized schema with constraints, PL/pgSQL functions for safe updates and inserts, an analytical view and a read-only role |
| [Hotel booking database](sql/hotel_booking) | 13-table schema with foreign keys and check constraints, plus documentation |
| [Sales star schema](data_warehouse) | Dimensional model for a B2B and B2C hardware distributor, with an SCD Type 2 product dimension and a date dimension load |
| [Inverted index CLI](Python-Course/Final_Task) | Python command-line tool that indexes a Wikipedia sample and answers multi-word queries, with tests |

### Real estate agency: logical model

![Logical model](sql/real_estate/logical_model.png)

### Sales star schema

![Star schema](data_warehouse/star_schema.png)

## SQL exercises

| File | Topics |
|---|---|
| [window_functions.sql](sql/exercises/window_functions.sql) | Rankings and shares of sales with window functions and CTEs |
| [window_frames.sql](sql/exercises/window_frames.sql) | `ROWS`, `RANGE` and `GROUPS` frames, year-over-year comparison |
| [views_and_functions.sql](sql/exercises/views_and_functions.sql) | Views and PL/pgSQL functions |
| [dcl_row_level_security.sql](sql/exercises/dcl_row_level_security.sql) | Roles, privileges and row-level security |
| [dml_transactions.sql](sql/exercises/dml_transactions.sql) | Repeatable inserts and updates in transactions |
| [dml_delete_vs_truncate.sql](sql/exercises/dml_delete_vs_truncate.sql) | Storage effect of `DELETE`, `VACUUM FULL` and `TRUNCATE` |
| [select.sql](sql/exercises/select.sql) | Joins, subqueries and CTEs |

The exercises use the `dvd_rental` and `sh` (Sales History) sample databases.

## Run the inverted index

```bash
cd Python-Course/Final_Task
```

```bash
python final_task.py build --dataset wikipedia_sample --output inverted.index
```

```bash
python final_task.py query --index inverted.index --query python code
```

## See also

[Gas Station Sales Data Warehouse](https://github.com/KacperProfic/EPAM_project): an end-to-end PostgreSQL warehouse with incremental ETL, SCD Type 2 and partitioning.
