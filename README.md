# H&M Retail Analysis

An end-to-end data analytics project on H&M's retail transactions. It studies sales trends, product performance, customer behaviour, sales channels and unsold or slow-selling stock, using about **31.8 million transactions** from September 2018 to September 2020.

The project was built to answer one central question: **Who and what drives H&M's revenue, and where can the business improve?**

> **Note:** All price and revenue values are a **normalised price index**, not actual currency.

## Power BI Dashboards

Four interactive Power BI dashboards were developed to present the analytical findings:

### 1. Sales Performance
<img width="1250" alt="sales_performance" src="Screenshots/sales_performance.png" />

- Headline Numbers — How big is the business? 31.79M transactions, 1.36M customers and a revenue index of 884.65K.
- Monthly Revenue Trend — When does revenue peak? June 2019 is the highest month, and revenue moves closely with customer count.
- Year-over-Year Transaction Volume — Is there a seasonal pattern? Yes — June and July are strong in 2019, and June is also the peak in 2020.
- Transaction Share — Which channel dominates? Online, in every month, reaching 100% in April 2020 when offline sales stopped.

### 2. Product & Category Performance
<img width="1250" alt="product_and_category_performance" src="Screenshots/product_and_category_performance.png" />

- Volume vs Revenue Gap — Do cheap items earn the most? No — Budget is 25% of units but only 10% of revenue, while Premium is 6% of units and 18% of revenue.
- Units Sold vs Revenue — Which product groups stand out? Garment Upper Body is far ahead on both units and revenue.
- Top 5 Colours by Year — Which colour leads? Black, with more than half of the units sold among the top five colours each year.
- Top 10 Product Groups — Where does revenue come from? Upper, Lower and Full Body garments are the top three.
- Top 10 Departments — Which departments earn the most? Trousers (86K) and Dresses (65K) lead.

### 3. Customer Segments & Behavior
<img width="1250" alt="customer_segments_and_behaviour" src="Screenshots/customer_segments_and_behaviour.png" />

- Transactions vs Revenue per Customer — Does the biggest age group also spend the most? Not quite — 21-30 buys the most in total, but 31-40 earns slightly more per customer.
- RFM Segments — Who matters most? Champions are about 11% of customers but bring about 40% of revenue.
- Customer Count by RFM Segment — Which segment is the largest? Lost customers, at 29.6%.
- Online Preference by Age — Is online growth only among the young? No — online share rose in every age group.
- Club Membership — Who buys more often? Active members buy more often than other groups.
- Fashion News Frequency — Do subscribers bring more revenue? Active members who get news regularly have the highest revenue per customer (0.80).

### 4. Channel Shift & Seasonal Patterns
<img width="1250" alt="channel_shift_and_seasonal_patterns" src="Screenshots/channel_shift_and_seasonal_patterns.png" />

- Online Share Trend — Is the business moving online? Slowly, with a sharp temporary spike during the 2020 store closures.
- Revenue by Channel — How much revenue is online? It rose from 72.2% in 2018 to 74.9% in 2019 and 78.2% in 2020.
- Product Group Sales by Channel — What sells more offline? Socks & Tights, while most other major groups sell more online.
- Category Seasonality — Do all categories peak together? No — swimwear peaks in June, while Upper Body peaks in September.

## Project Structure
```
hm-retail-analysis/
│
├── data/
│   ├── articles.csv
│   ├── customers.csv
│   └── transactions.csv
│
├── powerbi/
│   └── h&m_retail_analysis_dashboard.pbix
│
├── sql/
│   ├── 01_create_table.sql             # Table creation, data loading
│   ├── 02_create_indexes.sql           # Indexes
│   ├── 03_data_cleaning.sql            # Null, outlier, integrity and duplicate checks
│   ├── 04_eda.sql     # Exploratory data analysis
│   ├── 05_building_views.sql           # Materialized views and RFM segmentation
│   └── 04_analysis.sql                 # Business questions and insights
│
├── screenshots/
│   ├── sales_performance.png
│   ├── product_and_category_performance.png
│   ├── customer_segments_and_behaviour.png
│   └── channel_shift_and_seasonal_patterns.png
│
├── .gitignore
└── README.md
```

## Tech Stack

