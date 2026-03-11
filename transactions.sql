-- ============================================
-- Database Transactions and ACID Examples
-- ============================================

USE ecommerce;

-- ========== 1. BASIC TRANSACTION ==========

-- Money transfer between accounts
START TRANSACTION;

-- Deduct from sender
UPDATE accounts SET balance = balance - 100 WHERE id = 1;

-- Add to receiver
UPDATE accounts SET balance = balance + 100 WHERE id = 2;

-- Both succeed or both fail
COMMIT;
-- ROLLBACK;  -- Undo if something goes wrong


-- ========== 2. TRANSACTION WITH ERROR HANDLING ==========

DELIMITER //

CREATE PROCEDURE transfer_funds(
    IN from_account INT,
    IN to_account INT,
    IN amount DECIMAL(10, 2),
    OUT result VARCHAR(100)
)
BEGIN
    DECLARE CONTINUE HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET result = 'Transfer failed. Transaction rolled back.';
    END;
    
    START TRANSACTION;
    
    -- Check sufficient funds
    IF (SELECT balance FROM accounts WHERE id = from_account) < amount THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Insufficient funds';
    END IF;
    
    -- Deduct
    UPDATE accounts SET balance = balance - amount WHERE id = from_account;
    
    -- Add
    UPDATE accounts SET balance = balance + amount WHERE id = to_account;
    
    -- Log transaction
    INSERT INTO transaction_logs (from_account, to_account, amount, status)
    VALUES (from_account, to_account, amount, 'completed');
    
    COMMIT;
    SET result = 'Transfer successful';
END //

DELIMITER ;


-- ========== 3. SAVEPOINTS ==========

START TRANSACTION;

-- First operation
UPDATE products SET stock_quantity = stock_quantity - 5 WHERE id = 1;

-- Create a savepoint
SAVEPOINT before_discount;

-- Apply discount (might fail)
UPDATE products SET price = price * 0.9 WHERE category_id = 2;

-- If discount application failed, rollback to savepoint
ROLLBACK TO SAVEPOINT before_discount;

-- Continue with rest of transaction
UPDATE products SET stock_quantity = stock_quantity - 3 WHERE id = 2;

COMMIT;


-- ========== 4. ORDER PROCESSING WITH TRANSACTION ==========

DELIMITER //

CREATE PROCEDURE process_order(
    IN p_user_id INT,
    IN p_discount_code VARCHAR(50),
    OUT p_order_id INT,
    OUT p_status VARCHAR(100)
)
BEGIN
    DECLARE v_total DECIMAL(12, 2);
    DECLARE v_discount DECIMAL(12, 2) DEFAULT 0;
    DECLARE v_cart_items INT;
    
    DECLARE CONTINUE HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_status = 'Order processing failed';
        SET p_order_id = NULL;
    END;
    
    START TRANSACTION;
    
    -- Validate cart
    SELECT COUNT(*) INTO v_cart_items FROM shopping_cart WHERE user_id = p_user_id;
    
    IF v_cart_items = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Cart is empty';
    END IF;
    
    -- Calculate total from cart
    SELECT SUM(quantity * unit_price) INTO v_total
    FROM shopping_cart
    WHERE user_id = p_user_id;
    
    -- Validate discount code if provided
    IF p_discount_code IS NOT NULL THEN
        SELECT discount_value INTO v_discount
        FROM discount_codes
        WHERE code = p_discount_code AND is_active = 1;
        
        IF v_discount IS NULL THEN
            SET v_discount = 0;
        END IF;
    END IF;
    
    -- Create order
    INSERT INTO orders (user_id, subtotal, total_amount, status)
    VALUES (p_user_id, v_total, v_total - v_discount, 'confirmed');
    
    SET p_order_id = LAST_INSERT_ID();
    
    -- Move cart items to order items
    INSERT INTO order_items (order_id, product_id, quantity, unit_price)
    SELECT p_order_id, product_id, quantity, unit_price
    FROM shopping_cart
    WHERE user_id = p_user_id;
    
    -- Update inventory
    UPDATE products p
    SET stock_quantity = stock_quantity - (
        SELECT SUM(quantity) 
        FROM order_items 
        WHERE order_id = p_order_id AND product_id = p.id
    )
    WHERE id IN (
        SELECT product_id FROM order_items WHERE order_id = p_order_id
    );
    
    -- Clear cart
    DELETE FROM shopping_cart WHERE user_id = p_user_id;
    
    -- Record discount if applied
    IF v_discount > 0 THEN
        INSERT INTO order_discounts (order_id, discount_code_id, discount_amount)
        SELECT p_order_id, id, v_discount
        FROM discount_codes
        WHERE code = p_discount_code;
    END IF;
    
    COMMIT;
    SET p_status = 'Order created successfully';
    
END //

DELIMITER ;


-- ========== 5. INVENTORY ADJUSTMENT WITH TRANSACTION ==========

START TRANSACTION;

-- Adjust stock for specific product
UPDATE products 
SET stock_quantity = stock_quantity + 50
WHERE id = 10;

-- Log the adjustment
INSERT INTO inventory_logs (product_id, quantity_change, reason, notes)
VALUES (10, 50, 'adjustment', 'Restocking received goods');

