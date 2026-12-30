-- ==============================
-- DATA CLEANING
-- ==============================


-- 1. NULL VALUE ANALYSIS 

-- Check and handle nulls in articles

SELECT
    COUNT(*) AS total_rows,
    COUNT(*) FILTER (WHERE article_id IS NULL) AS article_id_nulls,
    COUNT(*) FILTER (WHERE product_code IS NULL) AS product_code_nulls,
    COUNT(*) FILTER (WHERE prod_name IS NULL) AS prod_name_nulls,
    COUNT(*) FILTER (WHERE product_type_no IS NULL) AS product_type_no_nulls,
    COUNT(*) FILTER (WHERE product_type_name IS NULL) AS product_type_name_nulls,
    COUNT(*) FILTER (WHERE product_group_name IS NULL) AS product_group_name_nulls,
    COUNT(*) FILTER (WHERE graphical_appearance_no IS NULL) AS graphical_appearance_no_nulls,
    COUNT(*) FILTER (WHERE graphical_appearance_name IS NULL) AS graphical_appearance_name_nulls,
    COUNT(*) FILTER (WHERE colour_group_code IS NULL) AS colour_group_code_nulls,
    COUNT(*) FILTER (WHERE colour_group_name IS NULL) AS colour_group_name_nulls,
    COUNT(*) FILTER (WHERE perceived_colour_value_id IS NULL) AS perceived_colour_value_id_nulls,
    COUNT(*) FILTER (WHERE perceived_colour_value_name IS NULL) AS perceived_colour_value_name_nulls,
    COUNT(*) FILTER (WHERE perceived_colour_master_id IS NULL) AS perceived_colour_master_id_nulls,
    COUNT(*) FILTER (WHERE perceived_colour_master_name IS NULL) AS perceived_colour_master_name_nulls,
    COUNT(*) FILTER (WHERE department_no IS NULL) AS department_no_nulls,
    COUNT(*) FILTER (WHERE department_name IS NULL) AS department_name_nulls,
    COUNT(*) FILTER (WHERE index_code IS NULL) AS index_code_nulls,
    COUNT(*) FILTER (WHERE index_name IS NULL) AS index_name_nulls,
    COUNT(*) FILTER (WHERE index_group_no IS NULL) AS index_group_no_nulls,
    COUNT(*) FILTER (WHERE index_group_name IS NULL) AS index_group_name_nulls,
    COUNT(*) FILTER (WHERE section_no IS NULL) AS section_no_nulls,
    COUNT(*) FILTER (WHERE section_name IS NULL) AS section_name_nulls,
    COUNT(*) FILTER (WHERE garment_group_no IS NULL) AS garment_group_no_nulls,
    COUNT(*) FILTER (WHERE garment_group_name IS NULL) AS garment_group_name_nulls,
    COUNT(*) FILTER (WHERE detail_desc IS NULL) AS detail_desc_nulls
FROM articles;

-- Finding: 
-- Articles consists of total 105,542 rows
-- All structural columns are complete: no nulls in article_id, product identifiers,
-- colour, department, index, section, or garment group fields.
-- Only exception: detail_desc has 416 nulls (~0.39% of articles).
-- These are free-text product descriptions — not used in any numerical analysis.
-- No cleaning action required.


-- Check and handle nulls in customers

SELECT
    COUNT(*) AS total_rows,
    COUNT(*) FILTER (WHERE customer_id IS NULL) AS customer_id_nulls,
    COUNT(*) FILTER (WHERE FN IS NULL) AS fn_nulls,
    COUNT(*) FILTER (WHERE Active IS NULL) AS active_nulls,
    COUNT(*) FILTER (WHERE club_member_status IS NULL) AS club_member_status_nulls,
    COUNT(*) FILTER (WHERE fashion_news_frequency IS NULL) AS fashion_news_frequency_nulls,
    COUNT(*) FILTER (WHERE age IS NULL) AS age_nulls,
    COUNT(*) FILTER (WHERE postal_code IS NULL) AS postal_code_nulls
FROM customers;

-- Finding: 
-- Customers (1,371,980 rows)
-- customer_id, postal_code are fully complete, no nulls.
-- FN: 895,050 nulls (~65%). Distinct values are NULL and 1.0 — binary flag.
-- Active: 907,576 nulls (~66%). Distinct values are NULL and 1.0 — binary flag.
-- NULL means flag not set (false) / not active.
-- club_member_status: 6,062 nulls (~0.4%). 
-- Known values: ACTIVE (1,272,491), PRE-CREATE (92,960), LEFT CLUB (467). Nulls treated as 'UNKNOWN'.
-- fashion_news_frequency: 16,009 nulls (~1.2%). 
-- Known values: NONE (877,711), Regularly (477,416), Monthly (842), 
-- None (2) — likely data entry inconsistency, treat same as NONE. 
-- Nulls treated as 'NONE'.
-- age: 15,861 nulls (~1.2%). Customers are real and have transactions.
-- Exclude from age-specific queries - not to be dropped.

-- Fill null FN values with 0 - flag not set or false

UPDATE customers
SET FN = 0
WHERE FN IS NULL;

