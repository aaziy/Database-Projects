-- ============================================
-- Indexing and Query Optimization
-- ============================================

USE ecommerce;

-- ========== 1. INDEX CREATION ==========

-- Single column index
CREATE INDEX idx_users_email ON users(email);
CREATE INDEX idx_products_category ON products(category_id);
CREATE INDEX idx_orders_user ON orders(user_id);
CREATE INDEX idx_orders_created ON orders(created_at);
CREATE INDEX idx_order_items_order ON order_items(order_id);
CREATE INDEX idx_reviews_product ON reviews(product_id);

-- Composite index (multi-column)
-- ✓ CORRECT: Most selective column first
CREATE INDEX idx_orders_user_date ON orders(user_id, created_at);
CREATE INDEX idx_order_items_product_order ON order_items(product_id, order_id);

-- ❌ WRONG: Less selective column first (less efficient)
-- CREATE INDEX idx_orders_date_user ON orders(created_at, user_id);

-- Unique index (for UNIQUE constraint)
CREATE UNIQUE INDEX idx_users_username ON users(username);
CREATE UNIQUE INDEX idx_products_sku ON products(sku);

-- Full-text index (for text search)
CREATE FULLTEXT INDEX ft_products_search ON products(name, description);

-- Spatial index (for geographic data)
-- CREATE SPATIAL INDEX idx_store_location ON stores(location);

-- Descending index (for ORDER BY DESC)
CREATE INDEX idx_orders_amount_desc ON orders(total_amount DESC);

-- ========== 2. INDEX INFORMATION ==========

-- Show all indexes on a table
SHOW INDEXES FROM users;
SHOW INDEXES FROM products;

-- Get index info from information schema
SELECT 
    TABLE_NAME,
    INDEX_NAME,
    SEQ_IN_INDEX,
    COLUMN_NAME,
    COLLATION,
    CARDINALITY,
    NON_UNIQUE
FROM INFORMATION_SCHEMA.STATISTICS
WHERE TABLE_SCHEMA = 'ecommerce'
ORDER BY TABLE_NAME, INDEX_NAME;

-- Check index size
SELECT 
    TABLE_NAME,
    INDEX_NAME,
    ROUND(STAT_VALUE * @@innodb_page_size / 1024 / 1024, 2) AS INDEX_SIZE_MB
FROM mysql.innodb_index_stats
WHERE STAT_NAME = 'size'
AND OBJECT_SCHEMA = 'ecommerce'
ORDER BY STAT_VALUE DESC;

-- ========== 3. EXPLAIN ANALYSIS ==========

-- Explain without execution
EXPLAIN SELECT * FROM users WHERE email = 'john@example.com';

-- Detailed plan in JSON format
EXPLAIN FORMAT=JSON SELECT * FROM users WHERE email = 'john@example.com';

-- Analyze actual execution (runs the query)
EXPLAIN ANALYZE SELECT * FROM users WHERE email = 'john@example.com';

-- Complex query explain
EXPLAIN
SELECT 
    o.id,
    o.order_number,
    u.username,
    COUNT(oi.id) as item_count,
    SUM(oi.line_total) as total
FROM orders o
JOIN users u ON o.user_id = u.id
LEFT JOIN order_items oi ON o.id = oi.order_id
WHERE o.created_at >= '2024-01-01'
GROUP BY o.id
ORDER BY o.created_at DESC;

-- ========== 4. QUERY OPTIMIZATION EXAMPLES ==========

-- ❌ SLOW: Full table scan (no index on age)
SELECT * FROM users WHERE age > 25;

-- ✓ FAST: Integer comparison is efficient
SELECT * FROM users WHERE is_active = 1;

-- ❌ SLOW: Function on indexed column prevents index usage
SELECT * FROM users WHERE YEAR(created_at) = 2024;

-- ✓ FAST: Range comparison uses index
SELECT * FROM users 
WHERE created_at >= '2024-01-01' 
AND created_at < '2025-01-01';

