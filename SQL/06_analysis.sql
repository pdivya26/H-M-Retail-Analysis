-- ==============================
-- ANALYSIS & INSIGHTS
-- ==============================


-- Data covers roughly late Sept 2018 to late Sept 2020, so 2018 and 2020 are partial years.
-- All price and revenue values are a normalised price index, not currency.


-- 1. High Volume vs High Value Age Group

-- Business Question: 
-- Is the age group that buys the most also the age group that spends the most per customer? 

SELECT 
	age_group,
	total_transactions,
	unique_customers,
	avg_transactions_per_customer,
	avg_transaction_value AS avg_item_price_index,
	revenue_per_customer
FROM mv_customer_age_behavior
ORDER BY CASE age_group
		WHEN 'Under 21' THEN 1
		WHEN '21 - 30' THEN 2
		WHEN '31 - 40' THEN 3
		WHEN '41 - 50' THEN 4
		WHEN '51 - 60' THEN 5
		WHEN 'Above 60' THEN 6
		ELSE 7
	END;

-- Finding:
-- 21-30 is the biggest group (13.5M transactions, 509k customers), but 31-40 earns slightly
-- more per customer (0.75 vs 0.72) and buys more often (26.8 vs 26.4 transactions per customer).
-- Under 21 and Above 60 are low on value per customer (0.28 and 0.46), though older
-- customers pay the highest average item price (0.031 vs 0.024 for Under 21).

-- Why it matters?:
-- Volume is concentrated in 21-30, but value per customer peaks at 31-40,
-- so transaction count alone overstates the importance of the youngest adult group (21 - 30).

-- Business Implication:
-- Judge campaigns by revenue per customer, give 31 - 40 group equal focus to 21 - 30 group, and test premium offers for 60+.

-- Caveat:
-- The gap between 21-30 and 31-40 is small (about 3%), so it is "comparable, slightly higher" rather than "significantly higher". 
-- Unknown age is only 15.8k customers, hence excluded from conclusions.


-- 2. Effect of Club Membership on Customer Behavior

-- Business Question: 
-- Do active club members and non-members actually buy differently, or is the membership program not making a measurable difference?

SELECT 
	club_member_status AS membership,
	SUM(unique_customers) AS customers,
	SUM(total_transactions) AS transactions,
	ROUND(SUM(total_transactions)::NUMERIC / SUM(unique_customers), 2) AS avg_orders_per_customer,
	ROUND(SUM(total_revenue)::NUMERIC / SUM(total_transactions), 6) AS avg_item_price_index,
	ROUND(SUM(total_revenue)::NUMERIC / SUM(unique_customers), 4) AS revenue_per_customer
FROM mv_membership_behavior
GROUP BY club_member_status
ORDER BY revenue_per_customer DESC;

-- Finding:
-- ACTIVE members are 93% of buyers (1.26M customers) and clearly out-buy PRE-CREATE,
-- 24.6 vs 7.1 orders per customer (about 3.5x) and 0.68 vs 0.22 revenue per customer (about 3x).
-- Average item price is almost the same across groups (0.028 vs 0.030), 
-- so the gap comes from purchase frequency, not what they spend per item.
-- LEFT CLUB (0.55 per customer) still sits closer to ACTIVE than to non-members.

-- Why it matters?:
-- Membership goes with much higher buying frequency, but nearly all customers are already ACTIVE,
-- so the program may be attracting loyal buyers rather than creating them.

-- Business Implication:
-- Convert PRE-CREATE customers (92k) into ACTIVE with a first-purchase incentive, and run a win-back offer for LEFT CLUB.

-- Caveat:
-- LEFT CLUB has only 466 customers and UNKNOWN about 6k, so treat them as indicative only.
-- The data shows association, not proof that membership causes higher spend.


-- 3. Online Channel Growth — Who Is Actually Shifting?

-- Business Question:
-- Online sales grew overall. But is that growth coming from all age groups equally, or is it concentrated in specific segments? 
-- Is H&M digitizing across its customer base or only acquiring new digital-native customers?


SELECT 
	age_group,
	year,
	total_transactions,
	online_transactions,
	online_prct
FROM mv_online_share_by_age_year
ORDER BY CASE age_group
	WHEN 'Under 30' THEN 1
	WHEN '30 - 45' THEN 2
	WHEN 'Above 45' THEN 3
	ELSE 4
END, year;

SELECT month, online_share_prct
FROM mv_channel_trend
WHERE month IN ('2020-02','2020-03','2020-04','2020-05','2020-06')
ORDER BY month;

-- Finding:
-- Online share rose in every age group between 2018 and 2020, and the shift was broad, not youth-led.
-- Above 45 gained the most (63.6% to 70.0%, +6.4 pts), ahead of 30-45 (+5.4) and Under 30 (+4.7).
-- 30-45 is the most online group in every year (76.2% in 2020), while Above 45 stays the least online.
-- Online share was already rising from 2018 to 2019 in all groups (+1.7 to +2.5 pts), before COVID.

