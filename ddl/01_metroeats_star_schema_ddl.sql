/* =====================================================================
   MetroEats Final Project, Milestone 3
   DDL: CREATE TABLE statements for the star schema

   Source tables : METROEATS.PUBLIC (orders, customers, restaurants,
                   menu_items, drivers)
   Target schema : METROEATS.DW
   Grain         : fct_order_lines = one row per order line (order_id + line_no)
                   fct_orders      = one row per order (holds tip)

   Notes
   - Surrogate keys (*_key) are integers that the dbt models generate.
     Natural keys (*_id) keep the source identifier.
   - Snowflake enforces NOT NULL but treats PRIMARY KEY, UNIQUE and
     FOREIGN KEY as information only. They are declared here because they
     document the design, and the dbt tests (unique, not_null,
     relationships) enforce them.
   - Missing discount and tip stay NULL, so those two columns are nullable.
   - Run top to bottom: dimensions first, then facts.
   ===================================================================== */

CREATE SCHEMA IF NOT EXISTS METROEATS.DW;

/* ---------------------------------------------------------------------
   DIMENSIONS
   --------------------------------------------------------------------- */

-- dim_customer: who placed the order. SCD Type 2 on loyalty_tier.
CREATE OR REPLACE TABLE METROEATS.DW.DIM_CUSTOMER (
    customer_key     INTEGER      NOT NULL,                 -- surrogate key
    customer_id      INTEGER      NOT NULL,                 -- natural key from the source
    first_name       VARCHAR      NOT NULL,
    last_name        VARCHAR      NOT NULL,
    city             VARCHAR      NOT NULL,                 -- flattened from zip_codes
    state            VARCHAR      NOT NULL,                 -- flattened from zip_codes
    zip_code         VARCHAR(5)   NOT NULL,                 -- text, so 02108 keeps its leading zero
    loyalty_tier     VARCHAR      NOT NULL,                 -- SCD Type 2: Bronze, Silver, Gold
    signup_date      DATE         NOT NULL,                 -- Type 0
    effective_date   DATE         NOT NULL,                 -- SCD admin: first day this version applies
    end_date         DATE         NOT NULL DEFAULT '9999-12-31',  -- SCD admin: last day, open-ended = 9999-12-31
    is_current       BOOLEAN      NOT NULL DEFAULT TRUE,    -- SCD admin: TRUE for the latest version
    CONSTRAINT pk_dim_customer PRIMARY KEY (customer_key),
    CONSTRAINT uq_dim_customer_version UNIQUE (customer_id, effective_date)
);

-- dim_restaurant: where the order was made.
CREATE OR REPLACE TABLE METROEATS.DW.DIM_RESTAURANT (
    restaurant_key   INTEGER      NOT NULL,                 -- surrogate key
    restaurant_id    INTEGER      NOT NULL,                 -- natural key from the source
    restaurant_name  VARCHAR      NOT NULL,
    cuisine          VARCHAR      NOT NULL,
    city             VARCHAR      NOT NULL,                 -- flattened
    state            VARCHAR      NOT NULL,                 -- flattened
    zip_code         VARCHAR(5)   NOT NULL,
    commission_rate  DECIMAL(5,2) NOT NULL,                 -- share of each sale kept as commission
    is_active        BOOLEAN      NOT NULL,
    CONSTRAINT pk_dim_restaurant PRIMARY KEY (restaurant_key),
    CONSTRAINT uq_dim_restaurant_id UNIQUE (restaurant_id)
);

-- dim_item: what was bought.
CREATE OR REPLACE TABLE METROEATS.DW.DIM_ITEM (
    item_key            INTEGER       NOT NULL,             -- surrogate key
    item_id             INTEGER       NOT NULL,             -- natural key from the source
    item_name           VARCHAR       NOT NULL,
    item_category       VARCHAR       NOT NULL,             -- cleaned to 5 categories
    unit_price          DECIMAL(10,2) NOT NULL,
    price_band          VARCHAR       NOT NULL,             -- derived: low, medium, high
    menu_restaurant_id  INTEGER,                            -- label only, no link to dim_restaurant
    CONSTRAINT pk_dim_item PRIMARY KEY (item_key),
    CONSTRAINT uq_dim_item_id UNIQUE (item_id)
);

