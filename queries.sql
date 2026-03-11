-- ============================================
-- Advanced SQL Queries
-- ============================================

USE ecommerce;

-- ========== 1. BASIC QUERIES ==========

-- Get all active users
SELECT id, username, email, created_at
FROM users
WHERE is_active = 1
ORDER BY created_at DESC;

-- Get products by category
SELECT p.id, p.name, p.price, p.stock_quantity, c.name as category
FROM products p
JOIN categories c ON p.category_id = c.id
WHERE p.is_active = 1
ORDER BY p.name;

-- Search products (full-text search)
SELECT id, name, price, category_id
FROM products
WHERE MATCH (name, description) AGAINST ('laptop' IN BOOLEAN MODE)
LIMIT 20;

-- ========== 2. AGGREGATION QUERIES ==========

-- Sales by category
SELECT 
    c.name as category,
    COUNT(DISTINCT p.id) as product_count,
    COUNT(DISTINCT oi.order_id) as total_orders,
    SUM(oi.quantity) as units_sold,
    SUM(oi.line_total) as revenue,
    AVG(p.price) as avg_price,
    MIN(p.price) as min_price,
    MAX(p.price) as max_price
FROM categories c
LEFT JOIN products p ON c.id = p.category_id
LEFT JOIN order_items oi ON p.id = oi.product_id
GROUP BY c.id
ORDER BY revenue DESC;

-- Top 10 best-selling products
SELECT 
    p.id,
    p.name,
    p.price,
    SUM(oi.quantity) as units_sold,
    SUM(oi.line_total) as revenue,
    AVG(r.rating) as avg_rating
FROM products p
LEFT JOIN order_items oi ON p.id = oi.product_id
LEFT JOIN reviews r ON p.id = r.product_id
GROUP BY p.id
HAVING units_sold IS NOT NULL
ORDER BY units_sold DESC
LIMIT 10;

-- Customer spending summary
SELECT 
    u.id,
    u.username,
    u.email,
    COUNT(DISTINCT o.id) as order_count,
    SUM(o.total_amount) as total_spent,
    AVG(o.total_amount) as avg_order_value,
    MAX(o.created_at) as last_order,
    MIN(o.created_at) as first_order
FROM users u
LEFT JOIN orders o ON u.id = o.user_id AND o.status != 'cancelled'
WHERE u.is_active = 1
GROUP BY u.id
ORDER BY total_spent DESC;

-- ========== 3. JOIN QUERIES ==========

-- Get orders with user and item details
SELECT 
    o.id,
    o.order_number,
    u.username,
    u.email,
    STRING_AGG(p.name, ', ') as products,
    COUNT(oi.id) as item_count,
    SUM(oi.quantity) as total_items,
    o.total_amount,
    o.status,
    o.created_at
FROM orders o
JOIN users u ON o.user_id = u.id
LEFT JOIN order_items oi ON o.id = oi.order_id
LEFT JOIN products p ON oi.product_id = p.id
GROUP BY o.id
ORDER BY o.created_at DESC;

-- Customer with all purchase history
SELECT 
    u.id,
    u.username,
    u.email,
    u.created_at as user_created,
    o.id as order_id,
    o.order_number,
    o.total_amount,
    o.status,
    o.created_at as order_date,
    p.name as product_name,
    oi.quantity,
    oi.unit_price
FROM users u
LEFT JOIN orders o ON u.id = o.user_id
LEFT JOIN order_items oi ON o.id = oi.order_id
LEFT JOIN products p ON oi.product_id = p.id
WHERE u.id = 1
ORDER BY o.created_at DESC, oi.id;

-- Products with reviews and ratings
SELECT 
    p.id,
    p.name,
    p.price,
    p.stock_quantity,
    COUNT(DISTINCT r.id) as review_count,
    ROUND(AVG(r.rating), 2) as avg_rating,
    MIN(r.rating) as min_rating,
    MAX(r.rating) as max_rating,
    GROUP_CONCAT(u.username, ' - ', r.rating SEPARATOR '; ') as recent_reviews
FROM products p
LEFT JOIN reviews r ON p.id = r.product_id
LEFT JOIN users u ON r.user_id = u.id
WHERE p.is_active = 1
GROUP BY p.id
HAVING review_count > 0
ORDER BY avg_rating DESC;

