-- ============================================
-- Sample Data for E-Commerce Database
-- ============================================

USE ecommerce;

-- ========== CATEGORIES ==========

INSERT INTO categories (name, description, parent_category_id) VALUES
('Electronics', 'Electronic devices and gadgets', NULL),
('Computers', 'Desktop and laptop computers', 1),
('Accessories', 'Computer and mobile accessories', 1),
('Furniture', 'Office and home furniture', NULL),
('Clothing', 'Apparel and wearables', NULL);

-- ========== USERS ==========

INSERT INTO users (username, email, password_hash, first_name, last_name, phone, is_active) VALUES
('john_doe', 'john@example.com', SHA2('password123', 256), 'John', 'Doe', '555-0001', 1),
('jane_smith', 'jane@example.com', SHA2('password123', 256), 'Jane', 'Smith', '555-0002', 1),
('bob_johnson', 'bob@example.com', SHA2('password123', 256), 'Bob', 'Johnson', '555-0003', 1),
('alice_williams', 'alice@example.com', SHA2('password123', 256), 'Alice', 'Williams', '555-0004', 1),
('charlie_brown', 'charlie@example.com', SHA2('password123', 256), 'Charlie', 'Brown', '555-0005', 1);

-- ========== PRODUCTS ==========

INSERT INTO products (name, description, category_id, price, cost, stock_quantity, sku, is_active) VALUES
('MacBook Pro 16"', 'High-performance laptop for professionals', 2, 2499.99, 1800.00, 15, 'SKU-MBP16-2024', 1),
('Dell XPS 15', 'Powerful Windows laptop for creators', 2, 1899.99, 1200.00, 20, 'SKU-DXPS15-2024', 1),
('USB-C Cable', 'Premium quality fast charging cable', 3, 24.99, 5.00, 150, 'SKU-USBC-001', 1),
('Wireless Mouse', 'Ergonomic wireless mouse with precision tracking', 3, 49.99, 15.00, 100, 'SKU-MOUSE-BT', 1),
('Monitor 4K 32"', 'Ultra HD 4K monitor for gaming and design', 2, 599.99, 350.00, 8, 'SKU-MON4K-32', 1),
('Mechanical Keyboard', 'RGB mechanical keyboard with custom switches', 3, 149.99, 70.00, 45, 'SKU-KEYB-RGB', 1),
('Office Chair', 'Ergonomic office chair with lumbar support', 4, 299.99, 120.00, 12, 'SKU-CHAIR-ERG', 1),
('Standing Desk', 'Automatic electric standing desk', 4, 799.99, 400.00, 6, 'SKU-DESK-ELEC', 1),
('Cooling Pad', 'Laptop cooling desk pad with USB hubs', 3, 39.99, 12.00, 80, 'SKU-COOL-PAD', 1),
('Monitor Arm', 'VESA monitor mount with full articulation', 3, 59.99, 20.00, 35, 'SKU-ARM-VESA', 1);

-- ========== ADDRESSES ==========

INSERT INTO addresses (user_id, type, street_address, city, state, postal_code, country, is_default) VALUES
(1, 'home', '123 Main St', 'New York', 'NY', '10001', 'USA', 1),
(1, 'work', '456 Office Ave', 'New York', 'NY', '10002', 'USA', 0),
(2, 'home', '789 Elm St', 'Los Angeles', 'CA', '90001', 'USA', 1),
(3, 'home', '321 Oak Ave', 'Chicago', 'IL', '60601', 'USA', 1),
(4, 'home', '654 Pine St', 'Houston', 'TX', '77001', 'USA', 1);

-- ========== ORDERS ==========

INSERT INTO orders (user_id, order_number, status, subtotal, tax, shipping_cost, total_amount, billing_address_id, shipping_address_id, created_at) VALUES
(1, 'ORD-2024-0001', 'delivered', 2499.99, 199.99, 50.00, 2749.98, 1, 1, '2024-02-15 10:30:00'),
(1, 'ORD-2024-0002', 'shipped', 149.99, 12.00, 10.00, 171.99, 1, 1, '2024-03-01 14:15:00'),
(2, 'ORD-2024-0003', 'delivered', 1899.99, 152.00, 50.00, 2101.99, 3, 3, '2024-02-20 09:00:00'),
(2, 'ORD-2024-0004', 'pending', 599.99, 48.00, 30.00, 677.99, 3, 3, '2024-03-10 16:45:00'),
(3, 'ORD-2024-0005', 'confirmed', 1049.97, 84.00, 50.00, 1183.97, 4, 4, '2024-03-08 11:30:00'),
(4, 'ORD-2024-0006', 'delivered', 349.97, 28.00, 20.00, 397.97, 5, 5, '2024-01-25 13:20:00');

-- ========== ORDER ITEMS ==========

