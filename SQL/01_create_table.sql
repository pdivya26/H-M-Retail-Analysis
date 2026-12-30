-- ======================================
-- TABLE CREATION & DATA LOADING
-- ======================================

-- CREATE TABLES

-- Articles table

CREATE TABLE articles (
    article_id VARCHAR(20) PRIMARY KEY,
    product_code VARCHAR(20),
    prod_name TEXT,
    product_type_no INT,
    product_type_name VARCHAR(100),
    product_group_name VARCHAR(100),
    graphical_appearance_no INT,
    graphical_appearance_name VARCHAR(100),
    colour_group_code VARCHAR(10),
    colour_group_name VARCHAR(100),
    perceived_colour_value_id INT,
    perceived_colour_value_name VARCHAR(50),
    perceived_colour_master_id INT,
    perceived_colour_master_name VARCHAR(50),
    department_no INT,
    department_name VARCHAR(100),
    index_code VARCHAR(10),
    index_name VARCHAR(100),
    index_group_no INT,
    index_group_name VARCHAR(100),
    section_no INT,
    section_name VARCHAR(100),
    garment_group_no INT,
    garment_group_name VARCHAR(100),
    detail_desc TEXT
);

-- Customers table

CREATE TABLE customers (
    customer_id VARCHAR(70) PRIMARY KEY,
    FN NUMERIC,
    Active NUMERIC,
    club_member_status VARCHAR(30),
    fashion_news_frequency VARCHAR(30),
    age INT,
    postal_code TEXT
);

-- Transactions table

CREATE TABLE transactions (
    t_dat DATE,
    customer_id VARCHAR(70),
    article_id VARCHAR(20),
    price NUMERIC(10,8),
    sales_channel_id INT
);

-- Clear tables first (to avoid data duplication)

TRUNCATE TABLE transactions;
TRUNCATE TABLE articles CASCADE;
TRUNCATE TABLE customers CASCADE;

-- DATA LOADING

-- Load articles

COPY articles
FROM 'C:\Users\divya\Documents\Academics\Projects\General\H&M Retail Analysis\Data\articles.csv'
DELIMITER ',' CSV HEADER;

-- Load customers

COPY customers
FROM 'C:\Users\divya\Documents\Academics\Projects\General\H&M Retail Analysis\Data\customers.csv'
DELIMITER ',' CSV HEADER;

-- Load transactions

COPY transactions
FROM 'C:\Users\divya\Documents\Academics\Projects\General\H&M Retail Analysis\Data\transactions_train.csv'
DELIMITER ',' CSV HEADER;

-- Verify Row Counts

SELECT 'articles' AS table_name, COUNT(*) AS row_count FROM articles
UNION ALL
SELECT 'customers', COUNT(*) FROM customers
UNION ALL
SELECT 'transactions', COUNT(*) FROM transactions;