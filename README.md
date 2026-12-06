# MetroEats dbt project (ALY 6600, Final Project Milestone 3)

Transforms the raw MetroEats tables in `METROEATS.PUBLIC` into a star schema in `METROEATS.DW`.

## Layers

| Layer | Folder | Materialized as | Models |
|---|---|---|---|
| Staging | `models/staging` | views (`DW_STAGING`) | `stg_orders`, `stg_customers`, `stg_restaurants`, `stg_menu_items`, `stg_drivers` |
| Intermediate | `models/intermediate` | views (`DW_INTERMEDIATE`) | `int_order_lines`, `int_orders` |
| Snapshot | `snapshots` | table (`DW_SNAPSHOTS`) | `snap_customers` (SCD Type 2, check strategy on `loyalty_tier`) |
| Marts | `models/marts` | tables (`DW`) | 7 dimensions, `fct_order_lines`, `fct_orders` |

Lineage: source -> staging -> intermediate -> marts, with `stg_customers -> snap_customers -> dim_customer`.

## Design decisions in the code

- **Grain:** `fct_order_lines` is one row per order line (`order_id` + `line_no`); `fct_orders` is one row per order and holds `tip`, which belongs to the whole order.
- **Missing values:** `discount` and `tip` stay NULL. Only `net_line_amount` treats a missing discount as 0.
- **Outliers:** the 62 quantity-99 lines are flagged with `is_quantity_outlier`, not deleted.
- **Customer history:** the first version of each customer starts on 1900-01-01, because 45.2% of orders are dated before `signup_date`. Orders are matched to the tier in force on the order date.
- **Restaurants 41 and 42** (look-alike duplicates, no orders) are left out of `dim_restaurant`.
- **LEFT JOINs in the facts**, so a failed lookup shows up as a failing test instead of a silently missing row.

## Run it

```
source ~/dbt-env/bin/activate
cd metroeats_dbt
dbt debug          # expect: All checks passed!
dbt snapshot       # builds snap_customers first
dbt run            # builds staging, intermediate and marts
dbt test           # runs all tests
dbt docs generate
dbt docs serve     # opens the DAG (lineage graph) in the browser
```

Expected counts after `dbt run`: `fct_order_lines` 5,011, `fct_orders` 2,600, `dim_customer` 200, `dim_restaurant` 40, `dim_item` 150, `dim_driver` 30, `dim_date` 731, `dim_time_of_day` 24, `dim_order_profile` 6.

## Tests

Column tests with annotations are in `models/staging/staging.yml` and `models/marts/marts.yml`.
Custom SQL tests are in `tests/`. Each annotation names the downstream report that would go wrong if the test failed.

## Files outside dbt

- `ddl/01_metroeats_star_schema_ddl.sql`: CREATE TABLE statements for the 9 mart tables (dbt replaces them with the same names).
- `snapshot_demo.sql`: shows the SCD Type 2 history by changing one customer's tier.
- `profiles.yml.template`: connection template. The real `profiles.yml` lives in `~/.dbt/` and is never committed.
