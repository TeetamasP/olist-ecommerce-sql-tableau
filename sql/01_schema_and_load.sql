-- ============================================================================
-- 01_schema_and_load.sql
-- Project: Olist Brazilian E-Commerce SQL & Tableau Analytics
-- Purpose: Create database, relational schema (8 core tables), and load CSVs
-- ============================================================================

CREATE DATABASE IF NOT EXISTS olist_ecommerce
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE olist_ecommerce;

-- Allow LOCAL INFILE loading (run once if needed; also enable OPT_LOCAL_INFILE=1 in MySQL Workbench connection)
SET GLOBAL local_infile = 1;

-- ----------------------------------------------------------------------------
-- 1. Customers
-- ----------------------------------------------------------------------------
DROP TABLE IF EXISTS customers;
CREATE TABLE customers (
    customer_id              VARCHAR(50) PRIMARY KEY,
    customer_unique_id       VARCHAR(50) NOT NULL,
    customer_zip_code_prefix VARCHAR(10),
    customer_city            VARCHAR(100),
    customer_state           VARCHAR(5),
    INDEX idx_customer_unique (customer_unique_id),
    INDEX idx_customer_state (customer_state)
);

-- ----------------------------------------------------------------------------
-- 2. Orders
-- ----------------------------------------------------------------------------
DROP TABLE IF EXISTS orders;
CREATE TABLE orders (
    order_id                      VARCHAR(50) PRIMARY KEY,
    customer_id                   VARCHAR(50) NOT NULL,
    order_status                  VARCHAR(30),
    order_purchase_timestamp      DATETIME NULL,
    order_approved_at             DATETIME NULL,
    order_delivered_carrier_date  DATETIME NULL,
    order_delivered_customer_date DATETIME NULL,
    order_estimated_delivery_date DATETIME NULL,
    INDEX idx_orders_customer (customer_id),
    INDEX idx_orders_status (order_status),
    INDEX idx_orders_purchase (order_purchase_timestamp)
);

-- ----------------------------------------------------------------------------
-- 3. Order Items
-- ----------------------------------------------------------------------------
DROP TABLE IF EXISTS order_items;
CREATE TABLE order_items (
    order_id            VARCHAR(50) NOT NULL,
    order_item_id       INT NOT NULL,
    product_id          VARCHAR(50) NOT NULL,
    seller_id           VARCHAR(50) NOT NULL,
    shipping_limit_date DATETIME NULL,
    price               DECIMAL(10,2),
    freight_value       DECIMAL(10,2),
    PRIMARY KEY (order_id, order_item_id),
    INDEX idx_items_product (product_id),
    INDEX idx_items_seller (seller_id)
);

-- ----------------------------------------------------------------------------
-- 4. Order Payments
-- ----------------------------------------------------------------------------
DROP TABLE IF EXISTS order_payments;
CREATE TABLE order_payments (
    order_id             VARCHAR(50) NOT NULL,
    payment_sequential   INT NOT NULL,
    payment_type         VARCHAR(30),
    payment_installments INT,
    payment_value        DECIMAL(10,2),
    PRIMARY KEY (order_id, payment_sequential),
    INDEX idx_payments_type (payment_type)
);

-- ----------------------------------------------------------------------------
-- 5. Order Reviews
-- ----------------------------------------------------------------------------
DROP TABLE IF EXISTS order_reviews;
CREATE TABLE order_reviews (
    review_id               VARCHAR(50),
    order_id                VARCHAR(50),
    review_score            INT,
    review_comment_title    TEXT,
    review_comment_message  TEXT,
    review_creation_date    DATETIME NULL,
    review_answer_timestamp DATETIME NULL,
    INDEX idx_reviews_order (order_id),
    INDEX idx_reviews_score (review_score)
);

-- ----------------------------------------------------------------------------
-- 6. Products
-- ----------------------------------------------------------------------------
DROP TABLE IF EXISTS products;
CREATE TABLE products (
    product_id                 VARCHAR(50) PRIMARY KEY,
    product_category_name      VARCHAR(100),
    product_name_length        INT NULL,
    product_description_length INT NULL,
    product_photos_qty         INT NULL,
    product_weight_g           INT NULL,
    product_length_cm          INT NULL,
    product_height_cm          INT NULL,
    product_width_cm           INT NULL,
    INDEX idx_products_category (product_category_name)
);

-- ----------------------------------------------------------------------------
-- 7. Sellers
-- ----------------------------------------------------------------------------
DROP TABLE IF EXISTS sellers;
CREATE TABLE sellers (
    seller_id              VARCHAR(50) PRIMARY KEY,
    seller_zip_code_prefix VARCHAR(10),
    seller_city            VARCHAR(100),
    seller_state           VARCHAR(5)
);

