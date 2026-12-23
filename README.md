# Olist E-Commerce SQL Analysis

SQL analysis of about 100,000 Brazilian e-commerce orders (2016 to 2018). I used MySQL to answer seven business questions on revenue, product categories, delivery performance, customer retention and seller reliability.

## Dataset

[Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) (Kaggle). It holds 8 linked tables: orders, order items, customers, products, sellers, payments, reviews and a category translation table. Revenue is in Brazilian reais (R$).

## Tools

- MySQL 8 and MySQL Workbench (data import and analysis)
- Excel (monthly revenue chart)
- SQL skills used: multi-table joins, `GROUP BY` and `HAVING`, CTEs, window functions (`LAG`), `CASE WHEN`, date formatting

## Key findings

| Question | Result |
|---|---|
| Total revenue (delivered orders) | R$13.2 million |
| Peak month | November 2017, R$988K (+52% on October) |
| Top 3 categories | Health and beauty, watches and gifts, bed, bath and table (about 26% of categorised revenue) |
| Late delivery vs reviews | 2.57 stars when late vs 4.29 when on time |
| Orders delivered late | About 8% |
| Repeat customers | Only 3% ordered more than once |
| Least reliable sellers | 15% to 23% late, two to three times the average |

## Analysis

### Q1. What is the total revenue from delivered orders?
Delivered orders generated **R$13,221,498** in revenue.

### Q2. How does revenue change month by month?
Monthly revenue grew from about R$112K in January 2017 to a peak of **R$988K in November 2017**, likely driven by Black Friday. After a 26% drop in December, revenue settled at R$830K to R$980K a month through 2018, with no further growth after May. August 2018 was about 51% above August 2017.

![Monthly revenue](screenshots/q2_monthly_revenue_chart.png)

**Recommendation:** plan stock and marketing for the November peak, and investigate why growth flattened in mid-2018.

### Q3. Which categories earn the most revenue?
Health and beauty (R$1.23M), watches and gifts (R$1.17M) and bed, bath and table (R$1.02M) lead. The top 3 make up about 26% of categorised revenue and the top 10 about 63%.

![Top 10 categories](screenshots/q3_top_categories.png)

**Recommendation:** prioritise stock and marketing for these categories, and check whether the long tail of small categories is worth the effort to manage.

### Q4. What is the month-over-month growth rate? (window function)
Growth was fastest in early 2017 (+110% in February, +53% in March). November 2017 jumped 52%, followed by a 26% drop in December. January 2018 rebounded by about 27%, but growth then slowed: April and May were up only 2% and 0.4%, and June fell 12%. Of the 19 months measured, 13 grew and 6 declined.

![Month-over-month growth](screenshots/q4_growth.png)

**Recommendation:** find out what is holding growth back in 2018, for example the low repeat-customer rate (Q6).

### Q5. Do late deliveries get worse reviews?

| Delivery | Orders | Average review score |
|---|---|---|
| On time | 88,652 | 4.29 |
| Late | 7,700 | 2.57 |

About 8% of delivered orders arrived after the estimated date, and these scored 1.7 stars lower. Late delivery is strongly linked to unhappy customers.

![Late delivery vs reviews](screenshots/q5_late_reviews.png)

**Recommendation:** improve on-time delivery, starting with the sellers identified in Q7.

### Q6. What share of customers order more than once?
Only **3.0%** of customers (2,801 of 93,358) placed more than one order, so about 97% bought once and never came back. Customers were counted using `customer_unique_id`, because `customer_id` changes with every order.

![Repeat customers](screenshots/q6_repeat_customers.png)

**Recommendation:** test ways to bring buyers back, such as follow-up offers or loyalty rewards. Even a small rise in the repeat rate adds revenue without extra advertising spend.

### Q7. Which sellers deliver late most often?
The 10 sellers with the most late orders are all in São Paulo state and caused about 1,200 late orders, roughly one in six of all late deliveries. This mostly reflects size: São Paulo holds about 60% of all sellers (1,849 of 3,095), and a ranking by count favours high-volume sellers.

![Sellers by late orders](screenshots/q7_late_sellers.png)

Ranking by **late rate** (sellers with at least 100 orders) gives a different list. None of the top 10 by count appear in it. The least reliable sellers were late on 15% to 23% of orders, against about 8% for the platform. The worst, a seller in Maranhão, delivered 90 of 389 orders late (23.1%).

![Sellers by late rate](screenshots/q7b_late_rate.png)

**Recommendation:** review or warn the sellers with the highest late rates first, since late orders hurt review scores (Q5).

## Data issues found and fixed

- **Duplicated lookup table.** The category translation table had every row repeated, which inflated category-level revenue. I found it because the category total did not reconcile with the overall total. I removed the duplicates and added a primary key so a repeat load is rejected.
- **Sparse early data.** September to December 2016 hold almost no orders (and November is missing), so I left 2016 out of the growth analysis. Month-over-month figures for those months are meaningless.
- **Malformed review row.** One row in the reviews file produced load warnings. The table loaded 99,223 reviews, and the effect on the average scores is negligible.
- **Missing delivery dates.** Orders with no delivery date (cancelled or still in transit) were excluded from the lateness analysis. Revenue questions use delivered orders only.

## Limitations

- The data ends in August 2018, and the first months of 2016 are sparse.
- Q5 and Q7 show that lateness and low scores move together. They do not prove that lateness is the only cause of bad reviews.
- An order with items from several sellers counts once for each seller in the seller analysis, and a late delivery is not always the seller's fault (carrier delays also count).
- A very low repeat rate may partly reflect how customers are identified in the data.

## How to reproduce

1. Download the dataset from Kaggle and unzip it.
2. Create a database called `olist` in MySQL and create the 8 tables.
3. Import each CSV with `LOAD DATA LOCAL INFILE` (blank dates and numbers need `NULLIF`, and the reviews file uses `\r\n` line endings).
4. Run `olist_analysis.sql`.

## Files

- `olist_analysis.sql` holds all queries, with findings as comments
- `results/` holds query results as CSV
- `screenshots/` holds result images and the revenue chart

## Author

Adeyanju. Next project: a Power BI sales dashboard.

[LinkedIn](https://www.linkedin.com/in/bello-adeyanju-891b38274) | [Email](mailto:adeyanjubello58@gmail.com)
