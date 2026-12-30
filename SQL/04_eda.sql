-- ==============================
-- EXPLORATORY DATA ANALYSIS
-- ==============================


-- 1. Sales Volume Overview


-- Overall summary

SELECT
	COUNT(*) AS total_transactions, 
	COUNT(DISTINCT customer_id) AS unique_customers,
	COUNT(DISTINCT article_id) AS unique_articles,
	MIN(t_dat) AS start_date,
	MAX(t_dat) AS end_date,
	ROUND(SUM(price)::NUMERIC, 2) AS total_revenue_index
FROM transactions;

-- Finding:
-- Total 31,788,324 transactions over approximately 2 years (2018-09-20 to 2020-09-22)
-- 1,362,281 unique customers who made at least one purchase
-- Out of total 1,371,980 registered customers, ~9,699 customers never made a purchase.
-- 104,547 unique articles were sold
-- Out of total 105,542 articles, ~995 articles were never purchased — potential dead stock candidates.
-- Total Revenue Index: 884,645.98 (normalized, not actual currency)


-- Transactions per year

SELECT
	EXTRACT(YEAR FROM t_dat) AS year,
	COUNT(*) AS total_transactions,
	COUNT(DISTINCT customer_id) AS unique_customers,
	ROUND(SUM(price)::NUMERIC, 2) AS revenue
FROM transactions
GROUP BY year
ORDER BY year;

-- Finding:
-- 2018 had a total of 4,411,262 transactions, 581,186 unique customers, revenue index of 130,873.96
-- 2018 data starts from September 20 — only ~3.5 months of data,
-- so lower numbers are expected and not comparable directly to full years.
-- 2019 had a total of 16,396,930 transactions, 976,801 unique customers, revenue index of 455,604.88
-- 2019 is the only complete full year.
-- 2020 had a total of 10,980,132 transactions, 862,724 unique customers, revenue index of 298,167.14
-- 2020 data ends at September 22 — only ~9 months of data.
-- Also potentially impacted by COVID-19 disruptions in early-mid 2020.
-- Direct year-over-year comparison is misleading due to partial years.
-- For trend analysis, monthly comparisons are more reliable than annual totals.


-- 2. Customer Distribution


-- Age group distribution

SELECT
	CASE
		WHEN age < 21 THEN 'Under 21'
		WHEN age BETWEEN 21 AND 30 THEN '21 - 30'
		WHEN age BETWEEN 31 AND 40 THEN '31 - 40'
		WHEN age BETWEEN 41 AND 50 THEN '41 - 50'
		WHEN age BETWEEN 51 AND 60 THEN '51 - 60'
		WHEN age > 60 THEN 'Above 60'
		ELSE 'Unknown'
	END AS age_group,
	COUNT(*) AS customer_count,
	ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER(), 2) AS customer_prct
FROM customers
GROUP BY age_group
ORDER BY customer_count DESC;

-- Finding:
-- 21-30 is the dominant age group at 37.35% (512,397 customers),
-- nearly 2.5x larger than any other single age group.
-- H&M's customer base is heavily skewed toward young adults.
-- 31-40 (15.38%), 41-50 (15.81%), and 51-60 (15.30%) are remarkably
-- similar in size, forming a stable middle-aged block (~46% combined).
-- Under 21 is only 9.24% (126,779) — smaller than expected for a fast fashion brand.
-- Above 60 is the smallest known segment at 5.77% (79,216).
-- 15,861 (1.16%) Unknown - age not captured, excluded from age-specific analysis.


-- Club membership status distribution

SELECT 
	club_member_status,
	COUNT(*) AS customer_count,
	ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER(), 2) AS customer_percent
FROM customers
GROUP BY club_member_status
ORDER BY customer_count DESC;

-- Finding:
-- Vast majority of customers are ACTIVE members at 92.75% (1,272,491).
-- PRE-CREATE accounts for 6.78% (92,960) — these are accounts created
-- but not yet become active club members.
-- LEFT CLUB is negligible at 0.03% (467) — accounts that have left the club,
-- indicating very low churn from the program.
-- 0.44% of customers have an UNKNOWN membership status.
-- The membership base is overwhelmingly active
-- Membership alone will not be a strong differentiator in customer behavior analysis.


-- Fashion news frequency distribution

SELECT 
	fashion_news_frequency,
	COUNT(*) AS customer_count,
	ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER(), 2) AS customer_percent
FROM customers
GROUP BY fashion_news_frequency
ORDER BY customer_count DESC;

-- Finding:
-- There are only three distinct values NONE, Regularly, Monthly.
-- 65.14% (893,722) of customers do not subscribe to fashion news emails.
-- 34.80% (477,416) receive fashion news regularly.
-- Only 0.06% (842) receive it monthly — a negligible segment.
-- Roughly 1 in 3 customers is actively engaged with fashion news communication
-- which is a reasonable email engagement rate.


-- 3. Product Distribution


-- Product group distribution

SELECT
	product_group_name,
	COUNT(*) AS article_count
FROM articles
GROUP BY product_group_name
ORDER BY article_count DESC;

