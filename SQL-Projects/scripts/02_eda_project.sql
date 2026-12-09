select * from gold.dim_customers

--database exploration


select * from INFORMATION_SCHEMA.TABLES

select * from INFORMATION_SCHEMA.COLUMNS
where TABLE_NAME='dim_customers'

--dimension exploration


select distinct country
from gold.dim_customers

select distinct category,subcategory,product_name
from gold.dim_products
order by 1,2,3



--date exploration


select min(order_date) as first_order_date,
max(order_date) as last_order_date,
datediff(MONTH,min(order_date),max(order_date)) as order_range_months
from
gold.fact_sales

select min(birthdate) as oldest_bithdate,
datediff(year,min(birthdate),GETDATE()) as oldest_age,
max(birthdate) as youngest_birthdate,
datediff(year,max(birthdate),GETDATE()) as youngest_age
from gold.dim_customers


--measure exploration


select sum(sales_amount) as total_sales from gold.fact_sales
select sum(quantity) as total_quantity from gold.fact_sales
select avg(price) as avg_price from gold.fact_sales
select count(distinct order_number) as total_order from gold.fact_sales
select count(product_key) as no_of_product from gold.dim_products
select count(customer_key) as total_no_customer from gold.dim_customers
select count(distinct customer_key) as total_no_customer from gold.fact_sales


select 'Total sales' as measure ,sum(sales_amount) as measure_value from gold.fact_sales
union
select 'Total quantity' as measure,sum(quantity) as measure_value from gold.fact_sales
union 
select 'Avg price',avg(price) from gold.fact_sales
union
select 'Total nr. order',count(distinct order_number) from gold.fact_sales
union
select 'Total nr. product',count(product_key) as no_of_product from gold.dim_products
union
select 'Total nr. customer',count(customer_key) as total_no_customer from gold.dim_customers

--magnitude analysis

select country,
count(customer_key) as total_customer
from gold.dim_customers
group by country
order by total_customer desc


select gender,
count(customer_key) as total_customer
from gold.dim_customers
group by gender
order by total_customer desc

select category,
count(product_key) as total_product
from gold.dim_products
group by category
order by total_product desc

select category,
avg(cost) as avg_cost
from gold.dim_products
group by category
order by avg_cost desc

select d.category,
sum(f.sales_amount) as total_revenue
from gold.fact_sales f 
join gold.dim_products d
on f.product_key=d.product_key
group by category
order by total_revenue desc


select d.category,
sum(f.sales_amount) as total_revenue
from gold.dim_products d
left join gold.fact_sales f
on f.product_key=d.product_key
group by category
order by total_revenue desc


select customer_key,
sum(sales_amount) total_revenue
from gold.fact_sales
group by customer_key
order by total_revenue desc

select d.customer_key,
d.first_name,
d.last_name,
sum(f.sales_amount) total_revenue
from gold.dim_customers d
left join gold.fact_sales f
on d.customer_key=f.customer_key
group by d.customer_key,d.first_name,d.last_name
order by total_revenue desc, d.customer_key asc

select d.country,
sum(f.quantity) as total_quantity
from gold.fact_sales f
join gold.dim_customers d
on f.customer_key=d.customer_key
group by d.country
order by total_quantity desc

--ranking analysis

select top 5 d.product_name,
sum(f.sales_amount) as total_revenue
from gold.fact_sales f 
join gold.dim_products d
on f.product_key=d.product_key
group by d.product_name
order by total_revenue desc



select top 5 d.product_name,
sum(f.sales_amount) as total_revenue
from gold.fact_sales f 
join gold.dim_products d
on f.product_key=d.product_key
group by d.product_name
order by total_revenue 

select * from (
select d.product_name,
sum(f.sales_amount) as total_revenue,
ROW_NUMBER() over(order by sum(f.sales_amount) desc) as product_ranking
from gold.fact_sales f 
join gold.dim_products d
on f.product_key=d.product_key
group by d.product_name) t
where product_ranking<6



select top 3 d.customer_key,
d.first_name,
d.last_name,
count(distinct f.order_number) total_orders
from gold.dim_customers d
left join gold.fact_sales f
on d.customer_key=f.customer_key
group by d.customer_key,d.first_name,d.last_name
order by total_orders asc, d.customer_key asc


--Advance analytic project 
--change over time