-- ========== 4. SUBQUERY EXAMPLES ==========

-- Products with above-average price
SELECT 
    id,
    name,
    price,
    category_id
FROM products
WHERE price > (SELECT AVG(price) FROM products)
ORDER BY price DESC;

-- Customers who spent more than average
SELECT 
    u.id,
    u.username,
    u.email,
    (SELECT SUM(o.total_amount) 
     FROM orders o 
     WHERE o.user_id = u.id AND o.status != 'cancelled') as total_spent
FROM users u
WHERE (SELECT SUM(o.total_amount) 
       FROM orders o 
       WHERE o.user_id = u.id AND o.status != 'cancelled') > 
      (SELECT AVG(total_amount) FROM orders WHERE status != 'cancelled')
ORDER BY total_spent DESC;

-- Products with at least one review
SELECT 
    id,
    name,
    price,
    (SELECT COUNT(*) FROM reviews WHERE product_id = p.id) as review_count
FROM products p
WHERE EXISTS (
    SELECT 1 FROM reviews WHERE product_id = p.id
)
ORDER BY review_count DESC;

-- Orders with items below cost (losing money)
SELECT 
    o.id,
    o.order_number,
    u.username,
    p.name,
    p.cost,
    oi.unit_price,
    (p.cost - oi.unit_price) as loss_per_item
FROM orders o
JOIN order_items oi ON o.id = oi.order_id
JOIN products p ON oi.product_id = p.id
WHERE p.cost > oi.unit_price
ORDER BY loss_per_item DESC;

-- ========== 5. WINDOW FUNCTIONS (SQL 2008+) ==========

-- Product ranking by sales
SELECT 
    p.id,
    p.name,
    p.category_id,
    SUM(oi.quantity) as units_sold,
    ROW_NUMBER() OVER (ORDER BY SUM(oi.quantity) DESC) as overall_rank,
    ROW_NUMBER() OVER (PARTITION BY p.category_id ORDER BY SUM(oi.quantity) DESC) as category_rank,
    RANK() OVER (ORDER BY SUM(oi.quantity) DESC) as sales_rank
FROM products p
LEFT JOIN order_items oi ON p.id = oi.product_id
GROUP BY p.id;

-- Running total of orders by date
SELECT 
    DATE(created_at) as order_date,
    COUNT(*) as daily_orders,
    SUM(total_amount) as daily_revenue,
    SUM(COUNT(*)) OVER (ORDER BY DATE(created_at)) as running_order_count,
    SUM(SUM(total_amount)) OVER (ORDER BY DATE(created_at)) as running_revenue
FROM orders
WHERE status != 'cancelled'
GROUP BY DATE(created_at)
ORDER BY order_date DESC;

-- ========== 6. COMMON TABLE EXPRESSIONS (CTE) ==========

-- Top customers and their recent purchases
WITH top_customers AS (
    SELECT 
        u.id,
        u.username,
        u.email,
        COUNT(DISTINCT o.id) as order_count,
        SUM(o.total_amount) as lifetime_value
    FROM users u
    LEFT JOIN orders o ON u.id = o.user_id
    GROUP BY u.id
    HAVING order_count >= 3
    ORDER BY lifetime_value DESC
    LIMIT 10
),
recent_orders AS (
    SELECT 
        tc.id,
        tc.username,
        o.id as order_id,
        o.order_number,
        o.total_amount,
        o.created_at,
        ROW_NUMBER() OVER (PARTITION BY tc.id ORDER BY o.created_at DESC) as order_rank
    FROM top_customers tc
    JOIN orders o ON tc.id = o.user_id
)
SELECT 
    id,
    username,
    order_id,
    order_number,
    total_amount,
    created_at
FROM recent_orders
WHERE order_rank <= 3
ORDER BY id, created_at DESC;