-- Finding:
-- 105,542 articles across 18 product groups.
-- Garment Upper Body dominates the catalog at 42,741 articles (40.5%),
-- followed by Garment Lower Body (19,812) and Garment Full Body (13,292).
-- Core garment categories (upper, lower, full body) together account for
-- ~72% of the entire product catalog.
-- Accessories (11,158) is the largest non-garment category.
-- Several niche categories have very few articles:
-- Furniture (13), Stationery (5), Fun (2) — H&M sells beyond just fashion.
-- Unknown: 121 articles with unclassified product group.
-- Underwear/nightwear (54) appears to be a duplicate/legacy category - 
-- alongside the separate Underwear (5,490) and Nightwear (1,899) groups.
-- Catalog is heavily garment-focused.
-- Non-fashion categories (Furniture, Stationery, Cosmetic) are minimal
-- and may behave differently in sales analysis.


-- Department distribution

SELECT COUNT(DISTINCT department_name) AS total_departments
FROM articles;

-- Finding:
-- Articles span a large number of departments (250).

SELECT
	department_name,
	COUNT(*) AS article_count
FROM articles
GROUP BY department_name
ORDER BY article_count DESC;

-- Finding:
-- Top departments by article count are Jersey (4,604), Knitwear (3,503),
-- Trouser (3,462), Dress (3,441) and Jersey Fancy (3,156).
-- Department is a more granular classification than product group —
-- multiple departments roll up into each product group.
-- This confirms the granularity of this dimension.


-- Colour group distribution

SELECT 
	colour_group_name,
	COUNT(*) AS article_count
FROM articles
GROUP BY colour_group_name
ORDER BY article_count DESC;

-- Finding:
-- 49 distinct colour groups in the catalog.
-- Black dominates significantly with 22,670 articles — more than double
-- the second largest colour (Dark Blue at 12,171).
-- Top 5 colours: Black, Dark Blue, White, Light Pink, Grey
-- account for the majority of the catalog.
-- Neutral/dark tones (Black, Dark Blue, White, Grey, Beige variants)
-- dominate H&M's product catalog, consistent with fast fashion basics strategy.
-- Unknown: 28 articles with unclassified colour — negligible.


-- 4. Transaction Distribution


-- Transactions by day of week (do weekends drive more sales?)

SELECT
	TO_CHAR(t_dat, 'Day') AS day_name,
	EXTRACT(DOW FROM t_dat) AS day_num,
    COUNT(*) AS transaction_count
FROM transactions
GROUP BY day_name, day_num
ORDER BY day_num;

-- Finding:
-- Transaction volume is relatively consistent across all days (4M+ each).
-- Weekend (Saturday) has the highest volume at 5,049,500.
-- Mid-week - Thursday (4,860,595) and Wednesday (4,842,821) also show elevated activity
-- Sunday has the lowest volume at 4,033,592 despite being a weekend day.
-- No single day dominates overwhelmingly
-- H&M sees steady purchase activity throughout the week, not a strong weekend spike.


-- Monthly transaction volume across full period

SELECT
	TO_CHAR(t_dat, 'YYYY-MM') AS month,
    COUNT(*) AS transaction_count,
	COUNT(DISTINCT customer_id) AS unique_customers
FROM transactions
GROUP BY month
ORDER BY month;

-- Finding:
-- 2018 data starts from September — partial year, counts expected to be lower.
-- 2019 shows a clear seasonal pattern 
-- A strong peak in Jun (1,906,202) and Jul (1,807,494), dip in Aug-Sep, relatively stable Oct-Dec.
-- Jun-Jul 2019 are the highest transaction months in the entire dataset.
-- 2020 follows a similar seasonal shape but at lower volumes overall.
-- Notable drop in early 2020 - Jan (1,076,354) → Feb (1,001,859) → Mar (1,047,752)
-- likely reflecting COVID-19 impact on purchasing behavior.
-- Recovery visible from Apr-2020 onwards, with Jun-2020 (1,764,507) nearly matching Jun-2019 (1,906,202).
-- Sep-2020 (798,269) is low but expected — partial month (data ends Sep 22).
-- Summer (Jun-Jul) is consistently the peak period,
-- contrary to the common assumption that December is retail's peak.

-- Price distribution buckets

SELECT 
	CASE
		WHEN price < 0.01 THEN ' Very Low (<0.01)'
		WHEN price BETWEEN 0.01 AND 0.03 THEN 'Low (0.01 - 0.03)'
		WHEN price BETWEEN 0.03 AND 0.05 THEN 'Mid (0.03 - 0.05)'
		WHEN price BETWEEN 0.05 AND 0.10 THEN 'High (0.05 - 0.10)'
		ELSE 'Very High (>0.10)'
	END AS price_band,
	COUNT(*) AS transaction_count,
	ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER(), 2) AS price_percent
FROM transactions
GROUP BY price_band
ORDER BY transaction_count DESC;

-- Finding:
-- Low price band (0.01-0.03) dominates at 52.73% of all transactions —
-- more than half of all purchases fall in this range.
-- Mid band (0.03-0.05) accounts for 25.61% — second largest segment.
-- Together Low and Mid account for ~78% of all transactions,
-- confirming H&M competes primarily in the budget to mid price range.
-- High band (0.05-0.10) accounts for 10.73%.
-- Very Low (<0.01) is 9.93% — likely accessories, socks, or basic items.
-- Very High (>0.10) is only 1% (318,629 transactions) 
-- Premium items are a negligible part of H&M's transaction volume.
-- H&M is predominantly a budget to mid-range retailer by transaction volume.