select year(order_date) as year_date, 
month(order_date) as month_date,
sum(sales_amount) as total_sales,
sum(quantity) as total_quantity,
count(distinct customer_key) as total_customer
from gold.fact_sales
where order_date is not null
group by year(order_date),month(order_date)
order by year(order_date),month(order_date)


select DATETRUNC(month,order_date) as date_,
sum(sales_amount) as total_sales,
sum(quantity) as total_quantity,
count(distinct customer_key) as total_customer
from gold.fact_sales
where order_date is not null
group by DATETRUNC(month,order_date)
order by DATETRUNC(month,order_date)


select format(order_date,'yyyy-MMM') as date_,
sum(sales_amount) as total_sales,
sum(quantity) as total_quantity,
count(distinct customer_key) as total_customer
from gold.fact_sales
where order_date is not null
group by format(order_date,'yyyy-MMM')
order by format(order_date,'yyyy-MMM')

--cumlative analysis

select order_date,
total_sales,avg_price,
sum(total_sales) over(order by order_date) as running_total,
AVG(avg_price) over (order by order_date) as moving_avg
from(
select 
datetrunc(month,order_date) as order_date,
sum(sales_amount) as total_sales,
avg(price) as avg_price
from gold.fact_sales
where order_date is not null
group by datetrunc(month,order_date)) t

--performance analysis


with yearly_product_sales as (
select year(f.order_date) as order_year,
d.product_name,
sum(f.sales_amount) as current_sales
from gold.fact_sales f
left join gold.dim_products d
on f.product_key=d.product_key
where order_date is not null
group by year(f.order_date),d.product_name
)

select * ,
AVG(current_sales) over(partition by product_name) as avg_sales,
current_sales - AVG(current_sales) over(partition by product_name) as diff_avg,
case when current_sales - AVG(current_sales) over(partition by product_name)  > 0 then 'above avg'
     when current_sales - AVG(current_sales) over(partition by product_name)  < 0 then 'below avg'
     else 'avg'
end as avg_change,
lag(current_sales) over(partition by product_name order by order_year) as  py_sales,
current_sales - lag(current_sales) over(partition by product_name order by order_year) as diff_py,
case when lag(current_sales) over(partition by product_name order by order_year)  > 0 then 'increaing'
     when lag(current_sales) over(partition by product_name order by order_year)  < 0 then 'decreasing'
     else 'no change'
end as py_change

from yearly_product_sales
order by product_name,order_year


--part to whole analysis


with category_sales as(
select d.category,
sum(f.sales_amount) total_sales
from gold.fact_sales f
join gold.dim_products d
on f.product_key=d.product_key
group by category)

select *,
sum(total_sales) over() as overall_sales,
concat(round(cast(total_sales as float) / sum(total_sales) over() * 100 , 2), '%')as per_of_total
from category_sales
order by total_sales desc


--data segmentation

select 
case when cost < 100 then 'below 100'
     when cost between 100 and 500 then '100-500'
     when cost between 500 and 1000 then '500-1000'
     else 'above 1000' 
end as cost_range,
count(product_key) as total_product

from gold.dim_products
group by case when cost < 100 then 'below 100'
     when cost between 100 and 500 then '100-500'
     when cost between 500 and 1000 then '500-1000'
     else 'above 1000' end
order by total_product desc

with cte_customercategory as (
select customer_key,
datediff(month,min(order_date),max(order_date)) as lifespan,
sum(sales_amount) total_spending
from gold.fact_sales
group by customer_key)


select 
customer_segment,
count(customer_key) as total_customer from (
select
*,
case when lifespan>=12 and total_spending>5000 then 'vip'
     when lifespan>=12 and total_spending<5000 then 'regular'
     else 'new'
end as customer_segment
from cte_customercategory) t
group by customer_segment
order by total_customer desc

/*
===============================================================================
Customer Report
===============================================================================
Purpose:
    - This report consolidates key customer metrics and behaviors

Highlights:
    1. Gathers essential fields such as names, ages, and transaction details.
	2. Segments customers into categories (VIP, Regular, New) and age groups.
    3. Aggregates customer-level metrics:
	   - total orders
	   - total sales
	   - total quantity purchased
	   - total products
	   - lifespan (in months)
    4. Calculates valuable KPIs:
	    - recency (months since last order)
		- average order value
		- average monthly spend

1) Base query: Retrieves core columns from table
*/
go