-- ❌ SLOW: LIKE with leading wildcard (no index)
SELECT * FROM products WHERE name LIKE '%laptop%';

-- ✓ FAST: LIKE without leading wildcard (uses index)
SELECT * FROM products WHERE name LIKE 'laptop%';

-- ❌ SLOW: OR with different columns (full scan)
SELECT * FROM orders 
WHERE user_id = 1 OR created_at = '2024-03-12';

-- ✓ FAST: Use UNION with indexes
SELECT * FROM orders WHERE user_id = 1
UNION
SELECT * FROM orders WHERE created_at = '2024-03-12';

-- ❌ SLOW: N+1 problem (multiple queries)
-- SELECT * FROM customers;
-- Then in app: FOR EACH customer: SELECT * FROM orders WHERE customer_id = ?

-- ✓ FAST: Single JOIN query
SELECT c.*, o.id as order_id, o.total_amount
FROM customers c
LEFT JOIN orders o ON c.id = o.user_id;

-- =========== 5. INDEX HINTS ==========

-- Force using an index
SELECT * FROM products
USE INDEX (idx_category_price)
WHERE category_id = 1 AND price > 100;

-- Force NOT using an index
SELECT * FROM products
IGNORE INDEX (idx_category_price)
WHERE category_id = 1;

-- Suggest index (optimizer will use if beneficial)
SELECT * FROM products
FORCE INDEX (idx_category_price)
WHERE category_id = 1 AND price > 100;

-- ========== 6. STATISTICS AND CARDINALITY ==========

-- Analyze table to update statistics
ANALYZE TABLE users;
ANALYZE TABLE products;
ANALYZE TABLE orders;

-- Check table statistics
SELECT 
    TABLE_NAME,
    TABLE_ROWS,
    AVG_ROW_LENGTH,
    DATA_FREE
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_SCHEMA = 'ecommerce';

-- Check column cardinality (uniqueness)
SELECT 
    COLUMN_NAME,
    CARDINALITY,
    (CARDINALITY / (SELECT TABLE_ROWS FROM INFORMATION_SCHEMA.TABLES 
                    WHERE TABLE_NAME = 'products')) * 100 as selectivity_percent
FROM INFORMATION_SCHEMA.STATISTICS
WHERE TABLE_NAME = 'products'
ORDER BY CARDINALITY DESC;

-- ========== 7. SLOW QUERY LOG ==========

-- Enable slow query log
SET GLOBAL slow_query_log = 'ON';
SET GLOBAL long_query_time = 1;  -- Log queries > 1 second

-- Check slow query log location
SHOW VARIABLES LIKE '%slow_query%';

-- Query the slow log table
SELECT 
    start_time,
    user_host,
    query_time,
    lock_time,
    rows_sent,
    rows_examined,
    sql_text
FROM mysql.slow_log
ORDER BY query_time DESC
LIMIT 10;

-- ========== 8. INDEX MAINTENANCE ==========

-- Check index fragmentation
SELECT 
    OBJECT_NAME,
    ROUND(STAT_VALUE * @@innodb_page_size / 1024 / 1024, 2) as size_mb,
    ROUND((STAT_VALUE - STAT_VALUE * 0.9) * @@innodb_page_size / 1024 / 1024, 2) as fragmented_mb
FROM mysql.innodb_index_stats
WHERE STAT_NAME = 'size'
AND OBJECT_SCHEMA = 'ecommerce';

-- Rebuild index (reorganize)
OPTIMIZE TABLE products;
OPTIMIZE TABLE orders;
OPTIMIZE TABLE order_items;

-- Disable/Enable index
ALTER TABLE products DISABLE KEYS;  -- Faster bulk inserts
-- ... bulk insert ...
ALTER TABLE products ENABLE KEYS;

-- Drop unused index
DROP INDEX idx_old_column ON products;

-- Rename index
ALTER TABLE users RENAME INDEX old_email_index TO idx_users_email;