-- dim_driver: who delivered the order.
CREATE OR REPLACE TABLE METROEATS.DW.DIM_DRIVER (
    driver_key    INTEGER  NOT NULL,                        -- surrogate key
    driver_id     INTEGER  NOT NULL,                        -- natural key from the source
    driver_name   VARCHAR  NOT NULL,
    vehicle_type  VARCHAR  NOT NULL,
    region        VARCHAR  NOT NULL,
    status        VARCHAR  NOT NULL,                        -- Active or Inactive
    hire_date     DATE     NOT NULL,                        -- Type 0
    CONSTRAINT pk_dim_driver PRIMARY KEY (driver_key),
    CONSTRAINT uq_dim_driver_id UNIQUE (driver_id)
);

-- dim_date: the calendar day of the order. Key is YYYYMMDD.
CREATE OR REPLACE TABLE METROEATS.DW.DIM_DATE (
    date_key      INTEGER  NOT NULL,                        -- YYYYMMDD, for example 20240115
    full_date     DATE     NOT NULL,
    day_of_week   VARCHAR  NOT NULL,
    week_of_year  INTEGER  NOT NULL,
    month_name    VARCHAR  NOT NULL,
    quarter       INTEGER  NOT NULL,
    year          INTEGER  NOT NULL,
    is_weekend    BOOLEAN  NOT NULL,
    CONSTRAINT pk_dim_date PRIMARY KEY (date_key),
    CONSTRAINT uq_dim_date_full UNIQUE (full_date)
);

-- dim_time_of_day: the hour of the order. time_key is the hour, 0 to 23.
CREATE OR REPLACE TABLE METROEATS.DW.DIM_TIME_OF_DAY (
    time_key    INTEGER  NOT NULL,                          -- hour of the day, 0 to 23
    hour_12     INTEGER  NOT NULL,
    am_pm       VARCHAR  NOT NULL,
    time_label  VARCHAR  NOT NULL,                          -- for example 7 PM
    daypart     VARCHAR  NOT NULL,                          -- morning, lunch, afternoon, dinner, late night
    is_peak     BOOLEAN  NOT NULL,
    CONSTRAINT pk_dim_time_of_day PRIMARY KEY (time_key)
);

-- dim_order_profile: junk dimension for order status and payment.
CREATE OR REPLACE TABLE METROEATS.DW.DIM_ORDER_PROFILE (
    order_profile_key  INTEGER  NOT NULL,                   -- surrogate key
    order_status       VARCHAR  NOT NULL,                   -- delivered or cancelled
    is_delivered       BOOLEAN  NOT NULL,
    payment_method     VARCHAR  NOT NULL,                   -- card, paypal, apple_pay
    payment_type       VARCHAR  NOT NULL,                   -- Card or Digital wallet
    is_digital_wallet  BOOLEAN  NOT NULL,
    CONSTRAINT pk_dim_order_profile PRIMARY KEY (order_profile_key),
    CONSTRAINT uq_dim_order_profile UNIQUE (order_status, payment_method)
);

/* ---------------------------------------------------------------------
   FACT TABLES
   --------------------------------------------------------------------- */