INSERT INTO order_items (order_id, product_id, quantity, unit_price) VALUES
(1, 1, 1, 2499.99),
(2, 6, 1, 149.99),
(3, 2, 1, 1899.99),
(4, 5, 1, 599.99),
(5, 3, 1, 24.99),
(5, 4, 1, 49.99),
(5, 9, 1, 49.99),
(6, 7, 1, 299.99),
(6, 10, 1, 49.99);

-- ========== REVIEWS ==========

INSERT INTO reviews (product_id, user_id, rating, title, comment) VALUES
(1, 1, 5, 'Excellent laptop!', 'Best laptop I\'ve ever owned. Fast, reliable, and great build quality.'),
(1, 2, 4, 'Great machine', 'Powerful and efficient. Only downside is the price.'),
(2, 3, 5, 'Worth every penny', 'Amazing performance for the price. Highly recommended.'),
(3, 1, 4, 'Good quality cable', 'Cable works great and is durable. Fast charging support.'),
(4, 2, 5, 'Best wireless mouse', 'Smooth tracking, good battery life, and comfortable grip.'),
(5, 4, 5, 'Perfect monitor', 'Stunning 4K display. Colors are vibrant and crisp.'),
(6, 3, 5, 'Great keyboard', 'Excellent mechanical switches. RGB lighting is awesome.'),
(7, 2, 4, 'Comfortable chair', 'Very comfortable for long work sessions. Well worth it.'),
(8, 4, 5, 'Must-have desk', 'Automatic dual motors. Very smooth and reliable.');

-- ========== PRODUCT IMAGES ==========

INSERT INTO product_images (product_id, image_url, alt_text, display_order) VALUES
(1, 'https://example.com/images/mbp16-1.jpg', 'MacBook Pro 16 side view', 0),
(1, 'https://example.com/images/mbp16-2.jpg', 'MacBook Pro 16 keyboard', 1),
(2, 'https://example.com/images/dxps15-1.jpg', 'Dell XPS 15 front', 0),
(5, 'https://example.com/images/mon4k-1.jpg', '32 inch 4K monitor', 0),
(6, 'https://example.com/images/keyb-1.jpg', 'RGB mechanical keyboard', 0);

-- ========== WISHLISTS ==========

INSERT INTO wishlists (user_id, product_id) VALUES
(1, 8),  -- John wants standing desk
(2, 1),  -- Jane wants MacBook Pro
(3, 5),  -- Bob wants 4K monitor
(4, 2),  -- Alice wants Dell XPS
(5, 7);  -- Charlie wants office chair

-- ========== DISCOUNT CODES ==========

INSERT INTO discount_codes (code, description, discount_type, discount_value, min_purchase_amount, max_uses, end_date, is_active) VALUES
('SAVE10', '10% off on any order', 'percentage', 10.00, 0, 1000, '2024-12-31 23:59:59', 1),
('SAVE20', '20% off on orders over $100', 'percentage', 20.00, 100.00, 500, '2024-12-31 23:59:59', 1),
('WELCOME50', '50 dollars off for new users', 'fixed', 50.00, 100.00, 200, '2024-12-31 23:59:59', 1),
('VIPSAVE', 'VIP member 25% discount', 'percentage', 25.00, 0, NULL, '2024-12-31 23:59:59', 1);

-- ========== PAYMENTS ==========

INSERT INTO payments (order_id, amount, payment_method, status, transaction_id) VALUES
(1, 2749.98, 'credit_card', 'completed', 'TXN-2024-001'),
(2, 171.99, 'credit_card', 'completed', 'TXN-2024-002'),
(3, 2101.99, 'paypal', 'completed', 'TXN-2024-003'),
(4, 677.99, 'credit_card', 'pending', 'TXN-2024-004'),
(5, 1183.97, 'debit_card', 'completed', 'TXN-2024-005'),
(6, 397.97, 'credit_card', 'completed', 'TXN-2024-006');

-- ========== INVENTORY LOGS ==========

INSERT INTO inventory_logs (product_id, quantity_change, reason, notes) VALUES
(1, -1, 'purchase', 'Order ORD-2024-0001'),
(1, 5, 'adjustment', 'Restock received from supplier'),
(2, -1, 'purchase', 'Order ORD-2024-0003'),
(3, -1, 'purchase', 'Order ORD-2024-0005'),
(4, -1, 'purchase', 'Order ORD-2024-0005'),
(5, -1, 'purchase', 'Order ORD-2024-0004'),
(6, -1, 'purchase', 'Order ORD-2024-0002'),
(7, -1, 'purchase', 'Order ORD-2024-0006');

-- Verify data was inserted
SELECT 'Users' as entity, COUNT(*) as count FROM users
UNION ALL
SELECT 'Products', COUNT(*) FROM products
UNION ALL
SELECT 'Orders', COUNT(*) FROM orders
UNION ALL
SELECT 'Order Items', COUNT(*) FROM order_items
UNION ALL
SELECT 'Reviews', COUNT(*) FROM reviews;