-- Why it matters?:
-- Online is not only a young-customer channel, since the Above 45 group's online share rose the most (+6.4 pts).
-- Store closures in 2020 temporarily pushed online share up overall, which inflates the 2020 rise in every age group.

-- Business Implication:
-- Extend online campaigns, site experience and delivery options to the Above 45 group, 
-- and track whether these customers stay online after stores reopen. 
-- Keep in-store service for the Above 45 customers who still buy offline (about 35% in 2019, 30% in 2020).

-- Caveat:
-- The 2020 figures include the COVID closure period - 
-- online share was 67.6% (Feb), 85.3% (Mar), 100% (Apr), then fell back to 71.2% (May) and 66.5% (Jun),
-- so the 2020 increase is inflated by a temporary effect and should not be read as a permanent behaviour change.


-- 4. Repeat Purchase Problem by Product Category

-- Business Question:
-- Which product categories have customers buying once and never buying from that category again? 
-- High first-purchase but low repeat suggests a category that attracts but does not retain.


WITH customer_category AS (
	SELECT 
		a.product_group_name, 
		t.customer_id,
		COUNT(*) AS purchases
	FROM transactions t JOIN articles a
	ON t.article_id = a.article_id
	GROUP BY a.product_group_name, t.customer_id
)

SELECT
	product_group_name,
	COUNT(*) AS total_buyers,
	COUNT(*) FILTER(WHERE purchases > 1) AS repeat_buyers,
	ROUND(100.0 * COUNT(*) FILTER(WHERE purchases > 1) / COUNT(*), 1) AS repeat_buyer_prct
FROM customer_category
GROUP BY product_group_name
ORDER BY total_buyers DESC;

-- Finding:
-- Repeat rates are highest in core clothing - Upper body (83.9% of 1.09M buyers), Swimwear (83.6%) and Lower body (78.5%). 
-- Shoes (52.8%), Socks & Tights (54.1%) and Nightwear (44.7%) have large buyer bases but customers return to them far less often.
-- Accessories (60.9%, 491k buyers) sit in the middle.

-- Why it matters?:
-- Clothing basics bring customers back to the same category, 
-- while shoes, nightwear and accessories behave more like occasional purchases.

-- Business Implication:
-- Use post-purchase emails and bundles to lift repeat in Shoes, Nightwear and Accessories,
-- and use basics (Upper/Lower body) as the traffic driver for repeat visits.

-- Caveat:
-- Bags, Items, Cosmetic, Furniture, Stationery, Interior textile, Fun and similar groups
-- have under 7k buyers (some under 100), so their rates are noisy and excluded from conclusions.
-- Repeat means 2+ purchases in the same product group over the 2-year window, 
-- so groups with high-frequency items (basics) are naturally favoured.


-- 5. Price Band That Drives Volume vs Revenue

-- Business Question:
-- Is H&M making most of its revenue from cheap items sold in huge volumes, 
-- or from mid to high priced items sold less often? This tells whether H&M competes on volume or value.


SELECT 
	price_band,
	units_sold,
	volume_prct,
	total_revenue,
	revenue_prct,
	ROUND(revenue_prct - volume_prct, 1) AS prct_difference
FROM mv_price_band_analysis
ORDER BY price_band;

-- Finding:
-- Mid is the largest band by units (30.3%) and revenue (32.3%), so it is the core of the business.
-- Budget is 25.2% of units but only 9.6% of revenue (-15.6 pts), and Low-Mid is also under-earning (-7.3 pts).
-- Mid-High and Premium together are 21% of units but 41.7% of revenue (+9.4 and +11.3 pts).

-- Why it matters?:
-- Revenue depends far more on mid and higher priced items than on cheap, high-volume ones.
-- Budget fills a quarter of the unit count but adds little to revenue.

-- Business Implication:
-- Protect and grow the Mid to Premium assortment, and treat Budget as a traffic driver rather than a revenue driver.
-- Review whether Budget and Low-Mid margins justify their shelf space.


-- 6. Fashion News Subscribers — Engagement vs Purchase

-- Business Question:
-- Customers who opted into fashion news emails — do they actually buy more, or are they just subscribed and ignoring? 
-- And which frequency (Regular vs Monthly) produces better buying behavior?


SELECT 
	fashion_news_frequency,
	SUM(unique_customers) AS customers,
	SUM(total_transactions) AS transactions,
	ROUND(SUM(total_transactions)::NUMERIC / SUM(unique_customers), 2) AS orders_per_customer,
	ROUND(SUM(total_revenue)::NUMERIC / SUM(total_transactions), 6) AS avg_item_price_index,
	ROUND(SUM(total_revenue)::NUMERIC / SUM(unique_customers), 4) AS revenue_per_customer
