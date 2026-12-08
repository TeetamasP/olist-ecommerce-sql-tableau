-- ============================================================================
-- 05_delivery_and_category_ops.sql
-- Purpose: Delivery Delay Impact on Review Scores, Top Product Categories,
--          and State-Level Logistics Performance
-- ============================================================================

USE olist_ecommerce;

-- 1. Delivery Status vs. Customer Review Score (On-Time vs. Late)
SELECT
    delivery_status,
    COUNT(*) AS orders,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS pct_orders,
    ROUND(AVG(actual_delivery_days), 1) AS avg_delivery_days,
    ROUND(AVG(review_score), 2) AS avg_review_score,
    ROUND(SUM(CASE WHEN review_score = 1 THEN 1 ELSE 0 END) * 100.0 / COUNT(review_score), 2) AS one_star_pct,
    ROUND(SUM(CASE WHEN review_score = 5 THEN 1 ELSE 0 END) * 100.0 / COUNT(review_score), 2) AS five_star_pct
FROM vw_clean_orders
WHERE delivery_status IN ('On Time', 'Late')
GROUP BY delivery_status;

-- 2. Top 15 Product Categories by Revenue (English Translated)
SELECT
    COALESCE(ct.product_category_name_english, p.product_category_name, 'uncategorized') AS category_english,
    COUNT(DISTINCT oi.order_id) AS orders,
    COUNT(*) AS units_sold,
    ROUND(SUM(oi.price), 2) AS product_revenue_brl,
    ROUND(SUM(oi.freight_value), 2) AS freight_brl,
    ROUND(SUM(oi.freight_value) * 100.0 / NULLIF(SUM(oi.price + oi.freight_value), 0), 2) AS freight_ratio_pct,
    ROUND(AVG(o.review_score), 2) AS avg_review_score
FROM order_items oi
JOIN vw_clean_orders o ON oi.order_id = o.order_id
JOIN products p ON oi.product_id = p.product_id
LEFT JOIN category_translation ct ON p.product_category_name = ct.product_category_name
GROUP BY category_english
ORDER BY product_revenue_brl DESC
LIMIT 15;

-- 3. Regional (State-Level) Sales & Logistics Performance
SELECT
    customer_state,
    COUNT(DISTINCT order_id) AS orders,
    ROUND(SUM(gross_order_value), 2) AS gmv_brl,
    ROUND(AVG(gross_order_value), 2) AS aov_brl,
    ROUND(SUM(freight_total) * 100.0 / SUM(gross_order_value), 2) AS freight_pct_of_gmv,
    ROUND(AVG(actual_delivery_days), 1) AS avg_delivery_days,
    ROUND(SUM(CASE WHEN delivery_status = 'Late' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS late_delivery_pct,
    ROUND(AVG(review_score), 2) AS avg_review_score
FROM vw_clean_orders
GROUP BY customer_state
ORDER BY gmv_brl DESC;
