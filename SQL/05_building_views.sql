-- ==============================
-- BUILDING VIEWS
-- ==============================


ANALYZE transactions;

ALTER DATABASE "H&M_Retail" SET work_mem = '256MB'; -- default work_mem (4MB) is too small
ALTER DATABASE "H&M_Retail" SET max_parallel_workers_per_gather = 4;


-- 1. Sales Trend Analysis

-- Business Question: 
-- How do sales and revenue trend month by month? Are there seasonal peaks?


-- Monthly Sales Trend

CREATE MATERIALIZED VIEW IF NOT EXISTS mv_monthly_sales_trend AS 
	SELECT 
		DATE_TRUNC('month', t_dat)::DATE AS month,
		TO_CHAR(t_dat, 'YYYY-MM') AS month_label,
		EXTRACT(YEAR FROM t_dat) AS year,
		EXTRACT(MONTH FROM t_dat) AS month_num,
		COUNT(*) AS total_transactions,
		COUNT(DISTINCT customer_id) AS unique_customers,
		COUNT(DISTINCT article_id) AS unique_articles_sold,
		ROUND(SUM(price)::NUMERIC, 4) AS total_revenue,
		ROUND(AVG(price)::NUMERIC, 6) AS avg_transaction_value,
		COUNT(*) FILTER (WHERE sales_channel_id = 1) AS offline_transactions,
		COUNT(*) FILTER (WHERE sales_channel_id = 2) AS online_transactions,
		ROUND(
			100.0 * COUNT(*) FILTER (WHERE sales_channel_id = 2) / COUNT(*),
			2) AS online_sales_percent
	FROM Transactions
	GROUP BY 1, 2, 3, 4
	ORDER BY 1;

SELECT * FROM mv_monthly_sales_trend;

-- Finding:
-- Online is the majority channel every month with 60-74% of transactions outside Mar-Apr 2020 (85% in Mar, 100% in Apr).
-- Two anomalies stand out:
-- Apr-2020 - 100% online (1,340,882 transactions, 0 offline) — consistent with COVID-19 store closures.
-- Mar-2020 - 85.29% online vs a typical ~70% — consistent with partial closures as lockdowns began.
-- These two months are outliers for channel analysis.
-- Jun-2019 is the peak revenue month (48,648.42 index).
-- Jul-2020 has the lowest online share (60.41%) as stores reopened.
-- Average transaction value is relatively stable across all months (0.022 - 0.033),
-- with no major seasonal variation in spend per transaction.
-- Sep 2018 (starts 20 Sep) and Sep 2020 (ends 22 Sep) are partial months.


-- Category Seasonality

CREATE MATERIALIZED VIEW IF NOT EXISTS mv_category_seasonality AS
	SELECT
		a.product_group_name,
		EXTRACT(MONTH FROM t.t_dat) AS month_num,
		TO_CHAR(t.t_dat, 'Mon') AS month_name,
		COUNT(*) AS units_sold
	FROM transactions t JOIN articles a 
	ON t.article_id = a.article_id
	GROUP BY 1, 2, 3;

SELECT * FROM mv_category_seasonality;

-- Finding:
-- Seasonality differs by category.
-- Swimwear peaks in Jun (545K units) and falls to 32K-49K in Sep-Dec.
-- Garment Full body peaks in Jun (576K), lowest in Jan-Feb and Sep-Dec.
-- Garment Lower body and Shoes peak in Jun (827K, 100K) but vary less across the year.
-- Garment Upper body is flatter and has two peaks - Jun (1.14M) and Sep-Nov (1.16M-1.26M).
-- Accessories, Socks & Tights and Nightwear peak in Nov-Dec (173K, 90K, 48K) and are weakest in spring and summer.
-- Underwear is fairly flat with a mild Jun peak.
-- Bags, Items, Cosmetic, Furniture, Stationery, Fun, Interior textile and Unknown have too few units to read.
-- Caution: Sep covers three calendar years (partial 2018 and 2020), so it is slightly inflated.
-- Compare each category's monthly share of its own total, not raw units.


-- 2. Product Performance Analysis

-- Business Question: 
-- Which product categories, departments, and price bands generate the most revenue and volume?


-- Performance by Product Group

CREATE MATERIALIZED VIEW IF NOT EXISTS mv_product_group_performance AS
	SELECT	
		a.product_group_name,
		COUNT(*) AS units_sold,
		COUNT(DISTINCT t.customer_id) AS unique_customers,
		COUNT(DISTINCT t.article_id) AS unique_articles_sold,
		ROUND(SUM(t.price)::NUMERIC, 4) AS total_revenue,
		ROUND(AVG(t.price)::NUMERIC, 6) AS avg_price
	FROM transactions t JOIN articles a
	ON t.article_id = a.article_id
	GROUP BY 1
	ORDER BY total_revenue DESC;

