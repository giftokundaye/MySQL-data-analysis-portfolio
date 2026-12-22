-- data analysis


select * 
from menu_items_staging ;

select * 
from order_details_staging ;


-- what were the least and most ordered items? what categories were they in 

select 
	mi.item_name,
    mi.category, 
    count(od.item_id) as total_orders
from 
	order_details_staging as od
join 
	menu_items_staging as mi
on 
	od.item_id = mi.menu_item_id
group by 
	mi.menu_item_id, mi.item_name, mi.category
order by 
	total_orders desc ;
    
    
--  what do the highest spend orders look like ? whivh items did they buy and how much did they spend
    
select 
	od.order_id,
    sum(mi.price) as total_spent,
    group_concat(mi.item_name
separator ', ') as items_ordered
from 
	order_details_staging as od 
join 
	menu_items_staging as mi 
on 
	od.item_id = mi.menu_item_id
group by 	
	od.order_id
order by
	total_spent desc ;
    
    
--  were there certain times that had more or less orders ?

select 
	hour(od.order_time) as order_hour, 
    count(od.order_id) as total_orders
from 
	order_details_staging as od 
group by
	order_hour 
order by 
	total_orders desc ;
    
    
--  which cuisines should we focus on developing more menu items for based on the data ?

select 
	mi.category,
    count(od.item_id) as total_orders, 
    sum(mi.price) as total_revenue 
from 
	order_details_staging as od 
join
	menu_items_staging as mi
on 
	od.item_id = mi.menu_item_id 
group by 
	mi.category
order by
	total_orders desc ; 

-- Total revenue, total orders, average order value

SELECT 
    COUNT(DISTINCT od.order_id) AS total_orders,
    COUNT(*) AS total_items_sold,
    SUM(mi.price) AS total_revenue,
    ROUND(SUM(mi.price) / COUNT(DISTINCT od.order_id), 2) AS avg_order_value
FROM order_details_staging od
JOIN menu_items_staging mi ON od.item_id = mi.menu_item_id;

-- Top 10 items by quantity sold

SELECT 
    mi.item_name,
    mi.category,
    COUNT(*) AS quantity_sold,
    SUM(mi.price) AS item_revenue,
    ROUND(SUM(mi.price) / COUNT(*), 2) AS avg_price_per_sale
FROM order_details_staging od
JOIN menu_items_staging mi ON od.item_id = mi.menu_item_id
GROUP BY mi.menu_item_id, mi.item_name, mi.category
ORDER BY quantity_sold DESC
LIMIT 10;

SELECT 
    mi.category,
    COUNT(*) AS items_sold,
    COUNT(DISTINCT od.order_id) AS orders_involving_category,
    SUM(mi.price) AS category_revenue,
    ROUND(SUM(mi.price) / COUNT(*), 2) AS avg_item_price
FROM order_details_staging od
JOIN menu_items_staging mi ON od.item_id = mi.menu_item_id
GROUP BY mi.category
ORDER BY category_revenue DESC;

-- Daily sales trend

SELECT 
    od.order_date,
    COUNT(DISTINCT od.order_id) AS orders,
    COUNT(*) AS items_sold,
    SUM(mi.price) AS daily_revenue
FROM order_details_staging od
JOIN menu_items_staging mi ON od.item_id = mi.menu_item_id
GROUP BY od.order_date
ORDER BY od.order_date DESC;

-- Sales by weekday and hour (peak times)

SELECT 
    DAYNAME(od.order_date) AS weekday,
    HOUR(od.order_time) AS hour,
    COUNT(DISTINCT od.order_id) AS orders,
    SUM(mi.price) AS revenue
FROM order_details_staging od
JOIN menu_items_staging mi ON od.item_id = mi.menu_item_id
GROUP BY weekday, hour
ORDER BY FIELD(weekday, 'Monday','Tuesday','Wednesday','Thursday','Friday','Saturday','Sunday'), hour;

-- Average price per category vs actual sales price (if you have price changes later)

SELECT 
    mi.category,
    AVG(mi.price) AS avg_menu_price,
    COUNT(DISTINCT od.order_id) AS times_ordered
FROM menu_items_staging mi
LEFT JOIN order_details_staging od ON mi.menu_item_id = od.item_id
GROUP BY mi.category;

-- Distribution of items per order

SELECT 
    items_per_order,
    COUNT(*) AS order_count,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER(), 2) AS percentage
FROM (
    SELECT 
        order_id,
        COUNT(*) AS items_per_order
    FROM order_details_staging
    GROUP BY order_id
) t
GROUP BY items_per_order
ORDER BY items_per_order;

SELECT 
    mi.category,
    mi.item_name,
    COUNT(*) AS qty_sold,
    SUM(mi.price) AS revenue,
    ROUND(100.0 * SUM(mi.price) / SUM(SUM(mi.price)) OVER(), 2) AS revenue_share_pct,
    COUNT(DISTINCT od.order_id) AS unique_orders,
    ROUND(SUM(mi.price) / COUNT(DISTINCT od.order_id), 2) AS avg_revenue_per_order_with_item
FROM order_details_staging od
JOIN menu_items_staging mi ON od.item_id = mi.menu_item_id
GROUP BY mi.category, mi.item_name
ORDER BY revenue DESC;

-- Top item pairs bought together in the same order

SELECT 
    a.item_name AS item_a,
    b.item_name AS item_b,
    COUNT(*) AS times_bought_together,
    ROUND(COUNT(*) * 100.0 / 
        (SELECT COUNT(DISTINCT order_id) FROM order_details_staging), 2) AS pct_of_orders