-- Update reorder status
UPDATE inventory_status
SET last_restocked = NOW()
WHERE product_id = 10;

COMMIT;


-- ========== 6. BULK OPERATIONS WITH TRANSACTION ==========

START TRANSACTION;

-- Update multiple customer segments
UPDATE users u
SET segment = 'VIP'
WHERE id IN (
    SELECT user_id FROM orders GROUP BY user_id HAVING SUM(total_amount) > 10000
);

UPDATE users u
SET segment = 'Gold'
WHERE id IN (
    SELECT user_id FROM orders GROUP BY user_id HAVING SUM(total_amount) BETWEEN 5000 AND 10000
)
AND segment IS NULL;

UPDATE users u
SET segment = 'Standard'
WHERE segment IS NULL;

-- Log the batch update
INSERT INTO audit_logs (action, affected_rows, timestamp)
VALUES ('Bulk customer segmentation', ROW_COUNT(), NOW());

COMMIT;


-- ========== 7. TRANSACTION WITH TEMPORARY TABLE ==========

START TRANSACTION;

-- Create temporary result set
CREATE TEMPORARY TABLE temp_order_summary AS
SELECT 
    user_id,
    COUNT(*) as order_count,
    SUM(total_amount) as total_spent,
    MAX(created_at) as last_order
FROM orders
WHERE created_at >= DATE_SUB(NOW(), INTERVAL 90 DAY)
GROUP BY user_id;

-- Use temporary table for updates
UPDATE users u
JOIN temp_order_summary ts ON u.id = ts.user_id
SET u.last_90_day_spend = ts.total_spent,
    u.recent_order_count = ts.order_count
WHERE ts.order_count > 0;

-- Clean up
DROP TEMPORARY TABLE temp_order_summary;

COMMIT;


-- ========== 8. NESTED TRANSACTIONS WITH PARENT/CHILD ==========

DELIMITER //

CREATE PROCEDURE payment_with_splits(
    IN p_order_id INT,
    IN p_total_amount DECIMAL(12, 2)
)
BEGIN
    DECLARE v_merchant_amount DECIMAL(12, 2);
    DECLARE v_platform_fee DECIMAL(12, 2);
    
    START TRANSACTION;
    
    -- Parent transaction: Record main payment
    INSERT INTO payments (order_id, amount, status)
    VALUES (p_order_id, p_total_amount, 'completed');
    
    -- Child operations: Split payment
    SET v_merchant_amount = p_total_amount * 0.95;
    SET v_platform_fee = p_total_amount * 0.05;
    
    -- Record merchant payout
    INSERT INTO payment_splits (payment_id, recipient_type, amount)
    VALUES (LAST_INSERT_ID(), 'merchant', v_merchant_amount);
    
    -- Record platform fee
    INSERT INTO payment_splits (payment_id, recipient_type, amount)
    VALUES (LAST_INSERT_ID(), 'platform', v_platform_fee);
    
    COMMIT;
END //

DELIMITER ;


-- ========== 9. ISOLATION LEVELS ==========

-- Set different isolation levels
SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;    -- Dirty reads possible
SET TRANSACTION ISOLATION LEVEL READ COMMITTED;       -- No dirty reads
SET TRANSACTION ISOLATION LEVEL REPEATABLE READ;      -- No phantom reads
SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;         -- Full isolation

-- Example: REPEATABLE READ level
SET TRANSACTION ISOLATION LEVEL REPEATABLE READ;
START TRANSACTION;

-- First read
SELECT SUM(stock_quantity) INTO @stock1 FROM products;

-- Other transactions may insert/update, but this transaction sees consistent view
SELECT SUM(stock_quantity) INTO @stock2 FROM products;

-- Both @stock1 and @stock2 are identical (repeatable read)
COMMIT;


-- ========== 10. BATCH INSERT WITH TRANSACTION ==========

START TRANSACTION;

-- Disable unique constraint checks temporarily (if supported)
-- ALTER TABLE products DISABLE KEYS;

-- Bulk insert
INSERT INTO products (name, category_id, price, stock_quantity) VALUES
('Laptop Pro', 1, 1299.99, 10),
('Headphones', 2, 199.99, 25),
('Monitor 4K', 1, 599.99, 8),
('Keyboard', 2, 99.99, 50),
('Mouse', 2, 49.99, 75);

-- Re-enable constraints
-- ALTER TABLE products ENABLE KEYS;

-- Update related statistics
UPDATE category_stats
SET product_count = (SELECT COUNT(*) FROM products WHERE category_id = category_stats.category_id)
WHERE category_id IN (1, 2);

COMMIT;


-- ========== ROLLBACK EXAMPLE ==========

START TRANSACTION;

-- Dangerous operation without WHERE clause
DELETE FROM products;  -- ❌ OOPS! 

-- Realize mistake
ROLLBACK;  -- ✓ Undo the delete!

-- Products are restored
SELECT COUNT(*) FROM products;


-- ========== TRANSACTION MONITORING ==========

-- Show current transactions
SHOW PROCESSLIST;

-- Show locks
SHOW OPEN TABLES WHERE In_use > 0;

-- Show transaction details
SELECT * FROM INFORMATION_SCHEMA.INNODB_TRX;

-- Kill long-running transaction
-- KILL 123;  -- where 123 is the connection ID