-- ========== 9. QUERY REWRITING FOR PERFORMANCE ==========

-- ❌ SLOW: Subquery in SELECT (executes for each row)
SELECT 
    id,
    name,
    (SELECT COUNT(*) FROM orders WHERE user_id = u.id) as order_count
FROM users u;

-- ✓ FAST: Use JOIN with GROUP BY
SELECT 
    u.id,
    u.name,
    COUNT(o.id) as order_count
FROM users u
LEFT JOIN orders o ON u.id = o.user_id
GROUP BY u.id;

-- ❌ SLOW: Multiple aggregations in separate queries
-- SELECT COUNT(*) FROM orders;
-- SELECT SUM(total_amount) FROM orders;
-- SELECT AVG(total_amount) FROM orders;

-- ✓ FAST: Single aggregation query
SELECT 
    COUNT(*) as total_orders,
    SUM(total_amount) as total_revenue,
    AVG(total_amount) as avg_amount,
    MIN(total_amount) as min_amount,
    MAX(total_amount) as max_amount
FROM orders;

-- ========== 10. DATA TYPE OPTIMIZATION ==========

-- ❌ WRONG: Wrong data types
CREATE TABLE bad_example (
    id VARCHAR(20),  -- Should be INT
    price VARCHAR(50),  -- Should be DECIMAL
    is_active VARCHAR(5),  -- Should be TINYINT
    created_date VARCHAR(20)  -- Should be DATE/DATETIME
);

-- ✓ CORRECT: Appropriate data types
CREATE TABLE good_example (
    id INT PRIMARY KEY AUTO_INCREMENT,
    price DECIMAL(10, 2),
    is_active TINYINT DEFAULT 1,
    created_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Why it matters:
-- - INT takes 4 bytes, VARCHAR(20) takes up to 20 bytes
-- - INT comparisons faster than string comparisons
-- - Date functions only work with DATE/DATETIME types
-- - Smaller data types = more rows in memory = faster scans

-- ========== 11. COVERING INDEX ==========

-- Creating a covering index (includes all columns needed for query)
CREATE INDEX idx_order_covering ON orders(user_id, created_at, total_amount);

-- Query that can be satisfied by index alone (no table access needed)
SELECT 
    user_id,
    created_at,
    total_amount
FROM orders
WHERE user_id = 5;

-- EXPLAIN shows "Using index" (very fast!)
EXPLAIN SELECT user_id, created_at, total_amount
FROM orders
WHERE user_id = 5;

-- ========== 12. PARTITION FOR PERFORMANCE ==========

-- Partition large table by date for faster queries
ALTER TABLE orders PARTITION BY RANGE(YEAR(created_at)) (
    PARTITION p_2022 VALUES LESS THAN (2023),
    PARTITION p_2023 VALUES LESS THAN (2024),
    PARTITION p_2024 VALUES LESS THAN (2025),
    PARTITION p_future VALUES LESS THAN MAXVALUE
);

-- Query on specific partition (faster)
SELECT * FROM orders
WHERE created_at BETWEEN '2024-01-01' AND '2024-12-31';

-- ========== PERFORMANCE MONITORING ==========

-- Find expensive queries
SELECT 
    SUM_TIMER_WAIT,
    COUNT_STAR,
    AVG_TIMER_WAIT,
    DIGEST_TEXT
FROM performance_schema.events_statements_summary_by_digest
ORDER BY SUM_TIMER_WAIT DESC
LIMIT 20;

-- Check table access patterns
SELECT 
    OBJECT_SCHEMA,
    OBJECT_NAME,
    COUNT_READ,
    COUNT_WRITE,
    COUNT_INSERT,
    COUNT_UPDATE,
    COUNT_DELETE
FROM performance_schema.table_io_waits_summary_by_table
WHERE OBJECT_SCHEMA = 'ecommerce'
ORDER BY COUNT_READ + COUNT_WRITE DESC;
