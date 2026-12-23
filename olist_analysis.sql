USE olist;

-- Q1: Total revenue from delivered orders
-- Finding: Delivered orders generated R$13.2 million in revenue over the period.
SELECT ROUND(SUM(oi.price), 2) AS total_revenue
FROM orders o
JOIN order_items oi ON o.order_id = oi.order_id
WHERE o.order_status = 'delivered';

-- Q2: Monthly revenue
-- Finding: Monthly revenue grew from about R$112K in January 2017 to a peak of
-- R$988K in November 2017, a 52% rise on October that likely reflects Black Friday.
-- After a 26% drop in December, revenue settled at R$830K to R$980K a month through
-- 2018, with no further growth after May. August 2018 was about 51% above August 2017.
-- Recommendation: plan stock and marketing for the November peak, and investigate why
-- growth flattened in mid-2018. (2016 has almost no data and was left out of the trend.)
SELECT DATE_FORMAT(o.order_purchase_timestamp, '%Y-%m') AS month,
       ROUND(SUM(oi.price), 2) AS revenue
FROM orders o
JOIN order_items oi ON o.order_id = oi.order_id
WHERE o.order_status = 'delivered'
GROUP BY month
ORDER BY month;

-- Q3: Top 10 categories by revenue
-- Finding: Health & beauty (R$1.23M), watches & gifts (R$1.17M) and bed, bath & table
-- (R$1.02M) are the top three categories, about 26% of categorised revenue. The top 10
-- make up about 63%.
-- Recommendation: prioritise stock and marketing for these categories, and check whether
-- the long tail of smaller categories is worth the effort to manage.
SELECT ct.product_category_name_english AS category,
       ROUND(SUM(oi.price), 2) AS revenue
FROM order_items oi
JOIN orders o ON oi.order_id = o.order_id
JOIN products p ON oi.product_id = p.product_id
JOIN category_translation ct ON p.product_category_name = ct.product_category_name
WHERE o.order_status = 'delivered'
GROUP BY ct.product_category_name_english
ORDER BY revenue DESC
LIMIT 10;

-- Data check: category-level revenue should be slightly below the Q1 total
-- (some products have no category). Result: R$13,045,530.90 vs R$13,221,498.11.
SELECT ROUND(SUM(oi.price), 2) AS revenue_with_category
FROM order_items oi
JOIN orders o ON oi.order_id = o.order_id
JOIN products p ON oi.product_id = p.product_id
JOIN category_translation ct ON p.product_category_name = ct.product_category_name
WHERE o.order_status = 'delivered';

-- Q4: Month-over-month revenue growth (2017-02 onwards; 2016 has too little data)
-- Finding: Growth was fastest in early 2017 (+110% in February, +53% in March). November 2017 jumped 52% on October, likely Black Friday, 
-- followed by a 26% drop in December. Revenue recovered by 27% in January 2018, but growth then slowed: April and May 2018 were up only 2%
--  and 0.4%, and June fell 12%. Of 19 months measured, 13 grew and 6 declined.
-- Recommendation: investigate what is holding growth back in 2018, for example the low repeat-customer rate (Q6).
WITH monthly AS (
    SELECT DATE_FORMAT(o.order_purchase_timestamp, '%Y-%m') AS month,
           SUM(oi.price) AS revenue
    FROM orders o
    JOIN order_items oi ON o.order_id = oi.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY month
),
growth AS (
    SELECT month,
           ROUND(revenue, 2) AS revenue,
           ROUND((revenue - LAG(revenue) OVER (ORDER BY month))
                 / LAG(revenue) OVER (ORDER BY month) * 100, 1) AS growth_pct
    FROM monthly
)
SELECT * FROM growth
WHERE month >= '2017-02'
ORDER BY month;

