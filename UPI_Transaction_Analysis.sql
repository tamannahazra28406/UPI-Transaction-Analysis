DROP TABLE IF EXISTS upi_transactions CASCADE;
DROP TABLE IF EXISTS merchants CASCADE;
DROP TABLE IF EXISTS users CASCADE;

SELECT setseed(0.42);  

CREATE TABLE users (
    user_id  INT PRIMARY KEY,
    city     TEXT
);

CREATE TABLE merchants (
    merchant_id    INT PRIMARY KEY,
    merchant_name  TEXT,
    category       TEXT
);

CREATE TABLE upi_transactions (
    txn_id       BIGSERIAL PRIMARY KEY,
    sender_id    INT NOT NULL REFERENCES users (user_id),
    receiver_id  INT REFERENCES users (user_id),          
    merchant_id  INT REFERENCES merchants (merchant_id),  
    amount       NUMERIC(12, 2) NOT NULL CHECK (amount > 0),
    txn_time     TIMESTAMP NOT NULL,
    status       TEXT NOT NULL CHECK (status IN ('SUCCESS', 'FAILED')),
    CHECK ((receiver_id IS NULL) <> (merchant_id IS NULL)) 
);

INSERT INTO users (user_id, city)
SELECT g,
       (ARRAY['Hyderabad','Bengaluru','Mumbai','Delhi','Chennai','Pune','Kolkata','Visakhapatnam'])[1 + floor(random() * 8)::int]
FROM generate_series(1, 2000) AS g;


INSERT INTO merchants (merchant_id, merchant_name, category)
SELECT g, cat || ' Store ' || g, cat
FROM (
    SELECT g,
           (ARRAY['Grocery','Food Delivery','Fuel','Travel','Electronics','Pharmacy','Utilities','Entertainment'])[1 + (g % 8)] AS cat
    FROM generate_series(1, 60) AS g
) AS m;

-
INSERT INTO upi_transactions (sender_id, receiver_id, merchant_id, amount, txn_time, status)
WITH raw AS MATERIALIZED (
    SELECT 1 + floor(2000 * power(random(), 1.5))::int                       AS sender,       
           1 + floor(2000 * random())::int                                   AS rcv_raw,
           1 + floor(60 * power(random(), 2.5))::int                         AS mid,          
           random() < 0.70                                                   AS to_merchant,  
           sqrt(-2 * ln(1 - random())) * cos(2 * pi() * random())            AS z,           
           random() AS r_day,  random() AS r_day2,
           random() AS r_hour, random() AS r_hour2,
           random() AS r_status,
           floor(3600 * random())::int                                       AS sec
    FROM generate_series(1, 60000)
),
shaped AS MATERIALIZED (
    SELECT *,
           CASE WHEN r_day < 0.75 THEN floor(365 * r_day2) ELSE floor(365 * sqrt(r_day2)) END AS day_off,   
           CASE WHEN r_hour < 0.70 THEN 8 + floor(15 * r_hour2) ELSE floor(24 * r_hour2) END  AS hr         
    FROM raw
)
SELECT sender,
       CASE WHEN to_merchant THEN NULL
            WHEN rcv_raw = sender THEN rcv_raw % 2000 + 1             
            ELSE rcv_raw END,
       CASE WHEN to_merchant THEN mid END,
       LEAST(20000, GREATEST(1, ROUND(exp(CASE WHEN to_merchant THEN 5.5 + 1.0 * z ELSE 6.2 + 1.1 * z END)::numeric, 2))),
       TIMESTAMP '2025-01-01' + day_off * INTERVAL '1 day' + hr * INTERVAL '1 hour' + sec * INTERVAL '1 second',
       CASE WHEN r_status < 0.96 THEN 'SUCCESS' ELSE 'FAILED' END
FROM shaped;