SELECT * FROM mv_product_group_performance;

-- Finding:
-- Garment Upper Body leads by both volume (12.6M units) and revenue (338,981)
-- ~1.5x the revenue of second place Garment Lower Body (231,774).
-- Garment Upper, Lower and Full Body together account for the majority of revenue.
-- Highest average price among major categories -
-- Shoes (0.038749), Garment Full Body (0.036166) and Garment Lower Body (0.032894).
-- Accessories sold 1.6M units but generated only 24,893 in revenue — low average price (0.015563).
-- Swimwear (2.6M units, 57,628 revenue) outperforms Underwear (2.6M units, 54,395 revenue) due to higher average price.
-- Socks & Tights (685K units) generates only 7,811 revenue — lowest average price (0.011391) among the major categories.
-- Unknown (97,040 units) is unclassified.
-- Niche groups (Furniture, Stationery, Fun, Cosmetic, Interior textile)
-- have combined revenue under 20 index points.


-- Performance by Department

CREATE MATERIALIZED VIEW IF NOT EXISTS mv_department_performance AS
	SELECT
		a.department_name,
		a.index_group_name AS category,
		COUNT(*) AS units_sold,
		COUNT(DISTINCT t.customer_id) AS unique_customers,
		ROUND(SUM(t.price)::NUMERIC, 4) AS total_revenue,
		ROUND(AVG(t.price)::NUMERIC, 6) AS avg_price
	FROM transactions t JOIN articles a
	ON t.article_id = a.article_id
	GROUP BY 1, 2
	ORDER BY total_revenue DESC;

SELECT * FROM mv_department_performance;

-- Finding:
-- Revenue is concentrated in Ladieswear - its top six departments each earn 42K-56K revenue index.
-- Swimwear has the highest volume (2.46M units) but a low average price (0.022).
-- Outwear earns 31,486 from only 384K units, driven by a high average price (0.082).
-- Divided is led by Denim Trousers (29,772), Sport by Ladies Sport Bras (15,910).
-- Top Menswear department (Jersey Fancy, 4,957) is under 10% of the top department's revenue.
-- Highest average price - Jacket Menswear (0.170), Woven Premium (0.154) with low revenue because of low volume.
-- Lowest average price - Socks Wall (0.0037), Hair Accessories (0.0073).
-- Revenue is concentrated in a few Ladieswear departments; the long tail contributes little.
-- Same department name appears under multiple index groups
-- (e.g. Trousers, Shorts, Bags), so grouping by both fields is needed.


-- Performance by Colour

CREATE MATERIALIZED VIEW IF NOT EXISTS mv_colour_trend_by_year AS
	SELECT
		EXTRACT(YEAR FROM t.t_dat) AS year,
		a.colour_group_name,
		COUNT(*) AS units_sold,
		ROUND(SUM(t.price)::NUMERIC, 4) AS total_revenue
	FROM transactions t JOIN articles a
	ON t.article_id = a.article_id
	WHERE a.colour_group_name IS NOT NULL
	GROUP BY 1, 2
	ORDER BY 1, units_sold DESC;

SELECT * FROM mv_colour_trend_by_year;

-- Finding:
-- Ranks are by units sold.
-- Black ranks 1st every year, far ahead of any other colour.
-- Revenue - 53.7K in 2018, 157.9K in 2019, 97.7K in 2020
-- White ranks 3rd in 2018 (7.3K revenue) and 2nd in 2019-2020 (39.8K, 29.1K).
-- Dark Blue fell from rank 2 (2018) to rank 3 (2019-2020) when White overtook it in 2019.
-- Light Beige closed the gap by 2020 - behind Dark Blue in units (512K vs 529K), marginally ahead in revenue.
-- Neutral, light shades gained ground.
-- Light Beige, Beige, Light Pink and Off White gained rank from 2018 to 2020.
-- Dark Red fell from rank 5 to 10 or lower, Grey fell from rank 4 to 12 by 2020.
-- Greenish Khaki and Light Blue are steady mid-tier colours across the years.
-- Bright and unusual colours have very low volume.
-- Caution: 2018 (Sep-Dec) and 2020 (Jan-Sep) are partial years, compare rank and share, not raw units.


-- Price Distribution

SELECT
	PERCENTILE_CONT(0.25) WITHIN GROUP (ORDER BY price) AS p25,
	PERCENTILE_CONT(0.50) WITHIN GROUP (ORDER BY price) AS p50,
	PERCENTILE_CONT(0.75) WITHIN GROUP (ORDER BY price) AS p75,
	PERCENTILE_CONT(0.95) WITHIN GROUP (ORDER BY price) AS p95