-- fct_order_lines: one row per order line (5,011 rows expected).
CREATE OR REPLACE TABLE METROEATS.DW.FCT_ORDER_LINES (
    order_id             INTEGER       NOT NULL,            -- degenerate dimension (DD)
    line_no              INTEGER       NOT NULL,            -- degenerate dimension (DD)
    customer_key         INTEGER       NOT NULL,
    restaurant_key       INTEGER       NOT NULL,
    item_key             INTEGER       NOT NULL,
    driver_key           INTEGER       NOT NULL,
    date_key             INTEGER       NOT NULL,
    time_key             INTEGER       NOT NULL,
    order_profile_key    INTEGER       NOT NULL,
    quantity             INTEGER       NOT NULL,            -- fully additive
    line_amount          DECIMAL(12,2) NOT NULL,            -- quantity x unit_price, before discount
    discount             DECIMAL(10,2),                     -- NULL stays NULL (missing, not zero)
    net_line_amount      DECIMAL(12,2) NOT NULL,            -- line_amount - COALESCE(discount, 0)
    line_count           INTEGER       NOT NULL DEFAULT 1,  -- always 1, so lines can be summed
    is_quantity_outlier  BOOLEAN       NOT NULL DEFAULT FALSE,  -- TRUE when quantity = 99
    CONSTRAINT pk_fct_order_lines PRIMARY KEY (order_id, line_no),
    CONSTRAINT fk_fol_customer      FOREIGN KEY (customer_key)      REFERENCES METROEATS.DW.DIM_CUSTOMER (customer_key),
    CONSTRAINT fk_fol_restaurant    FOREIGN KEY (restaurant_key)    REFERENCES METROEATS.DW.DIM_RESTAURANT (restaurant_key),
    CONSTRAINT fk_fol_item          FOREIGN KEY (item_key)          REFERENCES METROEATS.DW.DIM_ITEM (item_key),
    CONSTRAINT fk_fol_driver        FOREIGN KEY (driver_key)        REFERENCES METROEATS.DW.DIM_DRIVER (driver_key),
    CONSTRAINT fk_fol_date          FOREIGN KEY (date_key)          REFERENCES METROEATS.DW.DIM_DATE (date_key),
    CONSTRAINT fk_fol_time          FOREIGN KEY (time_key)          REFERENCES METROEATS.DW.DIM_TIME_OF_DAY (time_key),
    CONSTRAINT fk_fol_order_profile FOREIGN KEY (order_profile_key) REFERENCES METROEATS.DW.DIM_ORDER_PROFILE (order_profile_key)
);

-- fct_orders: one row per order (2,600 rows expected). Tip belongs here.
CREATE OR REPLACE TABLE METROEATS.DW.FCT_ORDERS (
    order_id           INTEGER       NOT NULL,              -- degenerate dimension (DD)
    customer_key       INTEGER       NOT NULL,
    restaurant_key     INTEGER       NOT NULL,
    driver_key         INTEGER       NOT NULL,
    date_key           INTEGER       NOT NULL,
    time_key           INTEGER       NOT NULL,
    order_profile_key  INTEGER       NOT NULL,
    tip                DECIMAL(10,2),                       -- NULL stays NULL (no tip recorded)
    order_count        INTEGER       NOT NULL DEFAULT 1,    -- always 1, so orders can be summed
    CONSTRAINT pk_fct_orders PRIMARY KEY (order_id),
    CONSTRAINT fk_fo_customer      FOREIGN KEY (customer_key)      REFERENCES METROEATS.DW.DIM_CUSTOMER (customer_key),
    CONSTRAINT fk_fo_restaurant    FOREIGN KEY (restaurant_key)    REFERENCES METROEATS.DW.DIM_RESTAURANT (restaurant_key),
    CONSTRAINT fk_fo_driver        FOREIGN KEY (driver_key)        REFERENCES METROEATS.DW.DIM_DRIVER (driver_key),
    CONSTRAINT fk_fo_date          FOREIGN KEY (date_key)          REFERENCES METROEATS.DW.DIM_DATE (date_key),
    CONSTRAINT fk_fo_time          FOREIGN KEY (time_key)          REFERENCES METROEATS.DW.DIM_TIME_OF_DAY (time_key),
    CONSTRAINT fk_fo_order_profile FOREIGN KEY (order_profile_key) REFERENCES METROEATS.DW.DIM_ORDER_PROFILE (order_profile_key)
);
