-- SCD Type 2 demonstration (run in Snowsight AFTER the first `dbt snapshot`).
-- Step 1: before the change, one row for customer 12.
SELECT customer_id, loyalty_tier, dbt_valid_from, dbt_valid_to
FROM METROEATS.DW_SNAPSHOTS.SNAP_CUSTOMERS
WHERE customer_id = 12;

-- Step 2: change the tier in the source table, then run `dbt snapshot` again in the terminal.
UPDATE METROEATS.PUBLIC.CUSTOMERS
SET loyalty_tier = 'Gold'
WHERE customer_id = 12;

-- Step 3: after the second snapshot, two rows: the old Bronze row is closed, a new Gold row is open.
SELECT customer_id, loyalty_tier, dbt_valid_from, dbt_valid_to
FROM METROEATS.DW_SNAPSHOTS.SNAP_CUSTOMERS
WHERE customer_id = 12
ORDER BY dbt_valid_from;