-- Inventory analysis
WITH inventory_status AS (
    SELECT 
        id,
        name,
        stock_quantity,
        CASE 
            WHEN stock_quantity = 0 THEN 'Out of Stock'
            WHEN stock_quantity < 10 THEN 'Low Stock'
            WHEN stock_quantity < 50 THEN 'Medium Stock'
            ELSE 'High Stock'
        END as status,
        CASE 
            WHEN stock_quantity = 0 THEN 1
            WHEN stock_quantity < 10 THEN 2
            WHEN stock_quantity < 50 THEN 3
            ELSE 4
        END as priority
    FROM products
)
SELECT 
    status,
    COUNT(*) as product_count,
    AVG(stock_quantity) as avg_stock
FROM inventory_status
GROUP BY status, priority
ORDER BY priority;

-- ========== 7. UPDATE QUERIES ==========

-- Update product prices (e.g., 10% discount)
UPDATE products
SET price = price * 0.9
WHERE category_id = 2 AND is_active = 1;

-- Update customer segment based on spending
UPDATE users u
SET user_segment = CASE 
    WHEN (SELECT SUM(total_amount) FROM orders WHERE user_id = u.id) > 10000 THEN 'VIP'
    WHEN (SELECT SUM(total_amount) FROM orders WHERE user_id = u.id) > 5000 THEN 'Gold'
    WHEN (SELECT SUM(total_amount) FROM orders WHERE user_id = u.id) > 1000 THEN 'Silver'
    ELSE 'Standard'
END
WHERE is_active = 1;

-- Restock products (set minimum quantity)
UPDATE products
SET stock_quantity = GREATEST(stock_quantity, 10)
WHERE id IN (
    SELECT product_id 
    FROM order_items 
    GROUP BY product_id 
    HAVING SUM(quantity) > 100
);

-- ========== 8. DELETE QUERIES ==========

-- Delete abandoned carts (orders pending > 30 days)
DELETE FROM orders
WHERE status = 'pending' 
AND created_at < DATE_SUB(NOW(), INTERVAL 30 DAY);

-- Delete inactive user data (cascade handled by FK)
DELETE FROM users
WHERE is_active = 0 
AND last_login < DATE_SUB(NOW(), INTERVAL 1 YEAR);

-- Remove duplicate reviews (keep oldest)
DELETE FROM reviews
WHERE id NOT IN (
    SELECT MIN(id)
    FROM reviews
    GROUP BY user_id, product_id
);

-- ========== 9. ANALYTICAL QUERIES ==========

-- Monthly sales trend
SELECT 
    DATE_TRUNC(DATE(created_at), MONTH) as month,
    COUNT(DISTINCT id) as order_count,
    SUM(total_amount) as revenue,
    AVG(total_amount) as avg_order_value,
    MIN(total_amount) as min_order,
    MAX(total_amount) as max_order
FROM orders
WHERE status != 'cancelled'
GROUP BY DATE_TRUNC(DATE(created_at), MONTH)
ORDER BY month DESC;

-- Product performance vs standard
SELECT 
    p.id,
    p.name,
    AVG(r.rating) as avg_rating,
    (SELECT AVG(rating) FROM reviews) as category_avg_rating,
    CASE 
        WHEN AVG(r.rating) > (SELECT AVG(rating) FROM reviews) THEN 'Above Average'
        WHEN AVG(r.rating) < (SELECT AVG(rating) FROM reviews) THEN 'Below Average'
        ELSE 'Average'
    END as performance
FROM products p
LEFT JOIN reviews r ON p.id = r.product_id
GROUP BY p.id
HAVING COUNT(r.id) >= 5;

-- Customer cohort analysis
WITH customer_cohorts AS (
    SELECT 
        u.id,
        MONTH(u.created_at) as cohort_month,
        YEAR(u.created_at) as cohort_year,
        COUNT(DISTINCT o.id) as order_count,
        SUM(o.total_amount) as spend
    FROM users u
    LEFT JOIN orders o ON u.id = o.user_id
    GROUP BY u.id
)
SELECT 
    CONCAT(cohort_month, '/', cohort_year) as cohort,
    COUNT(DISTINCT id) as customer_count,
    AVG(order_count) as avg_orders,
    AVG(spend) as avg_spend,
    SUM(spend) as total_cohort_spend
FROM customer_cohorts
GROUP BY cohort_month, cohort_year
ORDER BY cohort_year, cohort_month;