FROM transactions;

-- Finding:
-- Prices are right-skewed (p25 - 0.0158, p50 - 0.0254, p75 - 0.0339, p95 - 0.0593), 
-- 75% of units cost under 0.034, band cutoffs use these values.


-- Price Band Analysis

CREATE MATERIALIZED VIEW IF NOT EXISTS mv_price_band_analysis  AS
	SELECT
		CASE 
			WHEN price < 0.016 THEN 'Budget'
			WHEN price < 0.025 THEN 'Low-Mid'
			WHEN price < 0.034 THEN 'Mid'
			WHEN price < 0.059 THEN 'Mid-High'
			ELSE 'Premium'
		END AS price_band,
		COUNT(*) AS units_sold,
		ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER(), 1) AS volume_prct,
		ROUND(SUM(price)::NUMERIC, 4) AS total_revenue,
		ROUND(100.0 * SUM(price) / SUM(SUM(price)) OVER(), 1) AS revenue_prct
	FROM transactions
	GROUP BY 1;

SELECT * FROM mv_price_band_analysis;

-- Finding:
-- Bands are taken from the price distribution - 0.016 (p25), 0.025 (median), 0.034 (p75), 0.059 (p95).
-- Budget and Low-Mid are 48.8% of units but only 25.9% of revenue.
-- Mid is the largest revenue band - 30.3% of units and 32.3% of revenue.
-- Mid-High (14.8% of units) and Premium (6.2% of units) together bring 41.7% of revenue.
-- Premium alone is 6.2% of units but 17.5% of revenue (~2.8x its volume share).
-- Budget is 25.2% of units for only 9.6% of revenue (0.38x its volume share).
-- Price is a normalised index, not currency, so bands are relative price tiers.


-- 3. Customer Segmentation

-- Business Question: 
-- Who are the different types of customers? 
-- How do age, membership, and channel preference segment them?


-- Customer Behavior by Age Group

CREATE MATERIALIZED VIEW IF NOT EXISTS mv_customer_age_behavior AS
	SELECT
		CASE 
			WHEN c.age < 21 THEN 'Under 21'
			WHEN c.age BETWEEN 21 AND 30 THEN '21 - 30'
			WHEN c.age BETWEEN 31 AND 40 THEN '31 - 40'
			WHEN c.age BETWEEN 41 AND 50 THEN '41 - 50'
			WHEN c.age BETWEEN 51 AND 60 THEN '51 - 60'
			WHEN c.age > 60 THEN 'Above 60'
			ELSE 'Unknown'
		END AS age_group,
		COUNT(DISTINCT t.customer_id) AS unique_customers,
		COUNT(*) AS total_transactions,
		ROUND(COUNT(*)::NUMERIC / COUNT(DISTINCT t.customer_id), 2) AS avg_transactions_per_customer,
		ROUND(AVG(t.price)::NUMERIC, 6) AS avg_transaction_value,
		ROUND(SUM(t.price)::NUMERIC, 4) AS total_revenue,
		ROUND(SUM(t.price)::NUMERIC / COUNT(DISTINCT t.customer_id), 4) AS revenue_per_customer,
		ROUND(100.0 * COUNT(*) FILTER(WHERE t.sales_channel_id = 2) / COUNT(*), 2) AS online_preference_prct
	FROM transactions t JOIN customers c
	ON t.customer_id = c.customer_id
	GROUP BY 1
	ORDER BY 1;

SELECT * FROM mv_customer_age_behavior;

-- Finding:
-- 21-30 is the largest group (~2.4x any other group), 
-- 509K customers, 13.5M transactions and 368.7K revenue.
-- 31-40, 41-50 and 51-60 are similar in size (~210K customers each) 
-- but 31-40 earns the most (157K revenue) of the three similar-size groups.
-- Purchases per customer - 26 for 21-30 and 31-40, 24 for 41-50, 22 for 51-60, 15 for Above 60, 11 for Under 21.
-- Average transaction value is nearly flat across groups (0.024-0.031), Above 60 is highest (0.0306). 
-- Revenue per customer - 0.750 of 31-40, 0.724 of 21-30, 0.672 of 41-50, 0.663 of 51-60, 0.463 of Above 60, 0.283 of Under 21.
-- 21-30 is the largest by total revenue but not the highest per customer.
-- Spend differences come from purchase frequency, not item price.
-- Online preference - 31-40 (75.5%), 21-30 (72%), Under 21 (62%), Above 60 (65%). 
-- Online is the majority in every group (>62%).
-- 21-40 is ~53% of customers, 60% of transactions and 59% of revenue.
-- Unknown age (15.8K customers) is too small to change conclusions.


-- Customer Behaviour by Membership

