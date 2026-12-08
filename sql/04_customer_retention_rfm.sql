-- ============================================================================
-- 04_customer_retention_rfm.sql
-- Purpose: Repeat Purchase Rate, Monthly Cohort Retention, and RFM Segmentation
-- ============================================================================

USE olist_ecommerce;

-- 1. One-Time vs. Repeat Customer Rate
WITH customer_orders AS (
    SELECT
        customer_unique_id,
        COUNT(DISTINCT order_id) AS order_count,
        ROUND(SUM(gross_order_value), 2) AS lifetime_value
    FROM vw_clean_orders
    GROUP BY customer_unique_id
)
SELECT
    CASE WHEN order_count = 1 THEN 'One-Time Buyer' ELSE 'Repeat Buyer (2+)' END AS customer_type,
    COUNT(*) AS customers,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS pct_of_customers,
    ROUND(SUM(lifetime_value), 2) AS total_gmv_brl,
    ROUND(AVG(lifetime_value), 2) AS avg_ltv_brl
FROM customer_orders
GROUP BY customer_type;

-- 2. Monthly Cohort Retention Table (Months 0 to 6)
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
WHERE ca.month_number BETWEEN 0 AND 6
ORDER BY ca.cohort_month, ca.month_number;

-- 3. RFM Customer Segmentation (using NTILE(4) Window Functions)
WITH max_date AS (
    SELECT MAX(order_purchase_timestamp) AS ref_date FROM vw_clean_orders
),
rfm_base AS (
    SELECT
        o.customer_unique_id,
        DATEDIFF((SELECT ref_date FROM max_date), MAX(o.order_purchase_timestamp)) AS recency_days,
        COUNT(DISTINCT o.order_id) AS frequency,
        ROUND(SUM(o.gross_order_value), 2) AS monetary_brl
    FROM vw_clean_orders o
    GROUP BY o.customer_unique_id
),
rfm_scored AS (
    SELECT
        customer_unique_id,
        recency_days,
        frequency,
        monetary_brl,
        NTILE(4) OVER (ORDER BY recency_days DESC) AS r_score, -- 4 = most recent
        CASE WHEN frequency >= 2 THEN 4 ELSE 1 END AS f_score, -- 4 = repeat buyer
        NTILE(4) OVER (ORDER BY monetary_brl ASC)  AS m_score  -- 4 = highest spend
    FROM rfm_base
),
rfm_segmented AS (
    SELECT
        *,
        CASE
            WHEN f_score = 4 AND r_score >= 3 AND m_score >= 3 THEN 'Champions (Repeat High-Value)'
            WHEN f_score = 4                                   THEN 'Loyal Repeat Buyers'
            WHEN r_score >= 3 AND m_score >= 3                 THEN 'Promising Recent High-Spenders'
            WHEN r_score >= 3                                  THEN 'Recent Low-Spend Buyers'
            WHEN r_score = 2  AND m_score >= 3                 THEN 'At-Risk High-Spenders'
            ELSE 'Hibernating / One-Time Lapsed'
        END AS rfm_segment
    FROM rfm_scored
)
SELECT
    rfm_segment,
    COUNT(*) AS customers,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS pct_customers,
    ROUND(SUM(monetary_brl), 2) AS total_gmv_brl,
    ROUND(AVG(monetary_brl), 2) AS avg_spend_brl,
    ROUND(AVG(recency_days), 0) AS avg_recency_days
FROM rfm_segmented
GROUP BY rfm_segment
ORDER BY total_gmv_brl DESC;