INSERT INTO upi_transactions (sender_id, receiver_id, merchant_id, amount, txn_time, status)
WITH bursts AS MATERIALIZED (
    SELECT u AS sender, k,
           TIMESTAMP '2025-02-01 14:00' + (u - 1801) * INTERVAL '20 days' AS start_time,
           15 + floor(random() * 55)::int                                  AS gap_sec
    FROM generate_series(1801, 1812) AS u
    CROSS JOIN LATERAL generate_series(1, 4 + (u % 5)) AS k
)
SELECT sender,
       (sender + k * 37) % 2000 + 1,
       NULL,
       ROUND((30000 + random() * 65000)::numeric, 2),
       start_time + SUM(gap_sec) OVER (PARTITION BY sender ORDER BY k) * INTERVAL '1 second',
       'SUCCESS'
FROM bursts;


INSERT INTO upi_transactions (sender_id, receiver_id, merchant_id, amount, txn_time, status)
SELECT 100 + g,
       (100 + g + 500) % 2000 + 1,
       NULL,
       ROUND((25000 + random() * 55000)::numeric, 2),
       TIMESTAMP '2025-01-01' + floor(random() * 365) * INTERVAL '1 day' + floor(random() * 86400) * INTERVAL '1 second',
       'SUCCESS'
FROM generate_series(1, 150) AS g;

INSERT INTO upi_transactions (sender_id, receiver_id, merchant_id, amount, txn_time, status)
SELECT u,
       (u + 700) % 2000 + 1,
       NULL,
       ROUND((40000 + random() * 30000)::numeric, 2),
       TIMESTAMP '2025-06-01 11:00' + (u - 1701) * INTERVAL '1 day' + (k - 1) * INTERVAL '3 minutes',
       'SUCCESS'
FROM generate_series(1701, 1706) AS u
CROSS JOIN generate_series(1, 2) AS k;

CREATE INDEX idx_txn_time   ON upi_transactions (txn_time);
CREATE INDEX idx_txn_sender ON upi_transactions (sender_id, txn_time);
ANALYZE;

-- quick look at what was loaded
SELECT (SELECT COUNT(*) FROM users)            AS users,
       (SELECT COUNT(*) FROM merchants)        AS merchants,
       (SELECT COUNT(*) FROM upi_transactions) AS transactions;


WITH monthly AS (
    SELECT DATE_TRUNC('month', txn_time)::date AS month,
           COUNT(DISTINCT sender_id)           AS monthly_active_users,
           COUNT(*)                            AS successful_txns,
           SUM(amount)                         AS total_value
    FROM upi_transactions
    WHERE status = 'SUCCESS'
    GROUP BY 1
)
SELECT month,
       monthly_active_users,
       successful_txns,
       total_value,
       ROUND(100.0 * (monthly_active_users - LAG(monthly_active_users) OVER (ORDER BY month))
                   / NULLIF(LAG(monthly_active_users) OVER (ORDER BY month), 0), 1) AS mau_growth_pct
FROM monthly
ORDER BY month;


DROP VIEW IF EXISTS flagged_txns;
CREATE VIEW flagged_txns AS
WITH large AS (
    SELECT txn_id, sender_id, receiver_id, amount, txn_time
    FROM upi_transactions
    WHERE status = 'SUCCESS' AND amount >= 25000
),
windowed AS (
    SELECT *,
           COUNT(*)    OVER w AS large_txns_in_10_min,
           SUM(amount) OVER w AS amount_in_10_min
    FROM large
    WINDOW w AS (PARTITION BY sender_id ORDER BY txn_time
                 RANGE BETWEEN INTERVAL '10 minutes' PRECEDING AND CURRENT ROW)
)
SELECT * FROM windowed WHERE large_txns_in_10_min >= 3;


SELECT * FROM flagged_txns ORDER BY sender_id, txn_time;


SELECT sender_id,
       COUNT(*)                  AS flagged_txns,
       MIN(txn_time)             AS first_flag_time,
       MAX(large_txns_in_10_min) AS max_large_txns_in_10_min,
       MAX(amount_in_10_min)     AS peak_amount_in_10_min
FROM flagged_txns
GROUP BY sender_id
ORDER BY peak_amount_in_10_min DESC;