CREATE MATERIALIZED VIEW IF NOT EXISTS mv_membership_behavior  AS
	SELECT
		c.club_member_status,
		c.fashion_news_frequency,
		COUNT(DISTINCT t.customer_id) AS unique_customers,
		COUNT(*) AS total_transactions,
		ROUND(SUM(price)::NUMERIC, 4) AS total_revenue,
		ROUND(COUNT(*)::NUMERIC / COUNT(DISTINCT t.customer_id), 2) AS avg_orders_per_customer,
		ROUND(AVG(price)::NUMERIC, 6) AS avg_order_value
	FROM transactions t JOIN customers c
	ON t.customer_id = c.customer_id
	GROUP BY 1, 2
	ORDER BY total_revenue DESC;

SELECT * FROM mv_membership_behavior;

-- Finding:
-- ACTIVE members include ~1.26M customers, ~31M of 31.8M transactions and ~862K of ~885K revenue (~97%).
-- Within ACTIVE, Regularly-subscribed customers average 29.0 orders vs 22.0 for NONE (~32% higher).
-- Average order value is similar everywhere (0.025-0.031), 
-- so spend differences come from frequency, not item price.
-- PRE-CREATE customers (~92K) have an average of 7-8 orders and ~19.9K revenue.
-- ACTIVE + Monthly is tiny with 776 customers and only 12.9 orders, too small to conclude anything.
-- LEFT CLUB (466 customers) and UNKNOWN (~6K) are negligible, their extreme order values (e.g. 0.042) are noise.
-- The newsletter link to frequency is correlation, not proof of cause.


-- 4. RFM (Recency, Frequency, Monetary) Customer Segmentation
-- (how recently they bought, how often they buy, how much they spend).

-- Business Question: Who are the best, at-risk, and lost customers?


-- Step 1: Creating base RFM scores

CREATE MATERIALIZED VIEW IF NOT EXISTS mv_rfm_base AS
	SELECT
		customer_id,
		MAX(t_dat) AS last_purchase_date,
		COUNT(DISTINCT t_dat) AS frequency,
		COUNT(*) AS items_bought,
		ROUND(SUM(price)::NUMERIC, 4) AS monetary,
		(DATE '2020-09-23' - MAX(t_dat)) AS recency_days
	FROM transactions
	GROUP BY customer_id;

SELECT * FROM mv_rfm_base;

SELECT COUNT(*) AS customers, MIN(recency_days), MAX(recency_days),
       MAX(frequency), ROUND(AVG(frequency), 1), MAX(items_bought), ROUND(AVG(items_bought), 1)
FROM mv_rfm_base;

-- Finding:
-- 1,362,281 of 1,371,980 registered customers have at least one transaction (~9.7K never purchased).
-- Recency ranges from 1-734 days from the reference date 2020-09-23 (last transaction date + 1).
-- Average frequency is 6.7 distinct purchase days per customer, maximum is 427.
-- Average items bought per customer is 23.3 and maximum is 1,895 (~3.5 items per purchase day (23.3 / 6.7)).
-- Both are right-skewed, extreme buyers are kept and noted as a limitation.
-- Building block view.


-- Step 2: Scoring each dimension 1-5

CREATE MATERIALIZED VIEW IF NOT EXISTS mv_rfm_scored AS 
	SELECT
		customer_id,
		last_purchase_date,
		recency_days,
		frequency,
		monetary,
		NTILE(5) OVER (ORDER BY recency_days DESC) AS r_score,
		CASE
			WHEN frequency = 1 THEN 1
			WHEN frequency = 2 THEN 2
			WHEN frequency BETWEEN 3 AND 4 THEN 3
	        WHEN frequency BETWEEN 5 AND 9 THEN 4
	        ELSE 5
		END AS f_score,
		NTILE(5) OVER (ORDER BY monetary) AS m_score
	FROM mv_rfm_base;

SELECT r_score, COUNT(*) AS customers, MIN(recency_days) AS min_rec, MAX(recency_days) AS max_rec
FROM mv_rfm_scored GROUP BY 1 ORDER BY 1;

SELECT f_score, COUNT(*) AS customers, MIN(frequency) AS min_freq, MAX(frequency) AS max_freq
FROM mv_rfm_scored GROUP BY 1 ORDER BY 1;

SELECT m_score, COUNT(*) AS customers, MIN(monetary) AS min_mon, MAX(monetary) AS max_mon
FROM mv_rfm_scored GROUP BY 1 ORDER BY 1;

