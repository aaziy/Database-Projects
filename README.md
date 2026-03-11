# Database Projects

## Overview

This project demonstrates **Database fundamentals and advanced concepts**, covering relational and non-relational database design, SQL queries, indexing strategies, transactions, and real-world application patterns. Databases are critical for any modern application requiring persistent data storage and retrieval.

This comprehensive guide covers SQL fundamentals, database schema design, query optimization, ACID properties, relationships, and best practices for building scalable database systems.

---

## Table of Contents

1. [What is a Database?](#what-is-a-database)
2. [Relational Databases](#relational-databases)
3. [SQL Fundamentals](#sql-fundamentals)
4. [Database Design](#database-design)
5. [Relationships and Foreign Keys](#relationships-and-foreign-keys)
6. [Normalization](#normalization)
7. [Advanced Queries](#advanced-queries)
8. [Transactions and ACID](#transactions-and-acid)
9. [Indexing and Performance](#indexing-and-performance)
10. [Query Optimization](#query-optimization)
11. [NoSQL Databases](#nosql-databases)
12. [Database Security](#database-security)
13. [Backup and Recovery](#backup-and-recovery)
14. [Interview Questions](#interview-questions)

---

## What is a Database?

A **database** is an organized collection of structured data stored and accessed electronically. Databases enable:
- **Data persistence** - Save data permanently
- **Data retrieval** - Query and retrieve specific information
- **Data integrity** - Maintain accuracy and consistency
- **Concurrent access** - Multiple users accessing data simultaneously
- **Security** - Control who can access what data

### Types of Databases

```
Databases
├── Relational (SQL)
│   ├── MySQL
│   ├── PostgreSQL
│   ├── Microsoft SQL Server
│   └── Oracle
├── NoSQL
│   ├── Document (MongoDB)
│   ├── Key-Value (Redis)
│   ├── Graph (Neo4j)
│   └── Column-Family (Cassandra)
└── Specialized
    ├── Time-Series (InfluxDB)
    ├── Search (Elasticsearch)
    └── Data Warehouse (Snowflake)
```

---

## Relational Databases

### Core Concepts

**Tables** - Collections of rows and columns  
**Rows** - Individual records (tuples)  
**Columns** - Attributes (fields)  
**Primary Key** - Unique identifier for each row  
**Foreign Key** - Reference to primary key in another table  
**Schema** - Structure of tables and relationships  

### Example Table Structure

```
USERS Table
┌────┬───────┬───────┬──────────┐
│ ID │ Name  │ Email │ Phone    │
├────┼───────┼───────┼──────────┤
│ 1  │ John  │ j@... │ 555-0001 │
│ 2  │ Jane  │ j@... │ 555-0002 │
│ 3  │ Bob   │ b@... │ 555-0003 │
└────┴───────┴───────┴──────────┘
  ▲
  │ Primary Key (ID)
```

---

## SQL Fundamentals

### Data Definition Language (DDL)

```sql
-- Create table
CREATE TABLE users (
    id INT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(100) NOT NULL,
    email VARCHAR(100) UNIQUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Alter table
ALTER TABLE users ADD COLUMN phone VARCHAR(20);
ALTER TABLE users DROP COLUMN phone;
ALTER TABLE users MODIFY COLUMN name VARCHAR(150);

-- Drop table
DROP TABLE users;

-- Drop database
DROP DATABASE myapp;
```

### Data Manipulation Language (DML)

```sql
-- INSERT
INSERT INTO users (name, email) VALUES ('John', 'john@example.com');
INSERT INTO users (name, email) VALUES 
    ('Jane', 'jane@example.com'),
    ('Bob', 'bob@example.com');

-- SELECT (Query)
SELECT * FROM users;                           -- All columns
SELECT id, name, email FROM users;             -- Specific columns
SELECT * FROM users WHERE id = 1;              -- Filtering
SELECT * FROM users ORDER BY name ASC;         -- Sorting
SELECT DISTINCT name FROM users;               -- Unique values
SELECT COUNT(*) FROM users;                    -- Aggregation

-- UPDATE
UPDATE users SET email = 'newemail@example.com' WHERE id = 1;
UPDATE users SET name = 'John Doe', email = 'john@example.com' WHERE id = 1;

-- DELETE
DELETE FROM users WHERE id = 1;
DELETE FROM users;                             -- ❌ DANGEROUS: Deletes all!
```

### Data Control Language (DCL)

```sql
-- Grant permissions
GRANT SELECT, INSERT ON myapp.* TO 'user'@'localhost';
GRANT ALL PRIVILEGES ON myapp.* TO 'admin'@'localhost';

-- Revoke permissions
REVOKE SELECT ON myapp.* FROM 'user'@'localhost';
REVOKE ALL PRIVILEGES ON myapp.* FROM 'user'@'localhost';
```

---

## Database Design

### Entity-Relationship Model (ER)

```
┌────────────┐         ┌──────────┐
│   Users    │ 1──────M│  Orders  │
├────────────┤         ├──────────┤
│ user_id PK │         │ order_id │
│ name       │         │ user_id  │
│ email      │         │ amount   │
│ phone      │         │ date     │
└────────────┘         └──────────┘
  1 user has
  many orders
```

### Database Design Best Practices

```sql
-- ❌ WRONG: Storing multiple values in one column
CREATE TABLE products (
    id INT PRIMARY KEY,
    name VARCHAR(100),
    tags VARCHAR(500)  -- "electronics,gadgets,tech"
);

-- ✓ CORRECT: Normalize with separate table
CREATE TABLE products (
    id INT PRIMARY KEY,
    name VARCHAR(100)
);

CREATE TABLE product_tags (
    product_id INT,
    tag_id INT,
    PRIMARY KEY (product_id, tag_id),
    FOREIGN KEY (product_id) REFERENCES products(id)
);

CREATE TABLE tags (
    id INT PRIMARY KEY,
    name VARCHAR(50)
);
```

---

## Relationships and Foreign Keys

### One-to-One

```sql
CREATE TABLE users (
    id INT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(100)
);

CREATE TABLE user_profiles (
    id INT PRIMARY KEY AUTO_INCREMENT,
    user_id INT UNIQUE,
    bio TEXT,
    avatar_url VARCHAR(255),
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);
```

### One-to-Many

```sql
CREATE TABLE customers (
    id INT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(100)
);

CREATE TABLE orders (
    id INT PRIMARY KEY AUTO_INCREMENT,
    customer_id INT NOT NULL,
    order_date DATE,
    total_amount DECIMAL(10, 2),
    FOREIGN KEY (customer_id) REFERENCES customers(id) ON DELETE CASCADE
);

-- Query
SELECT c.name, COUNT(o.id) as order_count
FROM customers c
LEFT JOIN orders o ON c.id = o.customer_id
GROUP BY c.id;
```

### Many-to-Many

```sql
CREATE TABLE students (
    id INT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(100)
);

CREATE TABLE courses (
    id INT PRIMARY KEY AUTO_INCREMENT,
    title VARCHAR(100)
);

CREATE TABLE student_courses (
    student_id INT,
    course_id INT,
    enrolled_date DATE,
    PRIMARY KEY (student_id, course_id),
    FOREIGN KEY (student_id) REFERENCES students(id),
    FOREIGN KEY (course_id) REFERENCES courses(id)
);

-- Query
SELECT s.name, GROUP_CONCAT(c.title) as courses
FROM students s
LEFT JOIN student_courses sc ON s.id = sc.student_id
LEFT JOIN courses c ON sc.course_id = c.id
GROUP BY s.id;
```

---

## Normalization

### Normal Forms

**First Normal Form (1NF)**
- All values atomic (indivisible)
- No repeating groups
- Example: Store tags in separate table, not "tag1, tag2, tag3"

**Second Normal Form (2NF)**
- 1NF + Remove partial dependencies
- Non-key attributes depend on entire primary key
- Example: Don't store manufacturer details in products table with composite key

**Third Normal Form (3NF)**
- 2NF + Remove transitive dependencies
- Non-key attributes depend only on primary key
- Example: Don't store city when you have state (city→state→pk)

```sql
-- Example: Violates 3NF (Student stores Course Instructor Address)
CREATE TABLE student_enrollments (
    student_id INT,
    course_id INT,
    instructor_id INT,
    instructor_name VARCHAR(100),        -- Depends on instructor_id, not student
    instructor_address VARCHAR(255),     -- Transitive dependency
    PRIMARY KEY (student_id, course_id)
);

-- ✓ CORRECT: Normalize to 3NF
CREATE TABLE instructors (
    id INT PRIMARY KEY,
    name VARCHAR(100),
    address VARCHAR(255)
);

CREATE TABLE student_enrollments (
    student_id INT,
    course_id INT,
    instructor_id INT,
    PRIMARY KEY (student_id, course_id),
    FOREIGN KEY (instructor_id) REFERENCES instructors(id)
);
```

---

## Advanced Queries

### JOIN Operations

```sql
-- INNER JOIN (Only matching rows)
SELECT 
    o.id, 
    c.name, 
    o.amount
FROM orders o
INNER JOIN customers c ON o.customer_id = c.id;

-- LEFT JOIN (All from left table, matching from right)
SELECT 
    c.name, 
    COUNT(o.id) as orders
FROM customers c
LEFT JOIN orders o ON c.id = o.customer_id
GROUP BY c.id;

-- RIGHT JOIN (All from right table, matching from left)
SELECT 
    c.name, 
    o.id
FROM customers c
RIGHT JOIN orders o ON c.id = o.customer_id;

-- FULL OUTER JOIN (All from both tables)
SELECT 
    c.name, 
    o.id
FROM customers c
FULL OUTER JOIN orders o ON c.id = o.customer_id;

-- Self JOIN (Table joins itself)
SELECT 
    e1.name as employee,
    e2.name as manager
FROM employees e1
LEFT JOIN employees e2 ON e1.manager_id = e2.id;
```

### Aggregation Functions

```sql
SELECT 
    customer_id,
    COUNT(*) as total_orders,
    SUM(amount) as total_spent,
    AVG(amount) as avg_order,
    MIN(amount) as min_order,
    MAX(amount) as max_order
FROM orders
GROUP BY customer_id
HAVING total_spent > 100;
```

### Subqueries

```sql
-- Scalar subquery
SELECT 
    name,
    (SELECT COUNT(*) FROM orders WHERE customer_id = c.id) as order_count
FROM customers c;

-- IN subquery
SELECT * 
FROM products
WHERE category_id IN (
    SELECT id FROM categories WHERE active = 1
);

-- EXISTS subquery
SELECT c.name
FROM customers c
WHERE EXISTS (
    SELECT 1 FROM orders o WHERE o.customer_id = c.id
);

-- CTE (Common Table Expression)
WITH top_customers AS (
    SELECT customer_id, SUM(amount) as total
    FROM orders
    GROUP BY customer_id
    HAVING total > 1000
)
SELECT c.name, tc.total
FROM customers c
JOIN top_customers tc ON c.id = tc.customer_id;
```

---

## Transactions and ACID

### ACID Properties

**Atomicity** - All or nothing (transaction completes fully or not at all)  
**Consistency** - Data remains in valid state  
**Isolation** - Concurrent transactions don't interfere  
**Durability** - Committed changes persist despite failures  

### Transaction Management

```sql
-- Basic transaction
START TRANSACTION;

UPDATE accounts SET balance = balance - 100 WHERE id = 1;
UPDATE accounts SET balance = balance + 100 WHERE id = 2;

COMMIT;  -- Save changes
-- ROLLBACK;  -- Undo changes

-- Savepoints
START TRANSACTION;

UPDATE accounts SET balance = balance - 50 WHERE id = 1;
SAVEPOINT before_fee;

UPDATE accounts SET balance = balance - 5 WHERE id = 1;

ROLLBACK TO SAVEPOINT before_fee;  -- Undo only the fee
COMMIT;
```

### Isolation Levels

```sql
-- Set isolation level
SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
SET TRANSACTION ISOLATION LEVEL REPEATABLE READ;
SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;
```

---

## Indexing and Performance

### Creating Indexes

```sql
-- Single column index
CREATE INDEX idx_email ON users(email);

-- Composite index
CREATE INDEX idx_customer_date ON orders(customer_id, order_date);

-- Unique index
CREATE UNIQUE INDEX idx_user_email ON users(email);

-- Full-text index (for text search)
CREATE FULLTEXT INDEX idx_product_search ON products(name, description);

-- View indexes
SHOW INDEXES FROM users;

-- Drop index
DROP INDEX idx_email ON users;
```

### Index Trade-offs

```
Advantages:
✓ Faster SELECT queries
✓ Faster WHERE clauses
✓ Faster JOIN operations
✓ Enforce uniqueness

Disadvantages:
✗ Slower INSERT/UPDATE/DELETE
✗ Extra memory usage
✗ Maintenance overhead
```

### When to Use Indexes

```
✓ DO create indexes on:
  - Primary keys (automatic)
  - Foreign keys (for JOINs)
  - Frequently filtered columns
  - Sort keys
  - Large tables

✗ DON'T create indexes on:
  - Small tables
  - Columns with low selectivity (few unique values)
  - Columns with many NULLs
  - Frequently updated columns
```

---

## Query Optimization

### Explain Plan

```sql
-- Analyze query execution
EXPLAIN SELECT * FROM users WHERE email = 'john@example.com';

-- Detailed analysis
EXPLAIN FORMAT=JSON SELECT * FROM orders WHERE customer_id = 1;
```

### Optimization Techniques

```sql
-- ❌ WRONG: N+1 problem
SELECT * FROM customers;
-- Then for each customer:
// SELECT * FROM orders WHERE customer_id = ?

-- ✓ CORRECT: Single query with JOIN
SELECT c.*, o.id, o.amount
FROM customers c
LEFT JOIN orders o ON c.id = o.customer_id;

-- ❌ WRONG: Full table scan
SELECT * FROM orders WHERE EXTRACT(YEAR FROM date) = 2024;

-- ✓ CORRECT: Use index-friendly WHERE
SELECT * FROM orders 
WHERE date >= '2024-01-01' AND date < '2025-01-01';

-- ❌ WRONG: Functions prevent index usage
SELECT * FROM products WHERE UPPER(name) = 'LAPTOP';

-- ✓ CORRECT: Store in consistent case
SELECT * FROM products WHERE name = 'LAPTOP';

-- ❌ WRONG: OR with different columns (expensive)
SELECT * FROM orders 
WHERE customer_id = 1 OR product_id = 5;

-- ✓ CORRECT: Use UNION if needed
SELECT * FROM orders WHERE customer_id = 1
UNION
SELECT * FROM orders WHERE product_id = 5;
```

---

## NoSQL Databases

### MongoDB Example

```javascript
// Insert
db.users.insertOne({
    name: "John",
    email: "john@example.com",
    profile: {
        bio: "Developer",
        location: "New York"
    },
    tags: ["javascript", "nodejs"]
});

// Find
db.users.find({ email: "john@example.com" });
db.users.find({ "profile.location": "New York" });

// Update
db.users.updateOne(
    { email: "john@example.com" },
    { $set: { "profile.bio": "Senior Developer" } }
);

// Delete
db.users.deleteOne({ email: "john@example.com" });
```

### Redis Example

```javascript
// Key-Value storage
SET user:1:name "John"
SET user:1:email "john@example.com"
GET user:1:name  // "John"

// Lists
LPUSH tasks "task1"
LPUSH tasks "task2"
LRANGE tasks 0 -1  // All tasks

// Sets
SADD tags "javascript"
SADD tags "nodejs"
SMEMBERS tags

// Hashes
HSET user:1 name "John"
HSET user:1 email "john@example.com"
HGETALL user:1
```

---

## Database Security

### SQL Injection Prevention

```sql
-- ❌ WRONG: Vulnerable to SQL injection
SELECT * FROM users WHERE email = '" + userInput + "'

-- ✓ CORRECT: Use prepared statements
PREPARE stmt FROM 'SELECT * FROM users WHERE email = ?';
SET @email = 'john@example.com';
EXECUTE stmt USING @email;

-- PHP with PDO
$stmt = $pdo->prepare('SELECT * FROM users WHERE email = ?');
$stmt->execute([$userEmail]);

-- Node.js with parameterized queries
db.query('SELECT * FROM users WHERE email = ?', [userEmail])
```

### Access Control

```sql
-- Create user with limited privileges
CREATE USER 'app_user'@'localhost' IDENTIFIED BY 'password';
GRANT SELECT, INSERT, UPDATE ON myapp.* TO 'app_user'@'localhost';

-- Read-only user
GRANT SELECT ON myapp.* TO 'readonly'@'localhost';

-- Admin user
GRANT ALL PRIVILEGES ON *.* TO 'admin'@'localhost' WITH GRANT OPTION;
```

### Encryption

```sql
-- Encrypt sensitive data
CREATE TABLE users (
    id INT PRIMARY KEY,
    name VARCHAR(100),
    email VARCHAR(100),
    password_hash VARCHAR(255),  -- Never store plain passwords
    ssn VARBINARY(255)           -- Encrypted column
);

-- Encrypt on insert
INSERT INTO users (ssn) VALUES (AES_ENCRYPT('123-45-6789', 'key'));

-- Decrypt on select
SELECT AES_DECRYPT(ssn, 'key') FROM users;
```

---

## Backup and Recovery

### Backup Strategies

```bash
# MySQL backup
mysqldump -u root -p myapp > backup.sql

# PostgreSQL backup
pg_dump myapp > backup.sql

# Backup with compression
mysqldump -u root -p myapp | gzip > backup.sql.gz

# Restore from backup
mysql -u root -p myapp < backup.sql

# Incremental backup (MySQL)
FLUSH BINARY LOGS;
```

### Recovery Procedures

```sql
-- Point-in-time recovery
RESTORE DATABASE myapp FROM DISK = 'backup.bak'
WITH RECOVERY, STOPAT = '2024-03-12 15:30:00';

-- Test backup integrity
RESTORE VERIFYONLY FROM DISK = 'backup.bak';
```

---

## Best Practices

| Practice | Why | Example |
|----------|-----|---------|
| **Use constraints** | Data integrity | PRIMARY KEY, UNIQUE, NOT NULL, CHECK |
| **Normalize early** | Reduce redundancy | Split into separate tables |
| **Index wisely** | Query performance | Index frequently filtered columns |
| **Prepared statements** | Security | Prevent SQL injection |
| **Transactions** | Data consistency | Group related operations |
| **Meaningful names** | Readability | `user_created_at` not `uca` |
| **Backup regularly** | Disaster recovery | Daily full + hourly incremental |
| **Monitor performance** | Optimization | Use EXPLAIN, track slow queries |
| **Limit user privileges** | Security | Grant only needed permissions |
| **Validate input** | Data quality | Check constraints, ranges |

---

## Learning Path

**Phase 1: Fundamentals (Days 1-2)**
- Database concepts
- CREATE, SELECT, INSERT, UPDATE, DELETE
- Data types and constraints
- Basic filtering and sorting

**Phase 2: Intermediate (Days 3-4)**
- JOINs and relationships
- GROUP BY and aggregation
- Subqueries and CTEs
- Transactions basics

**Phase 3: Advanced (Days 5-6)**
- Normalization
- Indexing strategy
- Query optimization
- Performance tuning

**Phase 4: Real-World (Days 7-8)**
- Database design
- Schema migration
- Backup and recovery
- Security implementation

---

## Key Takeaways

1. **Databases are fundamental** - Essential for any application requiring persistent data
2. **Proper schema design** - Normalize to reduce redundancy and maintain consistency
3. **Relationships matter** - Use foreign keys to enforce referential integrity
4. **Indexes improve performance** - But use wisely to avoid update slowdowns
5. **Security is critical** - Use prepared statements, encryption, access control
6. **Transactions ensure consistency** - ACID properties guarantee reliability
7. **Monitor and optimize** - Regular analysis prevents performance issues
8. **Backup religiously** - Regular backups are insurance against data loss

---

## Common Interview Questions

**Q: What's the difference between INNER JOIN and OUTER JOIN?**
A: INNER JOIN returns only matching rows; OUTER JOIN includes unmatched rows from one or both tables.

**Q: Explain ACID properties.**
A: Atomicity (all-or-nothing), Consistency (valid state), Isolation (no interference), Durability (persistent after commit).

**Q: What's database normalization?**
A: Process of organizing data to eliminate redundancy and ensure data integrity through normal forms (1NF, 2NF, 3NF).

**Q: How do indexes improve performance?**
A: Indexes create sorted data structures allowing faster lookups, but they slow down INSERT/UPDATE/DELETE operations.

**Q: What's the difference between DELETE and TRUNCATE?**
A: DELETE removes rows one-by-one (reversible with rollback); TRUNCATE removes all rows (faster, can't rollback in autocommit mode).

**Q: How do you prevent SQL injection?**
A: Use prepared statements with parameterized queries instead of string concatenation.

**Q: What's the N+1 problem?**
A: Fetching a parent record then executing individual queries for each child (N+1 total), instead of using JOIN.

---

## Tools and Platforms

```
Database Clients:
- MySQL Workbench
- pgAdmin (PostgreSQL)
- DBeaver (Universal)
- DataGrip (IDE)

Cloud Databases:
- AWS RDS (Relational)
- Amazon DynamoDB (NoSQL)
- Google Cloud SQL
- Azure SQL Database

Command Line:
- mysql
- psql (PostgreSQL)
- mongosh (MongoDB)
- redis-cli
```

---

## Author

**Muhammad Aziq Rauf**
- GitHub: [@aaziy](https://github.com/aaziy)
- Email: muhammadaaziq179@gmail.com
- University: FAST-NUCES

---

## License

This project is open source and available for educational and professional use.

---

## References

1. "SQL Performance Explained" - Markus Winand
2. "Database Design for Mere Mortals" - Michael J. Hernandez
3. "The Art of SQL" - Stephane Faroult
4. MySQL Official Documentation
5. PostgreSQL Official Documentation
6. MongoDB Documentation

---

*Last Updated: March 12, 2026*  
*Version: 1.0.0*