-- Q5: Do late deliveries get worse reviews?
-- Findings: -About 8% of delivered orders arrived after the estimated date, and these scored an average of 2.57 stars against 4.29 for 
-- on-time orders, a gap of 1.7 points. Late delivery is strongly linked to unhappy customers, so improving on-time delivery should lift 
-- satisfaction. A good starting point would be finding which sellers cause most of the late orders (see Q7). 
SELECT CASE WHEN o.order_delivered_customer_date > o.order_estimated_delivery_date
            THEN 'Late' ELSE 'On time' END AS delivery_status,
       COUNT(*) AS orders,
       ROUND(AVG(r.review_score), 2) AS avg_review_score
FROM orders o
JOIN order_reviews r ON o.order_id = r.order_id
WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date IS NOT NULL
GROUP BY delivery_status;

-- Q6: Repeat customers
-- Findings: Only 3% of customers (2,801 of 93,358) placed more than one order, so about 97% bought once and never came back. Revenue growth 
-- is coming from acquiring new customers, not from retention. The business should test ways to bring buyers back,such as follow-up offers 
-- or loyalty rewards, since even a small rise in the repeat rate would add revenue without extra advertising spend.
WITH customer_orders AS (
    SELECT c.customer_unique_id,
           COUNT(DISTINCT o.order_id) AS order_count
    FROM orders o
    JOIN customers c ON o.customer_id = c.customer_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_unique_id
)
SELECT COUNT(*) AS total_customers,
       SUM(CASE WHEN order_count > 1 THEN 1 ELSE 0 END) AS repeat_customers,
       ROUND(SUM(CASE WHEN order_count > 1 THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS repeat_pct
FROM customer_orders;

-- Q7: Top 10 sellers by number of late deliveries
-- Findings: The 10 sellers with the most late deliveries are all in São Paulo state and together caused about 1,200 late orders, roughly 
-- one in six of all late deliveries. This mostly reflects size, not a regional problem: São Paulo holds about 60% of all sellers (1,849 
-- of 3,095), and a ranking by count favours high-volume sellers. Q7b checks late rates to find which sellers are genuinely unreliable.
SELECT s.seller_id,
       s.seller_city,
       s.seller_state,
       COUNT(DISTINCT o.order_id) AS late_orders
FROM orders o
JOIN order_items oi ON o.order_id = oi.order_id
JOIN sellers s ON oi.seller_id = s.seller_id
WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date IS NOT NULL
  AND o.order_delivered_customer_date > o.order_estimated_delivery_date
GROUP BY s.seller_id, s.seller_city, s.seller_state
ORDER BY late_orders DESC
LIMIT 10;
-- Check: where are the sellers? (SP holds 1,849 of 3,095, about 60%)
SELECT seller_state, COUNT(*) AS sellers
FROM sellers
GROUP BY seller_state
ORDER BY sellers DESC
LIMIT 5;

-- Q7b: Late rate for sellers with at least 100 orders
-- Findings: Among sellers with at least 100 orders, the least reliable have late rates of 15% to 23%, two to three times the platform 
-- average of about 8%. The worst, a seller in Maranhão, delivered 90 of 389 orders late (23.1%). None of these sellers appear in the top
-- 10 by late-order count, which shows why rates matter more than counts: the biggest sellers cause the most late orders in absolute terms,
--  but these smaller sellers are the least reliable. Since late orders average a 2.57 review score against 4.29 for on-time orders (Q5), 
-- the business should review or warn these sellers first."
SELECT s.seller_id,
       s.seller_state,
       COUNT(DISTINCT o.order_id) AS total_orders,
       COUNT(DISTINCT CASE WHEN o.order_delivered_customer_date > o.order_estimated_delivery_date
                           THEN o.order_id END) AS late_orders,
       ROUND(COUNT(DISTINCT CASE WHEN o.order_delivered_customer_date > o.order_estimated_delivery_date
                                 THEN o.order_id END) * 100.0
             / COUNT(DISTINCT o.order_id), 1) AS late_pct
FROM orders o
JOIN order_items oi ON o.order_id = oi.order_id
JOIN sellers s ON oi.seller_id = s.seller_id
WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date IS NOT NULL
GROUP BY s.seller_id, s.seller_state
HAVING COUNT(DISTINCT o.order_id) >= 100
ORDER BY late_pct DESC
LIMIT 10;