-- Finding:
-- Each customer is scored 1-5 with 5 being the best (most recent, most frequent, highest spend).
-- Recency and monetary use NTILE (~272K customers per bucket). 
-- Frequency uses fixed cutoffs (1, 2, 3-4, 5-9, 10+ purchase days) because many customers
-- tie at low values and NTILE splits ties arbitrarily.
-- Frequency buckets are unequal - 448K customers (33%) on 1 day, 183K on 2 days,
-- 197K on 3-4 days, 239K on 5-9 days, and 295K (22%) on 10+ days.
-- Score 5 frequency spans 10-427 purchase days and may include resellers.


-- Step 3: Assign segments

CREATE MATERIALIZED VIEW IF NOT EXISTS mv_rfm_segments AS
	SELECT
		customer_id,
		r_score, f_score, m_score,
		(r_score + f_score + m_score) AS total_rfm_score,
		CASE
			WHEN r_score >= 5 AND f_score >= 5 AND m_score >= 4 THEN 'Champions'
			WHEN r_score <= 2 AND f_score >= 4 AND m_score >= 3 THEN 'Cant Lose Them'
			WHEN r_score <= 2 AND f_score >= 3 AND m_score >= 3 THEN 'At Risk'
			WHEN r_score >= 4 AND f_score >= 3 THEN 'Loyal Customers'
			WHEN r_score = 3 AND f_score >= 3 THEN 'Need Attention'
			WHEN r_score >= 4 AND f_score <= 2 THEN 'Recent Customers'
			WHEN r_score >= 3 AND f_score <= 3 AND m_score >= 3 THEN 'Potential Loyalists'
			WHEN r_score <= 2 AND f_score <= 2 THEN 'Lost'
			ELSE 'Others'
		END AS rfm_segment,
		recency_days, frequency, monetary
	FROM mv_rfm_scored;

SELECT rfm_segment, COUNT(*) AS customers,
       ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 1) AS pct
FROM mv_rfm_segments
GROUP BY 1 ORDER BY 2 DESC;

-- Finding:
-- Customers are assigned to 9 segments by the rule order. All segments are populated.
-- Lost is 29.6% (404K) - last purchase 231+ days ago and only 1-2 purchase days.
-- Loyal Customers are 21.7% (296K) - bought within ~96 days on 3+ purchase days.
-- Champions are 10.8% (146K) - bought within 35 days, 10+ purchase days, high spend.
-- Need Attention is 10.8% (147K) - 3+ purchase days and last purchase was 96-231 days ago. 
-- Cant Lose Them (4.5%) and At Risk (4.2%) together are 8.7% (119K) -
-- medium-to-high spend buyers who have gone quiet.
-- Recent Customers are 7.5% (102K) - bought recently but only on 1-2 purchase days.
-- Others is 8.5% (116K) and Potential Loyalists 2.3% (32K).


-- Step 4: Segment summary for visualisation

CREATE MATERIALIZED VIEW IF NOT EXISTS mv_rfm_segment_summary AS
	SELECT 
		rfm_segment,
		COUNT(*) AS customer_count,
		ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER(), 2) AS prct_of_customer,
		ROUND(AVG(recency_days), 1) AS average_recency_days,
		ROUND(AVG(frequency), 1) AS average_frequency,
		ROUND(AVG(monetary), 4) AS average_monetary,
		ROUND(SUM(monetary), 1) AS total_monetary,
		ROUND(100.0 * SUM(monetary) / SUM(SUM(monetary)) OVER(), 2) AS prct_of_revenue
	FROM mv_rfm_segments
	GROUP BY 1
	ORDER BY total_monetary DESC;

SELECT * FROM mv_rfm_segment_summary;

-- Finding:
-- Champions are 10.8% of customers but 39.5% of revenue (~3.7x their share).
-- Champions and Loyal Customers together are 32.5% of customers and 70% of revenue.
-- Average revenue index 2.4 vs 0.12, with average purchase days 24 vs 1.2.
-- A Champion is worth about 20x a Lost customer.
-- Lost is 29.6% of customers but only 5.4% of revenue.
-- Need Attention (13.0% of revenue), Cant Lose Them (5.4%) and At Risk (2.6%) together hold ~21% of revenue from 19.5% of customers.
-- Cant Lose Them has an average recency of 346 days but averages 8 purchase days.
-- Recent Customers (7.5% of customers) give only 1.5% of revenue.
-- Potential Loyalists and Others are each about 1% of revenue.


-- 5. Channel Analysis (Online vs Offline)

-- Business Question: 
-- How is the online channel growing? 
-- Do online and offline customers behave differently?


-- Channel-wise Trend