- **PostgreSQL:** Data storage and all SQL analysis (joins, CTEs, window functions, materialized views and indexes)
- **Power BI:** Interactive dashboards and data visualization

## Dataset Overview

Dataset Source: [H&M Personalized Fashion Recommendations (Kaggle)](https://www.kaggle.com/competitions/h-and-m-personalized-fashion-recommendations)

| Attribute | Details |
| :--- | :--- |
| Transactions | 31,788,324 (one row per item bought) |
| Customers | 1,371,980 |
| Customers with a Purchase | 1,362,281 |
| Articles in Catalogue | 105,542 |
| Articles Sold | 104,547 |
| Product Groups | 18 (in the article catalogue) |
| Time Period | 20 Sep 2018 to 22 Sep 2020 |
| Sales Channels | Online and Offline |

**Note on Dataset:** 2018 and 2020 are partial years, so yearly totals should not be compared directly. The data for 2020 is also affected by COVID-19 store closures. No cost or inventory data is available, so profit and stock levels cannot be measured.

## Key Findings

### Sales Trends and Seasonality
- **June 2019** was the peak month, with about 1.9 million items sold.
- **Swimwear** is highly seasonal. It peaks in June, at about 17 times its November volume.
- **Accessories, Socks & Tights and Nightwear** peak in November and December.
- **Upper body garments and Underwear** have the most stable demand across months.

### Product Performance
- **Garment Upper Body** leads with a revenue index of about 339K, followed by Garment Lower Body (232K).
- **Black** is the top-selling colour in every year.
- The **Mid price band** is the largest, with 30.3% of units and 32.3% of revenue.
- **Mid-High and Premium** items are 21% of units but 41.7% of revenue.
- **Budget** items are 25.2% of units but only 9.6% of revenue.

### Customer Behaviour
- The **21-30 age group** is the largest and brings the most total revenue.
- The **31-40 age group** has slightly higher revenue per customer (0.75 vs 0.72).
- **Active club members** buy about 3.5 times more items than Pre-Create customers (24.6 vs 7.1).
- **Regular fashion news subscribers** bring about 39% more revenue per customer than non-subscribers (0.79 vs 0.57).
- These differences show a link, not proof that membership or emails cause more buying.

### RFM Segmentation
- **Champions** are 10.8% of buyers but bring **39.5% of revenue**.
- **Champions and Loyal Customers** together are 32.5% of buyers and bring about 70% of revenue.
- **Lost** customers are the largest segment (29.6%) but bring only 5.4% of revenue.
- **Need Attention, Can't Lose Them and At Risk** together hold about 21% of revenue.

### Online vs Offline
- **Online** accounts for about 70% of all items sold.
- Offline sales stopped almost completely from 20 March to 1 May 2020, consistent with store closures.
- Online share rose in every age group. Customers **above 45** saw the largest rise (63.6% to 70.0%).
- The **30-45 age group** has the highest online share in every year.

### Category Repeat Purchases
- **Upper body (83.9%), Swimwear (83.6%) and Lower body (78.5%)** have the highest share of buyers who bought two or more items.
- **Nightwear (44.7%), Shoes (52.8%) and Socks & Tights (54.1%)** are much lower.

### Stock Performance
- **995 articles** in the catalogue were never sold.
- **16,511 articles** are dead stock candidates (5 or fewer sales, or sales in only one month).
- Excluding recent launches and articles first sold in Sep-Oct 2018 leaves about **6,800 candidates**.
- **17,473 top performers** (16.7% of sold articles) account for **54% of all purchases**.

## Business Recommendations

1. **Protect Champions and Loyal Customers** with rewards and early access, as they bring about 70% of revenue.
2. **Run win-back campaigns** for the Can't Lose Them and At Risk segments.
3. **Plan stock by category**, building up summer items before May-June and winter items before November.
4. **Grow the Mid to Premium range**, and use Budget items mainly to attract customers.
5. **Encourage sign-ups**, by converting Pre-Create accounts and testing fashion news with non-subscribers.
6. **Include customers above 45** in online campaigns and improve their online experience.
7. **Review dead stock candidates** before reordering similar styles.

## Author

Divya Poojari - [LinkedIn](https://www.linkedin.com/in/divya-poojari/) | [Portfolio](https://pdivya26.github.io/Portfolio/)