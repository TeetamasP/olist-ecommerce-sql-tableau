-- ============================================================================
-- 02_data_cleaning_and_qa.sql
-- Purpose: Data quality audit (row counts, nulls, duplicates, anomalies)
--          and creation of clean analytical view vw_clean_orders
-- ============================================================================

USE olist_ecommerce;

-- 1. Table Row Count Audit
SELECT 'customers'            AS table_name, COUNT(*) AS row_count FROM customers
UNION ALL SELECT 'orders',               COUNT(*) FROM orders
UNION ALL SELECT 'order_items',          COUNT(*) FROM order_items
UNION ALL SELECT 'order_payments',       COUNT(*) FROM order_payments
UNION ALL SELECT 'order_reviews',        COUNT(*) FROM order_reviews
UNION ALL SELECT 'products',             COUNT(*) FROM products
UNION ALL SELECT 'sellers',              COUNT(*) FROM sellers
UNION ALL SELECT 'category_translation', COUNT(*) FROM category_translation;

-- 2. Order Status Distribution
SELECT
    order_status,
    COUNT(*) AS orders,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS pct_of_total
FROM orders
GROUP BY order_status
ORDER BY orders DESC;

-- 3. Date Range & Null Timestamp Audit (Delivered Orders)
SELECT
    MIN(order_purchase_timestamp) AS first_order_date,
    MAX(order_purchase_timestamp) AS last_order_date,
    COUNT(*) AS delivered_orders,
    SUM(CASE WHEN order_delivered_customer_date IS NULL THEN 1 ELSE 0 END) AS missing_delivery_date,
    SUM(CASE WHEN order_delivered_customer_date < order_purchase_timestamp THEN 1 ELSE 0 END) AS invalid_delivery_before_purchase
FROM orders
WHERE order_status = 'delivered';

-- 4. Products Missing Category or English Translation
SELECT
    COUNT(*) AS total_products,
    SUM(CASE WHEN p.product_category_name IS NULL THEN 1 ELSE 0 END) AS missing_category,
    SUM(CASE WHEN p.product_category_name IS NOT NULL AND ct.product_category_name_english IS NULL THEN 1 ELSE 0 END) AS missing_english_translation
FROM products p
LEFT JOIN category_translation ct
    ON p.product_category_name = ct.product_category_name;

-- 5. Duplicate Review Check (Orders with > 1 review)
SELECT
    COUNT(*) AS orders_with_multiple_reviews
FROM (
    SELECT order_id
    FROM order_reviews
    GROUP BY order_id
    HAVING COUNT(*) > 1
) t;

-- 6. Create Clean Analytical View: Delivered Orders with Valid Financials & Delivery Metrics
CREATE OR REPLACE VIEW vw_clean_orders AS
WITH order_financials AS (
    SELECT
        oi.order_id,
        COUNT(*) AS item_count,
        ROUND(SUM(oi.price), 2) AS items_revenue,
        ROUND(SUM(oi.freight_value), 2) AS freight_total,
        ROUND(SUM(oi.price + oi.freight_value), 2) AS gross_order_value
    FROM order_items oi
    GROUP BY oi.order_id
),
order_review_avg AS (
    -- Deduplicate multi-review orders by taking average score per order
    SELECT
        order_id,
        ROUND(AVG(review_score), 2) AS review_score
    FROM order_reviews
    GROUP BY order_id
)
SELECT
    o.order_id,
    o.customer_id,
    c.customer_unique_id,
    c.customer_city,
    c.customer_state,
    o.order_purchase_timestamp,
    DATE_FORMAT(o.order_purchase_timestamp, '%Y-%m-01') AS order_month,
    o.order_delivered_customer_date,
    o.order_estimated_delivery_date,
    DATEDIFF(o.order_delivered_customer_date, o.order_purchase_timestamp) AS actual_delivery_days,
    DATEDIFF(o.order_delivered_customer_date, o.order_estimated_delivery_date) AS delivery_delay_days,
    CASE
        WHEN o.order_delivered_customer_date IS NULL THEN 'Unknown'
        WHEN DATEDIFF(o.order_delivered_customer_date, o.order_estimated_delivery_date) > 0 THEN 'Late'
        ELSE 'On Time'
    END AS delivery_status,
    f.item_count,
    f.items_revenue,
    f.freight_total,
    f.gross_order_value,
    r.review_score
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
JOIN order_financials f ON o.order_id = f.order_id
LEFT JOIN order_review_avg r ON o.order_id = r.order_id
WHERE o.order_status = 'delivered'
  AND o.order_purchase_timestamp IS NOT NULL;