CREATE MATERIALIZED VIEW IF NOT EXISTS mv_channel_trend AS
	SELECT
		TO_CHAR(t_dat, 'YYYY-MM') AS month,
		DATE_TRUNC('month', t_dat)::DATE AS month_date,
		SUM(CASE WHEN sales_channel_id = 1 THEN 1 ELSE 0 END) AS offline_transactions,
		SUM(CASE WHEN sales_channel_id = 2 THEN 1 ELSE 0 END) AS online_transactions,
		COUNT(*) AS total_transactions,
		ROUND(
			100.0 * SUM(CASE WHEN sales_channel_id = 2 THEN 1 ELSE 0 END) / COUNT(*)
			, 2) AS online_share_prct,
		ROUND(SUM(CASE WHEN sales_channel_id = 1 THEN price ELSE 0 END)::NUMERIC, 4) AS offline_revenue,
		ROUND (SUM(CASE WHEN sales_channel_id = 2 THEN price ELSE 0 END)::NUMERIC, 4) AS online_revenue
	FROM transactions
	GROUP BY 1, 2
	ORDER BY 2;

SELECT * FROM mv_channel_trend;

-- Finding:
-- Online is the majority channel every month outside Mar-Apr 2020 (60-74% transactions, 85% in Mar, 100% in Apr).
-- No sharp monthly trend, yearly share rises modestly.
-- Dec 2018 (low online) and the 2020 lockdown slightly distort yearly comparison.
-- Offline fell to 154K in Mar 2020 and exactly 0 in Apr 2020 (online share 100%) and recovered by May 2020 (392K).
-- Online volume peaked in Jun 2019 (1.34M) and Apr 2020 (1.34M).
-- Offline peaks in Jun-Jul (579K in Jul 2019, 590K in Jun 2020) and 
-- rises again in Dec (442K in 2018, 435K in 2019) pulling online share down to ~61% in both Decembers.
-- Outside Mar-Apr 2020, online revenue is ~2x-3.5x the offline revenue each month,
-- typically about 3x (e.g. Jun 2019 - 36.4K vs 12.3K).
-- Sep 2018 and Sep 2020 are partial months, so compare shares, not volumes.
-- Apr 2020 has zero offline rows - verified below as a closure pattern, not missing data.

-- Verification of missing offline transactions

SELECT t_dat, COUNT(*) AS offline_rows
FROM transactions
WHERE sales_channel_id = 1 AND t_dat BETWEEN '2020-03-01' AND '2020-05-10'
GROUP BY 1 ORDER BY 1;

-- Finding:
-- Offline rows were normal until 14 Mar, then fell to a third to half of normal on 15-19 Mar, 
-- and stopped completely from 20 Mar to 1 May (only 9 stray rows on 2 and 4 May), then restart at full volume on 6 May.
-- The taper, ~6-week gap and sharp restart are consistent with COVID-19 store closures.
-- The zero is very unlikely to be missing data.


-- Product Group by Channel

CREATE MATERIALIZED VIEW IF NOT EXISTS mv_channel_product_preference AS
	SELECT
		a.product_group_name,
		t.sales_channel_id,
		CASE WHEN sales_channel_id = 1 THEN 'Offline' ELSE 'Online' END AS channel,
		COUNT(*) AS units_sold,
		ROUND(AVG(price)::NUMERIC , 6) AS average_price
	FROM transactions t JOIN articles a
	ON t.article_id = a.article_id
	GROUP BY 1, 2, 3
	ORDER BY 1, 2;

SELECT * FROM mv_channel_product_preference;

-- Finding:
-- Online is the larger channel in every major product group except Socks & Tights (35% online).
-- Overall online share is ~70% of units.
-- Highest online share - Shoes (85%), Swimwear (84.5%), Garment Full body (80%), Nightwear (75%), Garment Lower body (75%).
-- Garment Upper body (12.6M units) is 67% online, Accessories is ~49%.
-- Online units are priced higher than offline in every major group with both channels
-- e.g. Shoes 0.041 vs 0.028, Accessories 0.019 vs 0.012, Full body 0.038 vs 0.030. 
-- The data does not show whether online baskets hold pricier items or fewer cheap ones.
-- Garment Upper, Lower and Full body together are ~73% of all units, so overall patterns are driven by clothing.
-- Very small groups (Cosmetic, etc) are under 0.1% of units; their shares (e.g. Items 6% online) are unreliable.
-- Offline units for Mar-Apr 2020 are missing (store closures), which slightly overstates online share.


-- Online Share by Age Group by Year

CREATE MATERIALIZED VIEW IF NOT EXISTS mv_online_share_by_age_year AS
	SELECT
		CASE
			WHEN c.age < 30 THEN 'Under 30'
			WHEN c.age BETWEEN 30 AND 45 THEN '30 - 45'
			ELSE 'Above 45'
		END AS age_group,
		EXTRACT(YEAR FROM t.t_dat)::INT AS year,
		COUNT(*) AS total_transactions,
		COUNT(*) FILTER (WHERE t.sales_channel_id = 2) AS online_transactions,
		ROUND(100.0 * COUNT(*) FILTER (WHERE t.sales_channel_id = 2) / COUNT(*), 1) AS online_prct
	FROM transactions t JOIN customers c 
	ON t.customer_id = c.customer_id
	WHERE c.age IS NOT NULL
	GROUP BY 1, 2;

