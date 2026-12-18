# MetroEats data warehouse (ALY 6600, Final Project)

This project turns the raw MetroEats food-delivery data into a Kimball star schema in Snowflake with dbt, and presents it in a Tableau dashboard.

- **Raw data:** `METROEATS.PUBLIC`
- **Star schema:** `METROEATS.DW`
- **Dashboard:** Tableau Public, built on the star schema (see [Dashboard](#dashboard))

## Data sources

Five CSV files, loaded into `METROEATS.PUBLIC` as tables (dbt only reads them):

| Table | Rows | Notes |
|---|---|---|
| `ORDERS` | 5,011 | One row per order line; 2,600 distinct orders |
| `CUSTOMERS` | 200 | One row per customer |
| `RESTAURANTS` | 42 | IDs 41 and 42 are look-alike duplicates with no orders |
| `MENU_ITEMS` | 150 | One row per menu item |
| `DRIVERS` | 30 | One row per driver |

The order data runs from January 2024 to February 2025.

## Dimensional model

| Table | Type | Grain / content | Rows |
|---|---|---|---|
| `fct_order_lines` | Fact | One row per order line (`order_id` + `line_no`) | 5,011 |
| `fct_orders` | Fact | One row per order; holds `tip`, which belongs to the whole order | 2,600 |
| `dim_customer` | Dimension (SCD Type 2) | One row per customer version | 200 (201 after the SCD demo) |
| `dim_restaurant` | Dimension | One row per restaurant | 40 |
| `dim_item` | Dimension | One row per menu item | 150 |
| `dim_driver` | Dimension | One row per driver | 30 |
| `dim_date` | Dimension | One row per day | 731 |
| `dim_time_of_day` | Dimension | One row per hour | 24 |
| `dim_order_profile` | Junk dimension | Order status and payment type combinations | 6 |

Facts join to dimensions on surrogate keys ending in `_key`.

### Design decisions

- **Two facts:** order lines carry item amounts; `tip` lives only in `fct_orders` so it is never repeated across lines.
- **Missing values:** `discount` and `tip` stay NULL. Only `net_line_amount` treats a missing discount as 0.
- **Outliers:** the 62 quantity-99 lines are flagged with `is_quantity_outlier`, not deleted.
- **Restaurants 41 and 42** are left out of `dim_restaurant`.
- **LEFT JOINs in the facts**, so a failed lookup shows up as a failing test instead of a silently missing row.

## Slowly changing dimension (SCD Type 2)

`snapshots/snap_customers.sql` tracks `loyalty_tier` with the **check** strategy, because the customers table has no reliable `updated_at` column. `dim_customer` is built from the snapshot.

- The first version of each customer starts on 1900-01-01, because 45.2% of orders are dated before `signup_date`.
- Each order is matched to the tier in force on the order date. Filtering the dashboard by Loyalty Tier therefore uses the tier at order time, not today's tier.
- `snapshot_demo.sql` shows the history: it changes customer 12 from Bronze to Gold. After a second `dbt snapshot` and `dbt run`, `dim_customer` has 201 rows (customer 12 has a closed Bronze row and an open Gold row). A fresh build without the demo has 200 rows.

## dbt pipeline and DAG

| Layer | Folder | Materialized as | Models |
|---|---|---|---|
| Staging | `models/staging` | views (`DW_STAGING`) | `stg_orders`, `stg_customers`, `stg_restaurants`, `stg_menu_items`, `stg_drivers` |
| Intermediate | `models/intermediate` | views (`DW_INTERMEDIATE`) | `int_order_lines`, `int_orders` |
| Snapshot | `snapshots` | table (`DW_SNAPSHOTS`) | `snap_customers` |
| Marts | `models/marts` | tables (`DW`) | 7 dimensions, `fct_order_lines`, `fct_orders` |

Lineage: source → staging → intermediate → marts, with `stg_customers → snap_customers → dim_customer`.
To see the DAG, run `dbt docs generate` and `dbt docs serve`, then open the lineage graph.

## Tests

`dbt test` runs 65 data tests; all pass (checked from a fresh clone).

- **Column tests** with annotations are in `models/staging/staging.yml` and `models/marts/marts.yml`.
- **Custom SQL tests** are in `tests/`:
  - `assert_fct_order_lines_matches_source_rows`: every source line reaches the fact
  - `assert_fct_orders_matches_distinct_orders`: one fact row per distinct order
  - `assert_line_amounts_are_valid`: line amounts are not negative or broken
  - `assert_order_attributes_consistent_within_order`: lines of one order agree on order-level fields
  - `assert_order_line_key_is_unique`: the line grain is unique
  - `assert_tip_total_matches_order_level`: tips are not lost or double-counted

Each annotation names the downstream report that would go wrong if the test failed.

## Dashboard

**Tableau Public link:** <https://public.tableau.com/app/profile/kankanit.charoenpol/viz/MetroEat_Dashboard/Dashboard1?publish=yes>
**Workbook:** `MetroEat_Dashboard.twbx` · **Screenshot:** `MetroEat_Dashboard.png`

**Data source:** `fct_order_lines` with the 7 dimensions, related on the `_key` columns. `fct_orders` is not used, because tips are not on the dashboard.

**Definitions:** Revenue = `net_line_amount`, delivered orders only, quantity-99 lines excluded. Amounts shown in USD (assumed).

| View | Question it answers |
|---|---|
| KPI row | How is the business doing overall? Net revenue $81,751.19, 2,303 of 2,600 orders delivered, cancel rate 11.4%, average order value $35.83, revenue lost to cancellations $10,418.82, 62 outlier lines excluded |
| Cancel rate by cuisine | Which cuisines lose the most orders? Vegan 15.3% (36 of 236) vs Sushi 7.7% (21 of 274); z = 2.71, p = 0.007 |
| Revenue per restaurant by city | Do some cities earn more per restaurant? Most cities earn about $2,000 per restaurant |
| Monthly revenue by payment type | Which payment type brings in more? Digital wallets beat cards every month |

**Filters** (all apply to every view): Full Date, Cuisine Type, Restaurant City, Loyalty Tier, State (customer).

**Main insight:** Vegan orders are cancelled about twice as often as Sushi orders. Reducing Vegan cancellations is the clearest way to recover part of the $10,418.82 lost to cancellations.

## Assumptions and limitations

- **Currency:** there is no currency field; amounts are assumed to be USD.
- **February 2025 is a partial month,** so the monthly payment chart stops at January 2025 (total $81,222.99). The KPIs cover the full period.
- **Dropped views:** an hour-of-day view was dropped because orders are flat across all 24 hours. A category view was dropped because item categories did not line up with the menu data.
- **Orders before signup:** 45.2% of orders are dated before the customer's `signup_date`; handled by starting customer history on 1900-01-01.
- **Tableau connection:** Tableau Public cannot connect live to Snowflake, so the dashboard uses CSV exports of the 9 `DW` tables. It must be refreshed by re-exporting after each `dbt run`.

## Setup (from a fresh clone)

1. **Install dbt:**
   ```
   python3 -m venv ~/dbt-env
   source ~/dbt-env/bin/activate
   pip install dbt-snowflake
   ```
2. **Load the raw data:** in Snowflake, create database `METROEATS` and load the 5 CSV files into `METROEATS.PUBLIC` as `ORDERS`, `CUSTOMERS`, `RESTAURANTS`, `MENU_ITEMS` and `DRIVERS` (Snowsight → Load Data).
3. **Connect dbt:** copy `profiles.yml.template` to `~/.dbt/profiles.yml` and fill in your account, user and password.
4. **Build, in this order** (the snapshot reads `stg_customers`, so staging must exist first):
   ```
   cd metroeats_dbt
   dbt debug                    # expect: All checks passed!
   dbt run --select staging     # 1. staging views
   dbt snapshot                 # 2. SCD Type 2 snapshot
   dbt run                      # 3. intermediate and marts
   dbt test                     # 4. all tests should pass
   dbt docs generate && dbt docs serve   # DAG in the browser
   ```
   Expected counts: `fct_order_lines` 5,011, `fct_orders` 2,600, `dim_customer` 200, `dim_restaurant` 40, `dim_item` 150, `dim_driver` 30, `dim_date` 731, `dim_time_of_day` 24, `dim_order_profile` 6.
5. **Optional SCD demo:** run `snapshot_demo.sql` in Snowsight, following its comments.
6. **Dashboard:** export the 9 `METROEATS.DW` tables as CSV, open `dashboard/metroeats_dashboard.twbx` in Tableau Public, and point it to the CSVs if asked (Data → Edit Data Source). Or open the Tableau Public link above.

## Files outside dbt

- `ddl/01_metroeats_star_schema_ddl.sql`: CREATE TABLE statements for the 9 mart tables (dbt replaces them with the same names).
- `snapshot_demo.sql`: the SCD Type 2 demonstration.
- `profiles.yml.template`: connection template. The real `profiles.yml` stays in `~/.dbt/` and is never committed.
- `dashboard/`: the Tableau workbook and a screenshot.