-- Fill null Active values with 0 - flag not set or false

UPDATE customers
SET Active = 0
WHERE Active IS NULL;

-- Fill null club member status values with UNKNOWN

UPDATE customers
SET club_member_status = 'UNKNOWN'
WHERE club_member_status IS NULL;

-- Fill null fashion news frequency values with NONE

UPDATE customers
SET fashion_news_frequency = 'NONE'
WHERE fashion_news_frequency IS NULL OR fashion_news_frequency = 'None';

-- Check and handle nulls in transactions

SELECT
    COUNT(*) AS total_rows,
    COUNT(*) FILTER (WHERE t_dat IS NULL) AS t_dat_nulls,
    COUNT(*) FILTER (WHERE customer_id IS NULL) AS customer_id_nulls,
    COUNT(*) FILTER (WHERE article_id IS NULL) AS article_id_nulls,
    COUNT(*) FILTER (WHERE price IS NULL) AS price_nulls,
    COUNT(*) FILTER (WHERE sales_channel_id IS NULL) AS sales_channel_id_nulls
FROM transactions;

-- Finding: 
-- Transactions (31,788,324 rows)
-- All columns are fully complete - zero nulls 
-- No cleaning action required.


-- 2. OUTLIER AND DATA QUALITY CHECK

-- Age Distribution

SELECT 
	MIN(age) AS min_age,
	MAX(age) AS max_age,
	ROUND(AVG(age), 1) AS avg_age,
	PERCENTILE_CONT(0.5) WITHIN GROUP(ORDER BY age) AS median_age
FROM customers
WHERE age IS NOT NULL;

-- Finding: 
-- All values fall within reasonable human age range (16-99).
-- No extreme outliers detected.
-- Average (36.4) is higher than median (32), indicating right skew —
-- more younger customers but a tail of older ones pulling the average up.
-- No age cleaning needed.


-- Price Distribution

SELECT 
	MIN(price) AS min_price,
	MAX(price) AS max_price,
	ROUND(AVG(price)::NUMERIC, 6) AS avg_price,
	PERCENTILE_CONT(0.25) WITHIN GROUP(ORDER BY price) AS prct_25th,
	PERCENTILE_CONT(0.50) WITHIN GROUP(ORDER BY price) AS prct_50th,
	PERCENTILE_CONT(0.75) WITHIN GROUP(ORDER BY price) AS prct_75th
FROM transactions;

-- Finding: 
-- Prices are normalized (not actual currency) - these are relative price indices
-- H&M divided real prices by a constant before publishing this dataset.
-- It falls within the range 0.00001695 to 0.59152542
-- Average (0.027829) slightly exceeds median (0.02540678), mild right skew —
-- a small number of higher-priced items pulling the average up.
-- The 25th percentile is 0.01581356 and 75th percentile is 0.03388136
-- meaning approximately 25% and 75% of transactions have a price at or below these values.
-- IQR is 0.01807 (P75 - P25) - the middle 50% of transactions fall in a narrow band,
-- indicating most purchases are clustered in a similar price range.
-- No zero or negative prices exist
-- Treat price as a relative index (Revenue Index)


-- Transaction date range check

SELECT 
	MIN(t_dat) AS earliest, 
	MAX(t_dat) AS latest 
FROM transactions;

-- Finding:
-- Transaction dates range from 2018-09-20 to 2020-09-22.
-- The dataset contains approximately two years of transaction history.
-- No missing dates were found in the initial null analysis.


-- Sales channel check

SELECT 
	sales_channel_id, 
	COUNT(*) AS count
FROM transactions
GROUP BY sales_channel_id;

-- Finding:
-- There are two sales channels: 
-- 1 (Offline) and 2 (Online) with 9,408,462 and 22,379,862 transactions respectively
-- Channel 2 accounts for the larger share of transactions.
-- No missing values were found in sales_channel_id.


-- 3. REFERENTIAL INTEGRITY

-- Transactions referencing customer_ids which are not in the customers table

SELECT COUNT(DISTINCT t.customer_id) AS orphan_transactions
FROM transactions t LEFT JOIN customers c 
USING(customer_id)
WHERE c.customer_id IS NULL;

-- Finding:
-- There are 0 orphan transactions.
-- Every transaction has a matching customer_id in the customers table.
-- Therefore, the customer relationship is complete and no transaction
-- records need to be removed or corrected due to missing customers.


-- Transactions referencing article_ids which are not in the articles table

SELECT COUNT(DISTINCT t.article_id) AS orphan_articles
FROM transactions t LEFT JOIN articles a
USING(article_id)
WHERE a.article_id IS NULL;

-- Finding:
-- There are 0 orphan article IDs.
-- Every article referenced in transactions exists in the articles table.
-- Therefore, the transaction-to-article relationship is complete.


-- 4. DUPLICATE CHECKS


-- Duplicate Transactions

SELECT 
    customer_id,
    article_id,
    t_dat,
    price,
    sales_channel_id,
    COUNT(*) AS cnt
FROM transactions
GROUP BY customer_id, article_id, t_dat, price, sales_channel_id
HAVING COUNT(*) > 1
ORDER BY cnt DESC;