SELECT * FROM mv_online_share_by_age_year;

-- Finding:
-- Online share rose in every age group from 2018 to 2020.
-- Under 30 - 68.0% (2018), 69.7% (2019), 72.7% (2020), (+4.7 points).
-- 30 - 45 - 70.8%, 73.3%, 76.2%, (+5.4 points), highest in every year.
-- Above 45 - 63.6%, 65.6%, 70.0%, (+6.4 points), largest rise but lowest share in every year.
-- The age ranking is stable across years (30-45 > Under 30 > Above 45), 
-- so the gap between groups narrowed slightly (30-45 vs Above 45 went from 7.2 to 6.2 points).
-- Above 45 group's 2019-2020 jump (+4.4 points) overlaps with the store closures (0 offline rows 20 Mar-1 May 2020).
-- 2018 (Sep-Dec) and 2020 (Jan-Sep) are partial years, so compare shares across years, not volumes.
-- Before COVID (2018 to 2019) growth was modest and similar across groups (+1.7 to +2.5 points).


-- 6. Dead Stock / One-Hit Wonder Products

-- Business Question: 
-- Which products were bought once and never again (signs of trend items or poor repeats)?


-- Article Purchase Frequency

CREATE MATERIALIZED VIEW IF NOT EXISTS mv_article_purchase_frequency AS
	WITH article_stats AS (
		SELECT 
			article_id,
			COUNT(*) AS total_purchases,
			COUNT(DISTINCT customer_id) AS unique_customers,
			COUNT(DISTINCT DATE_TRUNC('month', t_dat)) AS active_months,
			MIN(t_dat) AS first_sold,
			MAX(t_dat) AS last_sold,
			ROUND(AVG(price)::NUMERIC, 6) AS average_price
		FROM transactions 
		GROUP BY article_id
	)
	SELECT
		s.article_id,
		a.prod_name,
		a.product_group_name,
		a.colour_group_name,
		a.department_name,
		s.total_purchases,
		s.unique_customers,
		s.active_months,
		s.first_sold,
		s.last_sold,
		s.average_price
	FROM article_stats s JOIN articles a
	ON s.article_id = a.article_id;

SELECT COUNT(*) FROM mv_article_purchase_frequency;

SELECT * FROM mv_article_purchase_frequency
ORDER BY total_purchases DESC
LIMIT 10;

-- Finding:
-- 104,547 of 105,542 articles appear in transactions, so 995 articles were never sold.
-- The top 10 articles are basics - 8 of 10 are Black or White.
-- Jade HW Skinny Denim TRS leads with 50K purchases from 32K customers (~1.6 per customer),
-- its Black, Light Blue and Dark Blue versions are all in the top 10 (~107K purchases combined).
-- It launched in Nov 2018 and still overtook articles sold since Sep 2018.
-- Top items are active in 19-25 of the 25 months.
-- Prices of top sellers range from cheap basics (Tilly 0.008, socks 0.013) to mid-price denim (0.031-0.033).
-- The top 10 together are ~289K purchases, under 1% of the 31.8M total.
-- Several items last sold on 2020-09-21/22 (end of the data), so these are still active best sellers.


-- Dead Stock Candidates

-- Dead stock: items with very few purchases and short active period
-- Rule: total_purchases <= 5 OR active_months <= 1.

CREATE MATERIALIZED VIEW IF NOT EXISTS mv_dead_stock_candidates AS
	SELECT * 
	FROM mv_article_purchase_frequency
	WHERE total_purchases <= 5 OR active_months <= 1
	ORDER BY total_purchases;

SELECT * FROM mv_dead_stock_candidates;

-- Finding:
-- Articles with 1 purchase, 1 buyer and 1 active month are the extreme end of the dead stock list,
-- each sold once in the entire 2-year window.
-- Many items are colour variants of the same style (e.g. Tilly 7-p brief, Logg beanie, Aurora fancy sweater).
-- Seasonal and novelty items are common (e.g. Halloween masks and headbands, Xmas sweaters, Santa packs).
-- Departments flagged "Inactive From S1/S5/S6" (discontinued) also appear.
-- Some expensive items sold once (e.g. Woven Premium at 0.42, ARTIC puffer jacket at 0.34).
-- Caveat - the rule also catches recent launches and start-of-data stock, which are separated below.

-- Size of the list and how much is recent launches