DROP VIEW IF EXISTS merchant_tiers;
CREATE VIEW merchant_tiers AS
WITH merchant_value AS (
    SELECT m.merchant_id, m.merchant_name, m.category,
           COUNT(*)      AS txns,
           SUM(t.amount) AS total_value
    FROM upi_transactions t
    JOIN merchants m ON m.merchant_id = t.merchant_id
    WHERE t.status = 'SUCCESS'
    GROUP BY m.merchant_id, m.merchant_name, m.category
),
bucketed AS (
    SELECT *, NTILE(4) OVER (ORDER BY total_value DESC) AS tier_no
    FROM merchant_value
)
SELECT *,
       CASE tier_no WHEN 1 THEN 'Tier 1 - Platinum'
                    WHEN 2 THEN 'Tier 2 - Gold'
                    WHEN 3 THEN 'Tier 3 - Silver'
                    ELSE        'Tier 4 - Bronze' END AS tier_name
FROM bucketed;


SELECT * FROM merchant_tiers ORDER BY total_value DESC;


SELECT tier_name,
       COUNT(*)                                                            AS merchants,
       SUM(total_value)                                                    AS tier_value,
       ROUND(100.0 * SUM(total_value) / SUM(SUM(total_value)) OVER (), 1)  AS value_share_pct
FROM merchant_tiers
GROUP BY tier_no, tier_name
ORDER BY tier_no;



DROP VIEW IF EXISTS daily_running_total;
CREATE VIEW daily_running_total AS
WITH daily AS (
    SELECT txn_time::date AS txn_date,
           COUNT(*)       AS txns,
           SUM(amount)    AS daily_value
    FROM upi_transactions
    WHERE status = 'SUCCESS'
    GROUP BY 1
)
SELECT txn_date,
       txns,
       daily_value,
       SUM(daily_value) OVER (ORDER BY txn_date ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS running_total,
       ROUND(AVG(daily_value) OVER (ORDER BY txn_date ROWS BETWEEN 6 PRECEDING AND CURRENT ROW), 2) AS moving_avg_7d
FROM daily;

SELECT * FROM daily_running_total ORDER BY txn_date;


SELECT check_name, passed
FROM (
    SELECT 1 AS n, 'Monthly active users covers all 12 months' AS check_name,
           (SELECT COUNT(DISTINCT DATE_TRUNC('month', txn_time)) FROM upi_transactions WHERE status = 'SUCCESS') = 12 AS passed
    UNION ALL
    SELECT 2, 'Fraud rule catches exactly the 12 planted users (1801-1812)',
           (SELECT COUNT(DISTINCT sender_id) FROM flagged_txns) = 12
           AND (SELECT MIN(sender_id) FROM flagged_txns) >= 1801
           AND (SELECT MAX(sender_id) FROM flagged_txns) <= 1812
    UNION ALL
    SELECT 3, 'No false alarms: genuine large senders (101-250) and near-miss users (1701-1706) not flagged',
           NOT EXISTS (SELECT 1 FROM flagged_txns
                       WHERE sender_id BETWEEN 101 AND 250 OR sender_id BETWEEN 1701 AND 1706)
    UNION ALL
    SELECT 4, 'Merchant tiers are equal-sized (each tier within 1 merchant of the others)',
           (SELECT MAX(c) - MIN(c) FROM (SELECT COUNT(*) AS c FROM merchant_tiers GROUP BY tier_no) t) <= 1
    UNION ALL
    SELECT 5, 'Tier value shares add up to 100%',
           (SELECT ABS(SUM(total_value) - (SELECT SUM(amount) FROM upi_transactions
                                           WHERE status = 'SUCCESS' AND merchant_id IS NOT NULL)) FROM merchant_tiers) < 0.01
    UNION ALL
    SELECT 6, 'Running total ends at the grand total of successful payments',
           (SELECT running_total FROM daily_running_total ORDER BY txn_date DESC LIMIT 1)
           = (SELECT SUM(amount) FROM upi_transactions WHERE status = 'SUCCESS')
    UNION ALL
    SELECT 7, 'Running total never decreases',
           NOT EXISTS (SELECT 1 FROM (SELECT running_total - LAG(running_total) OVER (ORDER BY txn_date) AS d
                                      FROM daily_running_total) x WHERE d < 0)
) c
ORDER BY n;
