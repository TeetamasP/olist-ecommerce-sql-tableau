-- ============================================================================
-- 03_executive_kpis_mom.sql
-- Purpose: Executive KPIs, Monthly GMV & MoM Growth (Window Functions),
--          and Payment Method Mix
-- ============================================================================

USE olist_ecommerce;

-- 1. Overall Executive KPI Summary (Delivered Orders)
SELECT
    COUNT(DISTINCT order_id) AS total_delivered_orders,
    COUNT(DISTINCT customer_unique_id) AS unique_customers,
    ROUND(SUM(gross_order_value), 2) AS total_gmv_brl,
    ROUND(SUM(items_revenue), 2) AS total_product_revenue_brl,
    ROUND(SUM(freight_total), 2) AS total_freight_brl,
    ROUND(AVG(gross_order_value), 2) AS avg_order_value_brl,
    ROUND(SUM(freight_total) * 100.0 / SUM(gross_order_value), 2) AS freight_pct_of_gmv,
    ROUND(AVG(actual_delivery_days), 1) AS avg_delivery_days,
    ROUND(SUM(CASE WHEN delivery_status = 'Late' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS late_delivery_pct,
    ROUND(AVG(review_score), 2) AS avg_review_score
FROM vw_clean_orders;

-- 2. Monthly Revenue, Orders, AOV & MoM Growth % (Excluding incomplete partial months)
WITH monthly_metrics AS (
    SELECT
        order_month,
        COUNT(DISTINCT order_id) AS orders,
        COUNT(DISTINCT customer_unique_id) AS active_customers,
        ROUND(SUM(gross_order_value), 2) AS gmv_brl,
        ROUND(AVG(gross_order_value), 2) AS aov_brl
    FROM vw_clean_orders
    WHERE order_month BETWEEN '2017-01-01' AND '2018-08-01'
    GROUP BY order_month
)
SELECT
    order_month,
    orders,
    active_customers,
    gmv_brl,
    aov_brl,
    LAG(gmv_brl) OVER (ORDER BY order_month) AS prev_month_gmv,
    ROUND(
        (gmv_brl - LAG(gmv_brl) OVER (ORDER BY order_month)) * 100.0
        / NULLIF(LAG(gmv_brl) OVER (ORDER BY order_month), 0),
        2
    ) AS mom_gmv_growth_pct
FROM monthly_metrics
ORDER BY order_month;

-- 3. Payment Method Breakdown & Average Installments
SELECT
    p.payment_type,
    COUNT(DISTINCT p.order_id) AS orders,
    ROUND(SUM(p.payment_value), 2) AS total_payment_value_brl,
    ROUND(SUM(p.payment_value) * 100.0 / SUM(SUM(p.payment_value)) OVER (), 2) AS share_of_value_pct,
    ROUND(AVG(p.payment_installments), 2) AS avg_installments
FROM order_payments p
JOIN orders o ON p.order_id = o.order_id
WHERE o.order_status = 'delivered'
GROUP BY p.payment_type
ORDER BY total_payment_value_brl DESC;