SELECT COUNT(*) AS candidates,
       COUNT(*) FILTER (WHERE first_sold >= '2020-07-01') AS launched_last_3_months,
       COUNT(*) FILTER (WHERE total_purchases = 1) AS sold_once
FROM mv_dead_stock_candidates;

-- Finding:
-- 16,511 articles (15.8% of the 104,547 articles sold) meet the dead stock rule.
-- 4,491 of them (27%) sold exactly once in the whole 2-year window.
-- 3,822 (23%) were first sold since Jul 2020 (recent launches with little time to sell).
-- Excluding recent launches leaves about 12,700 candidates (~12% of sold articles).
-- Excluding the Sep-Oct 2018 start-of-data group as well leaves about 6,800.
-- The 995 articles that were never sold are not in this list.

-- Candidates by product group

SELECT product_group_name, COUNT(*) AS candidates
FROM mv_dead_stock_candidates
GROUP BY 1 ORDER BY 2 DESC;

-- Finding:
-- Garment Upper body has the most candidates (6,747, 41%), 
-- followed by Garment Lower body (3,020, 18%), Garment Full body (1,906, 12%) and Accessories (1,905, 12%).
-- Clothing (upper, lower, full body) is ~70% of all candidates.
-- Shoes (944), Underwear (788), Socks & Tights (510), Nightwear (363) and Swimwear (276) make up most of the rest.
-- Cosmetic, Items, Fun, Bags and other tiny groups have under 20 candidates each.
-- These are raw counts. Large groups have more articles, so a rate (candidates / articles in group) is needed to compare.

-- Candidates by department (top 10)

SELECT 
	department_name, 
	COUNT(*) 
FROM mv_dead_stock_candidates 
GROUP BY 1 
ORDER BY 2 DESC 
LIMIT 10;

-- Finding:
-- Top department is Kids Girl Jersey Fancy (565, 3.4% of candidates), top 10 together hold about 24% (3,982).
-- Six of the top 10 by count are children's or baby departments (2,254, ~14%), the rest are Ladieswear and Divided departments.
-- Counts are raw - large departments have more articles, a rate check is needed before naming any department worst.

-- Candidates by first sold month

SELECT 
	TO_CHAR(first_sold,'YYYY-MM') AS month, 
	COUNT(*) 
FROM mv_dead_stock_candidates 
GROUP BY 1 
ORDER BY 1;

SELECT COUNT(*) FROM mv_dead_stock_candidates
WHERE first_sold >= '2018-11-01' AND first_sold < '2020-07-01';

-- Finding:
-- Candidates cluster at both ends of the window.
-- Sep-Oct 2018 holds 5,847 candidates (35%), and Sep 2018 is only a partial month.
-- Jul-Sep 2020 holds 3,822 candidates (23%), with 2,695 in Sep 2020 alone (16%).
-- Nov 2018 to Jun 2020 holds 6,842 candidates (41%), mostly 180-450 per month
-- with higher months in Nov-Dec 2018 (770, 657) and Apr 2020 (660).


-- Top Performers

-- Top performers: consistently selling items
-- Rule: active_months >= 12 AND total_purchases >= 100.

CREATE MATERIALIZED VIEW IF NOT EXISTS mv_top_performers AS
	SELECT *
	FROM mv_article_purchase_frequency
	WHERE active_months >= 12 AND total_purchases >= 100
	ORDER BY total_purchases DESC;

SELECT * FROM mv_top_performers LIMIT 20;

-- Share of sales held by the top performers

SELECT 
	COUNT(*) AS top_articles,
    SUM(total_purchases) AS purchases,
    ROUND(
			100.0 * SUM(total_purchases) /
		    (SELECT SUM(total_purchases) FROM mv_article_purchase_frequency), 1
		) AS prct_of_purchases
FROM mv_top_performers;

-- Finding:
-- 17,473 articles (16.7% of 104,547 articles sold) account for 17.2M purchases, 54% of all purchases.
-- This is about the same size as the raw dead stock list (16,511, 15.8%).
-- Average ~980 purchases per top performer vs ~170 for the other 87K articles (~6x).
-- Black dominates the top 20 (15 of 20), followed by White (2).
-- By product group, Lower body leads (9 of 20), followed by Upper body (5) and Socks & Tights (3).
-- Jade HW Skinny Denim TRS appears three times (Black, Light Blue, Dark Blue).
-- Top 20 are active in 17-25 of the 25 months.
-- Tilda tank (launched Mar 2019) and SUPREME RW tights (May 2019) reached the top 20 in under two years.
-- Prices range from 0.0056 (Tilda tank) to 0.048 (blazer).
-- Contrast with dead stock - the best seller (Jade Black, 50,287 purchases) vs ~6.8K likely failed articles (16.5K raw candidates).