FROM order_details_staging od1
JOIN order_details_staging od2 ON od1.order_id = od2.order_id AND od1.item_id < od2.item_id
JOIN menu_items_staging a ON od1.item_id = a.menu_item_id
JOIN menu_items_staging b ON od2.item_id = b.menu_item_id
GROUP BY a.item_name, b.item_name
ORDER BY times_bought_together DESC
LIMIT 20;

-- Which items contribute to 80% of revenue?

WITH item_revenue AS (
    SELECT 
        mi.item_name,
        mi.category,
        SUM(mi.price) AS revenue,
        ROUND(100.0 * SUM(mi.price) / SUM(SUM(mi.price)) OVER(), 2) AS revenue_pct
    FROM order_details_staging od
    JOIN menu_items_staging mi ON od.item_id = mi.menu_item_id
    GROUP BY mi.menu_item_id, mi.item_name, mi.category
),
cumulative AS (
    SELECT 
        *,
        ROUND(SUM(revenue_pct) OVER (ORDER BY revenue DESC), 2) AS cumulative_pct
    FROM item_revenue
)
SELECT 
    item_name,
    category,
    revenue,
    revenue_pct,
    cumulative_pct,
    CASE WHEN cumulative_pct <= 80 THEN 'Top 80%' ELSE 'Long Tail' END AS pareto_group
FROM cumulative
ORDER BY revenue DESC;

-- Monthly revenue, orders, and growth

WITH monthly_metrics AS (
    SELECT 
        DATE_FORMAT(order_date, '%Y-%m') AS month_year,
        COUNT(DISTINCT order_id) AS total_orders,
        SUM(mi.price) AS revenue,
        COUNT(*) AS items_sold
    FROM order_details_staging od
    JOIN menu_items_staging mi ON od.item_id = mi.menu_item_id
    GROUP BY month_year
)
SELECT 
    month_year,
    total_orders,
    revenue,
    LAG(revenue) OVER (ORDER BY month_year) AS prev_month_revenue,
    ROUND((revenue - LAG(revenue) OVER (ORDER BY month_year)) / 
          NULLIF(LAG(revenue) OVER (ORDER BY month_year), 0) * 100, 2) AS mom_growth_pct
FROM monthly_metrics
ORDER BY month_year DESC;

-- Monthly item performance with 3-month moving average

WITH monthly_item_sales AS (
    SELECT 
        DATE_FORMAT(od.order_date, '%Y-%m') AS month_year,
        mi.category,
        mi.item_name,
        COUNT(*) AS qty_sold,
        SUM(mi.price) AS revenue
    FROM order_details_staging od
    JOIN menu_items_staging mi ON od.item_id = mi.menu_item_id
    GROUP BY month_year, mi.category, mi.item_name
)
SELECT 
    month_year,
    category,
    item_name,
    qty_sold,
    revenue,
    ROUND(AVG(revenue) OVER (PARTITION BY item_name ORDER BY month_year 
        ROWS BETWEEN 2 PRECEDING AND CURRENT ROW), 2) AS revenue_3m_moving_avg
FROM monthly_item_sales
ORDER BY item_name, month_year DESC;

-- How often categories are bought together

SELECT 
    a.category AS category_a,
    b.category AS category_b,
    COUNT(DISTINCT od1.order_id) AS orders_with_both,
    ROUND(COUNT(DISTINCT od1.order_id) * 100.0 / 
        (SELECT COUNT(DISTINCT order_id) FROM order_details_staging), 2) AS pct_of_total_orders
FROM order_details_staging od1
JOIN order_details_staging od2 ON od1.order_id = od2.order_id AND od1.item_id < od2.item_id
JOIN menu_items_staging a ON od1.item_id = a.menu_item_id
JOIN menu_items_staging b ON od2.item_id = b.menu_item_id
WHERE a.category != b.category
GROUP BY a.category, b.category
ORDER BY orders_with_both DESC;

-- Order value buckets and high-value orders

WITH order_values AS (
    SELECT 
        order_id,
        SUM(mi.price) AS order_value,
        COUNT(*) AS items_in_order
    FROM order_details_staging od
    JOIN menu_items_staging mi ON od.item_id = mi.menu_item_id
    GROUP BY order_id
)
SELECT 
    CASE 
        WHEN order_value < 1000 THEN 'Low (<1k)'
        WHEN order_value < 2500 THEN 'Medium (1k-2.5k)'
        WHEN order_value < 5000 THEN 'High (2.5k-5k)'
        ELSE 'Premium (>5k)' 
    END AS value_bucket,
    COUNT(*) AS order_count,
    ROUND(AVG(order_value), 2) AS avg_value,
    ROUND(SUM(order_value), 2) AS total_revenue_in_bucket,
    ROUND(100.0 * SUM(order_value) / SUM(SUM(order_value)) OVER(), 2) AS revenue_share
FROM order_values
GROUP BY value_bucket
ORDER BY total_revenue_in_bucket DESC;

SELECT 
    mi.category,
    mi.item_name,
    COUNT(*) AS qty_sold,
    SUM(mi.price) AS revenue,
    ROUND(100.0 * SUM(mi.price) / SUM(SUM(mi.price)) OVER(), 2) AS revenue_share,
    COUNT(DISTINCT od.order_id) AS unique_orders,
    ROUND(SUM(mi.price) / NULLIF(COUNT(DISTINCT od.order_id),0), 2) AS avg_revenue_per_order,
    ROUND(COUNT(*) * 1.0 / NULLIF(COUNT(DISTINCT od.order_id),0), 2) AS avg_qty_per_order,
    DENSE_RANK() OVER (ORDER BY SUM(mi.price) DESC) AS revenue_rank
FROM order_details_staging od
JOIN menu_items_staging mi ON od.item_id = mi.menu_item_id
GROUP BY mi.category, mi.item_name
ORDER BY revenue DESC;