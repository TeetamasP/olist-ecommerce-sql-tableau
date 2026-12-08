# Olist Brazilian E-Commerce Analytics: Sales, Retention & Delivery Impact (MySQL + Tableau)

An end-to-end **SQL (MySQL)** and **Tableau** business intelligence project analyzing **96,478 delivered e-commerce orders** (**R$ 15.42M GMV**) from Olist, Brazil's largest online marketplace connector, to uncover revenue drivers, customer retention bottlenecks, RFM segments, and the impact of delivery delays on customer reviews.

---

## Dashboard Preview

![Olist Executive Dashboard](images/dashboard.png)

*Packaged Tableau Workbook included in [`tableau/Olist_Ecommerce_Dashboard.twbx`](tableau/Olist_Ecommerce_Dashboard.twbx).*

---

## Business Problem

Despite rapid top-line growth across Brazil, Olist faces two structural risks beneath the surface:
1. **Severe Customer Retention Drop-Off:** High acquisition costs with minimal repeat purchasing—identifying *when* customers churn and *which* high-value segments to re-engage first is critical.
2. **Logistics-Driven Customer Dissatisfaction:** Late deliveries erode customer trust and review scores, directly threatening long-term marketplace retention.

This project answers three executive questions using a structured MySQL pipeline and an interactive single-page Tableau Executive Dashboard:
- **Sales & Growth:** Which months, product categories, and Brazilian states drive GMV?
- **Retention & RFM:** How steeply does repeat purchasing drop after Month 0, and which customer segments offer the highest ROI for win-back campaigns?
- **Delivery & Customer Experience:** How severely do late deliveries impact review scores, and which states need logistics optimization first?

---

## Dataset

- **Source:** [Brazilian E-Commerce Public Dataset by Olist (Kaggle)](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce)
- **Scope:** 8 relational tables (`customers`, `orders`, `order_items`, `order_payments`, `order_reviews`, `products`, `sellers`, `category_translation`) covering **2016–2018**.
- **Analytical Scope:** Filtered to **96,478 delivered orders** (**110,197 order items**, **93,358 unique customers**) after data-quality auditing and multi-review deduplication.

---

## Tools & Technical Skills

- **Database & SQL Analytics (MySQL 8):** Relational schema design & indexing, `LOAD DATA LOCAL INFILE`, Data Quality QA, CTEs, Window Functions (`LAG`, `NTILE(4)`, `SUM() OVER()`), `DATEDIFF` / `TIMESTAMPDIFF`, Cohort Retention modeling, RFM Segmentation, and denormalized reporting views.
- **Data Visualization (Tableau Desktop):** Interactive single-page Executive Dashboard, KPI cards, Area trend chart, Brazil choropleth map, Top-10 category review diverging bar chart, Post-purchase retention curve, RFM segmentation chart, and state-level delivery scatter plot.

---

## SQL Pipeline Architecture

| Script | Purpose |
| :--- | :--- |
| [`sql/01_schema_and_load.sql`](sql/01_schema_and_load.sql) | Creates `olist_ecommerce` database, 8 indexed tables, and loads Kaggle CSVs with empty-string-to-`NULL` handling. |
| [`sql/02_data_cleaning_and_qa.sql`](sql/02_data_cleaning_and_qa.sql) | Audits row counts, order statuses, null timestamps, untranslated categories, duplicate reviews, and builds `vw_clean_orders`. |
| [`sql/03_executive_kpis_mom.sql`](sql/03_executive_kpis_mom.sql) | Computes Executive KPIs, monthly GMV & MoM Growth % (`LAG`), and payment method/installment mix. |
| [`sql/04_customer_retention_rfm.sql`](sql/04_customer_retention_rfm.sql) | Calculates Repeat Purchase Rate, Monthly Cohort Retention (Months 0–6), and 6-tier RFM Segmentation (`NTILE(4)`). |
| [`sql/05_delivery_and_category_ops.sql`](sql/05_delivery_and_category_ops.sql) | Quantifies On-Time vs. Late delivery review impact, Top 15 English-translated categories, and state-level logistics metrics. |
| [`sql/06_tableau_export_views.sql`](sql/06_tableau_export_views.sql) | Creates 3 Tableau-ready analytical views (`vw_tableau_order_master`, `vw_tableau_monthly_cohort`, `vw_tableau_rfm_segments`). |

---

## Key Insights & Recommendations

- **Top-Line Scale & Seasonality:** **96,478 delivered orders** generated **R$ 15.42M GMV** (**R$ 159.83 AOV**) across **93,358 unique customers**, peaking in **November 2017 (Black Friday)** at **R$ 1.15M**.
- **Geographic & Category Concentration:**
  - **Top 3 States** — **SP** (R$ 5.77M, **37.4%**), **RJ** (R$ 2.06M), and **MG** (R$ 1.82M) — account for **62.5%** of total GMV.
  - **Top 3 Categories** — `health_beauty` (R$ 1.41M), `watches_gifts` (R$ 1.26M), and `bed_bath_table` (R$ 1.23M). Notably, `bed_bath_table` ranks #3 in GMV despite lower customer satisfaction scores, flagging a quality/fulfillment opportunity.
- **Retention Crisis (97% One-Time Buyers):** Only **2,801 customers (3.00%)** made a repeat purchase; monthly cohort retention falls below **0.7%** from Month 1 onward.
- **RFM Win-Back Priority (R$ 8.72M Opportunity):**
  - **`Promising Recent High-Spenders`** (**22,471 customers | R$ 5.87M**) should be targeted immediately with a 30-day second-purchase incentive.
  - **`At-Risk High-Spenders`** (**10,976 customers | R$ 2.85M**) are prime candidates for automated win-back campaigns.
- **Delivery Speed Drives Reviews (-2.02 Star Drop):**
  - **On-Time Orders (93.34% | 89,442 orders):** **4.29 / 5.00** average review score.
  - **Late Orders (6.66% | 6,381 orders):** **2.27 / 5.00** average review score — a **-2.02 star collapse**. Prioritizing carrier SLAs and buffer estimates in slower-delivery states is the highest-leverage lever to protect ratings and repeat purchases.

---

## Project Structure

```text
olist-ecommerce-sql-tableau/
├── README.md
├── .gitignore
├── sql/
│   ├── 01_schema_and_load.sql
│   ├── 02_data_cleaning_and_qa.sql
│   ├── 03_executive_kpis_mom.sql
│   ├── 04_customer_retention_rfm.sql
│   ├── 05_delivery_and_category_ops.sql
│   └── 06_tableau_export_views.sql
├── tableau/
│   └── Olist_Ecommerce_Dashboard.twbx
└── images/
    └── dashboard.png
```

---

## How to Reproduce

1. Download the [Olist Kaggle Dataset](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) and update the CSV path in `sql/01_schema_and_load.sql`.
2. Enable `OPT_LOCAL_INFILE=1` in MySQL Workbench and run scripts `01` through `06` in order.
3. Open `tableau/Olist_Ecommerce_Dashboard.twbx` in Tableau Desktop / Tableau Public to explore the interactive dashboard.

---

## Contact

**Teetamas Prakmas** — Junior Data Analyst | Business Intelligence & Reporting  
- **GitHub:** [github.com/TeetamasP](https://github.com/TeetamasP)  
- **LinkedIn:** [linkedin.com/in/teetamas-prakmas](https://linkedin.com/in/teetamas-prakmas)  
- **Email:** p.teetamas@gmail.com