create view gold.report_customer as 
with base_query as(
select f.order_number,
f.product_key,
f.order_date,
f.sales_amount,
f.quantity,
d.customer_key,
d.customer_number,
concat(d.first_name,' ',d.last_name) as customer_name,
DATEDIFF(year,d.birthdate,getdate()) as age
from
gold.fact_sales f
left join
gold.dim_customers d
on f.customer_key=d.customer_key)


--customer aggregations

,customer_aggregation as(
select customer_key,
customer_number,
customer_name,age,
count(distinct order_number) as total_order,
count(distinct product_key) as toatl_poduct,
sum(sales_amount) as total_sales,
sum(quantity) as total_quantity,
max(order_date) as last_order_date,
datediff(month,min(order_date),max(order_date)) as lifespan
from base_query
group by customer_key,
customer_number,
customer_name,age)


select customer_key,
customer_number,
customer_name,
age,
case 
   when age < 20 then 'below 20'
   when age between 20 and 29 then '20-29'
   when age between 30 and 39 then '30-39'
   when age between 40 and 49 then '40-49'
   else '50 and above'
end as age_group,
case when lifespan>=12 and total_sales>5000 then 'vip'
     when lifespan>=12 and total_sales<5000 then 'regular'
     else 'new'
end as customer_segment,
last_order_date,
DATEDIFF(month,last_order_date,getdate()) as recency,


total_order,
total_sales,
total_quantity,
lifespan,
case when total_order = 0 then 0
     else total_sales/total_order
end as avg_order_value,
case when lifespan=0 then total_sales
     else total_sales/lifespan
end as avg_monthly_spend
from customer_aggregation

go

select * from gold.report_customer
go


/*
===============================================================================
Product Report
===============================================================================
Purpose:
    - This report consolidates key product metrics and behaviors.

Highlights:
    1. Gathers essential fields such as product name, category, subcategory, and cost.
    2. Segments products by revenue to identify High-Performers, Mid-Range, or Low-Performers.
    3. Aggregates product-level metrics:
       - total orders
       - total sales
       - total quantity sold
       - total customers (unique)
       - lifespan (in months)
    4. Calculates valuable KPIs:
       - recency (months since last sale)
       - average order revenue (AOR)
       - average monthly revenue
===============================================================================
*/


WITH base_query AS (
/*---------------------------------------------------------------------------
1) Base Query: Retrieves core columns from fact_sales and dim_products
---------------------------------------------------------------------------*/
    SELECT
	    f.order_number,
        f.order_date,
		f.customer_key,
        f.sales_amount,
        f.quantity,
        p.product_key,
        p.product_name,
        p.category,
        p.subcategory,
        p.cost
    FROM gold.fact_sales f
    LEFT JOIN gold.dim_products p
        ON f.product_key = p.product_key
    WHERE order_date IS NOT NULL  -- only consider valid sales dates
),

product_aggregations AS (
/*---------------------------------------------------------------------------
2) Product Aggregations: Summarizes key metrics at the product level
---------------------------------------------------------------------------*/
SELECT
    product_key,
    product_name,
    category,
    subcategory,
    cost,
    DATEDIFF(MONTH, MIN(order_date), MAX(order_date)) AS lifespan,
    MAX(order_date) AS last_sale_date,
    COUNT(DISTINCT order_number) AS total_orders,
	COUNT(DISTINCT customer_key) AS total_customers,
    SUM(sales_amount) AS total_sales,
    SUM(quantity) AS total_quantity
	
FROM base_query

GROUP BY
    product_key,
    product_name,
    category,
    subcategory,
    cost
)

/*---------------------------------------------------------------------------
  3) Final Query: Combines all product results into one output
---------------------------------------------------------------------------*/
SELECT 
	product_key,
	product_name,
	category,
	subcategory,
	cost,
	last_sale_date,
	DATEDIFF(MONTH, last_sale_date, GETDATE()) AS recency_in_months,
	CASE
		WHEN total_sales > 50000 THEN 'High-Performer'
		WHEN total_sales >= 10000 THEN 'Mid-Range'
		ELSE 'Low-Performer'
	END AS product_segment,
	lifespan,
	total_orders,
	total_sales,
	total_quantity,
	total_customers,
	
	-- Average Order Revenue (AOR)
	CASE 
		WHEN total_orders = 0 THEN 0
		ELSE total_sales / total_orders
	END AS avg_order_revenue,

	-- Average Monthly Revenue
	CASE
		WHEN lifespan = 0 THEN total_sales
		ELSE total_sales / lifespan
	END AS avg_monthly_revenue
into gold.report_product

FROM product_aggregations 

select * from gold.report_product




 
