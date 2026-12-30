-- An index in a database is basically like the index at the start of a textbook.

-- Instead of searching through every row in a huge table, 
-- the database can use the index to quickly find where the rows it wants are located.

-- Create Indexes
-- Indexes on transactions (most important)
CREATE INDEX idx_transactions_customer ON transactions(customer_id);
CREATE INDEX idx_transactions_article ON transactions(article_id);
CREATE INDEX idx_transactions_date ON transactions(t_dat);
CREATE INDEX idx_transactions_channel ON transactions(sales_channel_id);

-- Composite index for date-based aggregations
CREATE INDEX idx_transactions_date_channel ON transactions(t_dat, sales_channel_id);