-- ----------------------------------------------------------------------------
-- 8. Product Category Translation (Portuguese -> English)
-- ----------------------------------------------------------------------------
DROP TABLE IF EXISTS category_translation;
CREATE TABLE category_translation (
    product_category_name         VARCHAR(100) PRIMARY KEY,
    product_category_name_english VARCHAR(100)
);

-- ============================================================================
-- LOAD DATA LOCAL INFILE (Update path if your CSVs are in another folder)
-- ============================================================================

LOAD DATA LOCAL INFILE 'G:/Brazilian E-Commerce Public Dataset by Olist/olist_customers_dataset.csv'
INTO TABLE customers
FIELDS TERMINATED BY ',' ENCLOSED BY '"' LINES TERMINATED BY '\n'
IGNORE 1 ROWS;

LOAD DATA LOCAL INFILE 'G:/Brazilian E-Commerce Public Dataset by Olist/olist_orders_dataset.csv'
INTO TABLE orders
FIELDS TERMINATED BY ',' ENCLOSED BY '"' LINES TERMINATED BY '\n'
IGNORE 1 ROWS
(order_id, customer_id, order_status, @p_ts, @a_ts, @c_ts, @d_ts, @e_ts)
SET
    order_purchase_timestamp      = NULLIF(@p_ts, ''),
    order_approved_at             = NULLIF(@a_ts, ''),
    order_delivered_carrier_date  = NULLIF(@c_ts, ''),
    order_delivered_customer_date = NULLIF(@d_ts, ''),
    order_estimated_delivery_date = NULLIF(@e_ts, '');

LOAD DATA LOCAL INFILE 'G:/Brazilian E-Commerce Public Dataset by Olist/olist_order_items_dataset.csv'
INTO TABLE order_items
FIELDS TERMINATED BY ',' ENCLOSED BY '"' LINES TERMINATED BY '\n'
IGNORE 1 ROWS
(order_id, order_item_id, product_id, seller_id, @s_ts, price, freight_value)
SET shipping_limit_date = NULLIF(@s_ts, '');

LOAD DATA LOCAL INFILE 'G:/Brazilian E-Commerce Public Dataset by Olist/olist_order_payments_dataset.csv'
INTO TABLE order_payments
FIELDS TERMINATED BY ',' ENCLOSED BY '"' LINES TERMINATED BY '\n'
IGNORE 1 ROWS;

LOAD DATA LOCAL INFILE 'G:/Brazilian E-Commerce Public Dataset by Olist/olist_order_reviews_dataset.csv'
INTO TABLE order_reviews
FIELDS TERMINATED BY ',' ENCLOSED BY '"' LINES TERMINATED BY '\n'
IGNORE 1 ROWS
(review_id, order_id, review_score, review_comment_title, review_comment_message, @rc_ts, @ra_ts)
SET
    review_creation_date    = NULLIF(TRIM(TRAILING '\r' FROM @rc_ts), ''),
    review_answer_timestamp = NULLIF(TRIM(TRAILING '\r' FROM @ra_ts), '');

LOAD DATA LOCAL INFILE 'G:/Brazilian E-Commerce Public Dataset by Olist/olist_products_dataset.csv'
INTO TABLE products
FIELDS TERMINATED BY ',' ENCLOSED BY '"' LINES TERMINATED BY '\n'
IGNORE 1 ROWS
(product_id, @cat, @nl, @dl, @pq, @wg, @lc, @hc, @wc)
SET
    product_category_name      = NULLIF(@cat, ''),
    product_name_length        = NULLIF(@nl, ''),
    product_description_length = NULLIF(@dl, ''),
    product_photos_qty         = NULLIF(@pq, ''),
    product_weight_g           = NULLIF(@wg, ''),
    product_length_cm          = NULLIF(@lc, ''),
    product_height_cm          = NULLIF(@hc, ''),
    product_width_cm           = NULLIF(TRIM(TRAILING '\r' FROM @wc), '');

LOAD DATA LOCAL INFILE 'G:/Brazilian E-Commerce Public Dataset by Olist/olist_sellers_dataset.csv'
INTO TABLE sellers
FIELDS TERMINATED BY ',' ENCLOSED BY '"' LINES TERMINATED BY '\n'
IGNORE 1 ROWS;

LOAD DATA LOCAL INFILE 'G:/Brazilian E-Commerce Public Dataset by Olist/product_category_name_translation.csv'
INTO TABLE category_translation
FIELDS TERMINATED BY ',' ENCLOSED BY '"' LINES TERMINATED BY '\n'
IGNORE 1 ROWS
(product_category_name, @eng)
SET product_category_name_english = TRIM(TRAILING '\r' FROM @eng);
