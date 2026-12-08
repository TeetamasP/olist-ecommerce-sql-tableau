-- ============================================================================
-- 06_tableau_export_views.sql
-- Purpose: Clean, denormalized SQL views ready to export to CSV for Tableau Public
-- ============================================================================

USE olist_ecommerce;

-- 1. Order-Item Master View (for Executive Overview, Category & Regional Maps)
CREATE OR REPLACE VIEW vw_tableau_order_master AS
SELECT
    o.order_id,
    o.customer_unique_id,
    o.customer_city,
    o.customer_state,
    o.order_purchase_timestamp,
    o.order_month,
    o.actual_delivery_days,
    o.delivery_delay_days,
    o.delivery_status,
    o.review_score,
    oi.order_item_id,
    COALESCE(ct.product_category_name_english, p.product_category_name, 'uncategorized') AS category_english,
    oi.price AS item_price_brl,
    oi.freight_value AS item_freight_brl,
    ROUND(oi.price + oi.freight_value, 2) AS item_gmv_brl
FROM vw_clean_orders o
JOIN order_items oi ON o.order_id = oi.order_id
JOIN products p ON oi.product_id = p.product_id
LEFT JOIN category_translation ct ON p.product_category_name = ct.product_category_name;

-- 2. Monthly Cohort Retention View (for Cohort Heatmap in Tableau)
CREATE OR REPLACE VIEW vw_tableau_monthly_cohort AS
WITH first_purchase AS (
    SELECT
        customer_unique_id,
        MIN(DATE_FORMAT(order_purchase_timestamp, '%Y-%m-01')) AS cohort_month
    FROM vw_clean_orders
    GROUP BY customer_unique_id
),
cohort_activity AS (
    SELECT
        fp.cohort_month,
        TIMESTAMPDIFF(
            MONTH,
            STR_TO_DATE(fp.cohort_month, '%Y-%m-%d'),
            STR_TO_DATE(o.order_month, '%Y-%m-%d')
        ) AS month_number,
        COUNT(DISTINCT o.customer_unique_id) AS retained_customers
    FROM vw_clean_orders o
    JOIN first_purchase fp ON o.customer_unique_id = fp.customer_unique_id
    WHERE fp.cohort_month BETWEEN '2017-01-01' AND '2018-06-01'
    GROUP BY fp.cohort_month, month_number
),
cohort_sizes AS (
    SELECT cohort_month, retained_customers AS cohort_size
    FROM cohort_activity
    WHERE month_number = 0
)
SELECT
    ca.cohort_month,
    cs.cohort_size,
    ca.month_number,
    ca.retained_customers,
    ROUND(ca.retained_customers * 100.0 / cs.cohort_size, 2) AS retention_rate_pct
FROM cohort_activity ca
JOIN cohort_sizes cs ON ca.cohort_month = cs.cohort_month
WHERE ca.month_number BETWEEN 0 AND 6;

-- 3. RFM Customer Segments View (for Customer Segmentation Chart in Tableau)
CREATE OR REPLACE VIEW vw_tableau_rfm_segments AS
WITH max_date AS (
    SELECT MAX(order_purchase_timestamp) AS ref_date FROM vw_clean_orders
),
rfm_base AS (
    SELECT
        o.customer_unique_id,
        MIN(o.customer_state) AS customer_state,
        DATEDIFF((SELECT ref_date FROM max_date), MAX(o.order_purchase_timestamp)) AS recency_days,
        COUNT(DISTINCT o.order_id) AS frequency,
        ROUND(SUM(o.gross_order_value), 2) AS monetary_brl
    FROM vw_clean_orders o
    GROUP BY o.customer_unique_id
),
rfm_scored AS (
    SELECT
        *,
        NTILE(4) OVER (ORDER BY recency_days DESC) AS r_score,
        CASE WHEN frequency >= 2 THEN 4 ELSE 1 END AS f_score,
        NTILE(4) OVER (ORDER BY monetary_brl ASC)  AS m_score
    FROM rfm_base
)
SELECT
    customer_unique_id,
    customer_state,
    recency_days,
    frequency,
    monetary_brl,
    r_score,
    f_score,
    m_score,
    CASE
        WHEN f_score = 4 AND r_score >= 3 AND m_score >= 3 THEN 'Champions (Repeat High-Value)'
        WHEN f_score = 4                                   THEN 'Loyal Repeat Buyers'
        WHEN r_score >= 3 AND m_score >= 3                 THEN 'Promising Recent High-Spenders'
        WHEN r_score >= 3                                  THEN 'Recent Low-Spend Buyers'
        WHEN r_score = 2  AND m_score >= 3                 THEN 'At-Risk High-Spenders'
        ELSE 'Hibernating / One-Time Lapsed'
    END AS rfm_segment
FROM rfm_scored;