FROM mv_membership_behavior
GROUP BY fashion_news_frequency
ORDER BY orders_per_customer DESC;

-- Finding:
-- Customers on Regularly news buy far more often than those with NONE: 28.7 vs 20.5 orders per customer,
-- and earn 0.79 vs 0.57 revenue per customer (about 38% higher).
-- Average item price is nearly identical for Regularly and NONE (0.028 each), so the gap comes from
-- purchase frequency, not spend per item.
-- Regularly subscribers are 473k customers (about 35% of buyers), NONE is 888k.

-- Why it matters?:
-- Subscribing to regular fashion news goes with noticeably higher buying frequency,
-- but the data shows association only, since already-engaged customers may be the ones who opt in.

-- Business Implication:
-- Grow the Regularly subscriber base (for example, a sign-up prompt at checkout) and test
-- whether sending news to the NONE group lifts their purchase frequency.

-- Caveat:
-- Monthly has only 840 customers, so its lower figures (12.3 orders, 0.31 revenue per customer)
-- are indicative only and do not support a conclusion about monthly vs regular frequency.
-- Subscription status is a snapshot, so we cannot say whether emails caused the extra purchases.


-- 7. Seasonal Patterns Are Not Universal Across Categories

-- Business Question:
-- Everyone assumes December is peak and summer is slow. 
-- But does that apply to all product categories equally, or do different categories have different seasonal peaks?


SELECT 
	product_group_name,
	(ARRAY_AGG(month_name ORDER BY units_sold DESC))[1] AS peak_month,
	MAX(units_sold) AS peak_units,
	(ARRAY_AGG(month_name ORDER BY units_sold))[1] AS lowest_month,
	MIN(units_sold) AS lowest_units
FROM mv_category_seasonality
GROUP BY product_group_name
ORDER BY SUM(units_sold) DESC;

-- Finding:
-- Seasonality differs sharply by category. 
-- Swimwear peaks in June (545k) and is lowest in November (32k), a roughly 17x gap.
-- Full body (dresses etc.) also peaks in June (576k) and is lowest in January.
-- Accessories, Socks & Tights and Nightwear peak in Nov-Dec -
-- Accessories 173k in Dec, Socks & Tights 90k in Dec, Nightwear 48k in Nov. Shoes peak in June.
-- Upper body is fairly flat with a mild autumn lean
-- (Sep 1.28M and Oct 1.26M highest).
-- Upper body and Underwear are the flattest (peak is only about 1.4-1.5x the lowest month).
-- Lower body varies more (peak 1.8x the lowest).

-- Why it matters?:
-- There is no single seasonal peak. Summer (June) drives swimwear, dresses, lower body and shoes,
-- while autumn and winter drive accessories, socks and nightwear, so one overall seasonality curve misleads.

-- Business Implication:
-- Plan stock and campaigns by category - build up swimwear, dresses, lower body and shoes before May-June,
-- and accessories, socks and nightwear before November.

-- Caveat:
-- Apr-May 2020 is affected by COVID closures. 
-- Small categories (Bags, Cosmetic, Furniture, etc.) are excluded because their volumes are too low.


-- 8. Customer Count and Revenue Contribution Gap by RFM Segment

-- Business Question:
-- Champions are a small group. 
-- How small exactly, and how much of the revenue would H&M lose if they churned? 
-- This is a business risk insight.


SELECT
	rfm_segment,
	customer_count,
	prct_of_customer,
	total_monetary,
	prct_of_revenue
FROM mv_rfm_segment_summary
ORDER BY total_monetary DESC;

-- Finding:
-- Champions are 10.8% of customers (147k) but bring 39.5% of revenue (about 3.7x their share).
-- Champions and Loyal Customers together are 32.5% of customers but 69.9% of revenue.
-- Lost is the largest segment by headcount (29.6%, 404k) yet contributes only 5.4% of revenue.
-- Cant Lose Them (4.5% of customers, 5.4% of revenue) and At Risk (4.2%, 2.6%) are small but were valuable buyers.

-- Why it matters?:
-- Revenue is concentrated in about a third of customers. 
-- Losing even a fraction of Champions would hurt far more than losing the same number of Lost customers.

-- Business Implication:
-- Protect Champions and Loyal Customers with early access and rewards, run a targeted win-back for Cant Lose Them and At Risk (high past value).
-- Keep win-back for Lost low-cost since each Lost customer is worth little (about 0.12 per customer vs 2.38 for Champions).

-- Caveat:
-- Segments come from NTILE quintile scores, so groups are relative to this dataset, not absolute. Segment rules are self-defined.
-- The Lost group (29.6%) is large partly because the dataset covers two years, so many customers bought only once or twice early on. 