-- Finding:
-- Multiple occurrences of same combinations were found
-- with a maximum of 569 occurrences of one combination.
-- These are duplicate combinations under the selected grouping, 
-- but they are not necessarily erroneous records.
-- These repeated records may represent multiple purchases rather than data errors.
-- The transaction records will be retained unless there is evidence that they are erroneous.


-- Duplicate Customers

SELECT customer_id, COUNT(*) AS cnt
FROM customers
GROUP BY customer_id
HAVING COUNT(*) > 1;

-- Finding:
-- No duplicate customer_id values were found.
-- Each customer_id appears exactly once in the customers table.
-- Therefore, no duplicate customer records were identified.


-- 5. CATEGORICAL TEXT CONSISTENCY


-- Whitespace / case duplicates in product type name

SELECT 
	DISTINCT product_type_name,
	product_type_no,
	COUNT(*)
FROM articles
GROUP BY 1, 2
ORDER BY 1;

-- Finding:
-- 3 product_type_name pairs had near-duplicate labels with different product_type_no codes:
-- Dog wear (521) / Dog Wear (231), Earring (70) / Earrings (508), Flat shoe (144) / Flat shoes (465).
-- Only 7 to 1,159 articles affected per label, so impact on analysis is minimal.
-- Safe to standardise names

-- Standardising near-duplicates

UPDATE articles SET product_type_name = 'Dog Wear' WHERE product_type_name = 'Dog wear';
UPDATE articles SET product_type_name = 'Earrings' WHERE product_type_name = 'Earring';
UPDATE articles SET product_type_name = 'Flat Shoes' WHERE product_type_name = 'Flat shoes';

-- Finding: 
-- Names standardised (Dog Wear, Earrings, Flat Shoes)
-- product_type_no left unchanged.

UPDATE articles
SET product_type_name = INITCAP(product_type_name)
WHERE product_type_name !~ '\m[A-Z]{2,}\M'
  AND product_type_name != INITCAP(product_type_name);

-- Finding:
-- Standardised to title case while preserving labels containing uppercase acronyms.

-- Whitespace / case duplicates in department name

SELECT DISTINCT department_name
FROM articles
GROUP BY 1;

-- Finding:
-- Case/spacing variants exist (Denim trousers/Denim Trousers, Jersey fancy/Jersey Fancy,
-- 3 versions of Promotion/Other/Offer), plus similar names (Trouser/Trousers, Dress/Dresses, Skirt/Skirts).
-- These belong to different index groups (Ladieswear, Menswear, etc)
-- Test and "inactive from s1" departments flagged for exclusion in Power BI.

UPDATE articles SET department_name = 'Denim Trousers' WHERE department_name = 'Denim trousers';
UPDATE articles SET department_name = 'Jersey Fancy' WHERE department_name = 'Jersey fancy';
UPDATE articles SET department_name = 'Promotion/Other/Offer'
WHERE department_name IN ('Promotion / Other / Offer', 'Promotion/ Other /Offer');

-- Finding:
-- Department names with case/spacing differences 
-- (Denim trousers, Jersey fancy, Promotion/Other/Offer variants) standardised for consistency.

UPDATE articles SET department_name = 'Trousers' WHERE department_name = 'Trouser';
UPDATE articles SET department_name = 'Dresses'  WHERE department_name = 'Dress';
UPDATE articles SET department_name = 'Skirts'   WHERE department_name = 'Skirt';

-- Finding:
-- Singular/plural department names (Trouser/Trousers, Dress/Dresses, Skirt/Skirts)
-- Standardised to plural for consistency. 
-- department_no and index_group_name unchanged, so departments remain distinguishable.

UPDATE articles
SET department_name = INITCAP(department_name)
WHERE department_name !~ '\m[A-Z]{2,}\M'
  AND department_name != INITCAP(department_name);

-- Finding:
-- Standardised to title case while preserving labels containing uppercase acronyms.

UPDATE articles SET department_name = 'Tops Woven DS' WHERE department_name = 'Tops woven DS';

-- Finding:
-- Skipped by REGEXP, hence handled manually

-- Whitespace / case duplicates in colour group name

SELECT DISTINCT colour_group_name AS variants
FROM articles
GROUP BY 1;

-- Finding:
-- No duplicates or spelling issues. "Unknown" and "Other" are valid categories, kept as is.


-- ROW COUNT CHECK

SELECT 'articles' AS tbl, COUNT(*) FROM articles
UNION ALL
SELECT 'customers', COUNT(*) FROM customers
UNION ALL
SELECT 'transactions', COUNT(*) FROM transactions;

-- Finding:
-- Row counts remained unchanged after data cleaning.
-- Articles - 105,542 rows, Customers - 1,371,980 rows, Transactions - 31,788,324 rows.
-- Cleaning focused on handling missing values and validating data quality rather than deleting records.


SELECT department_name, index_group_name, COUNT(DISTINCT department_no) AS dept_codes
FROM articles
GROUP BY 1, 2
HAVING COUNT(DISTINCT department_no) > 1;