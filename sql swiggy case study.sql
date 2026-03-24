SELECT * FROM Swiggy_Data

--Data valiadation &Claeaning
--Null check
SELECT
  SUM(CASE WHEN State IS NULL THEN 1 ELSE 0 END) AS null_state,
  SUM(CASE WHEN City is Null Then 1 ELSE 0 END ) AS null_city,
  SUM(CASE WHEN Order_Date IS NULL THEN 1 ELSE 0 END) null_order_date,
  SUM(CASE WHEN Restaurant_Name IS NULL THEN 1 ELSE 0 END) null_restaueant,
  SUM(CASE WHEN Location  IS NULL THEN 1 ELSE 0 END) null_location,
  SUM(CASE WHEN Category IS NULL THEN 1 ELSE 0 END) null_category,
  SUM(CASE WHEN Dish_Name IS NULL THEN 1 ELSE 0 END ) null_dish,
  SUM(CASE WHEN Price_INR IS NULL THEN 1 ELSE 0 END ) null_price,
  SUM(CASE WHEN Rating IS NULL THEN 1 ELSE 0 END ) null_rating,
  SUM(CASE WHEN Rating_Count IS NULL THEN 1 ELSE 0 END ) null_rating_count
FROM Swiggy_Data;

--Blank or Empty Strings
SELECT *
FROM Swiggy_Data
WHERE
State ='' OR City ='' OR Restaurant_Name ='' OR Location ='' OR Category ='' OR Dish_Name ='' ;

--Duplication Detaction
SELECT
State,City,Order_date,Restaurant_name,location,category,
dish_name,price_INR,rating,rating_count,count(*)
as CNT
from Swiggy_Data
Group by
State,City,Order_date,Restaurant_name,location,category,
dish_name,price_INR,rating,rating_count
HAVING COUNT(*)>1


--Delete duplication
with CTE AS(
SELECT *,ROW_NUMBER() Over(
PARTITION BY State,City,Order_date,Restaurant_name,location,category,
dish_name,price_INR,rating,rating_count
Order by (select null)
) AS RN
FROM Swiggy_Data
)
Delete from CTE where rn >1

--Creating Schema
--Dimension Tables
--Date table

Create table dim_date(
  date_id INT IDENTITY(1,1) primary key,
   Full_Date Date,
   Year INT,
   Month INT,
   Month_Name varchar(20),
   Quarter INT,
   Day INT,
   Week INT
   )
select * from dim_date

--dim_loaction
create table dim_loaction(
 location_id INT IDENTITY(1,1) PRIMARY key,
 State varchar(100),
 City varchar(100),
 Location varchar(200)
 );
 SELECT * FROM dim_loaction
 --dim_restaurant
 create table dim_restaurant(
  Restaurant_id INT IDENTITY(1,1) PRIMARY key,
  Restaurant_Name varchar(200)
  );
  SELECT * FROM dim_restaurant
 --dim_category
  create table dim_category(
   Category_id INT IDENTITY(1,1) PRIMARY key,
   Category varchar(200)
   );

--dim_dish
create table dim_dish(
   dish_id INT IDENTITY(1,1) PRIMARY key,
   dish_Name varchar(200)
   );

--Fact Table
create table fact_swiggy_orders(
  Order_id INT IDENTITY(1,1) PRIMARY key,
  date_id INT,
  Price_INR DECIMAL (10,2),
  Rating Decimal (4,2),
  Rating_Count INT,


  Location_id INT,
  Restaurant_id INT,
  Category_id INT,
  dish_id INT,
  FOREIGN KEY (date_id) References dim_date(date_id),
  FOREIGN KEY (location_id) References dim_loaction(location_id),
  FOREIGN KEY (restaurant_id) References dim_restaurant(restaurant_id),
  FOREIGN KEY (category_id) References dim_category(category_id),
  FOREIGN KEY (dish_id) References dim_dish(dish_id)
  );
select *from fact_swiggy_orders

--insert data in table
--dim_date
INSERT INTO dim_date(Full_Date,Year,Month, Month_Name, Quarter,Day,Week)
SELECT DISTINCT
  Order_Date,
  YEAR(Order_Date),
  MONTH(Order_Date),
  DATENAME(MONTH,Order_Date),
  DATEPART(QUARTER,Order_Date),
  DAY(Order_Date),
  DATEPART(WEEK,Order_Date)
FROM Swiggy_Data
WHERE Order_Date IS NOT NULL;

SELECT *FROM dim_date

--dim_loaction
INSERT INTO dim_loaction(State,City,Location)
SELECT DISTINCT
  State,
  City,
  Location
from Swiggy_Data;

--dim_restaurant
INSERT INTO dim_restaurant(Restaurant_Name)
SELECT DISTINCT
 Restaurant_Name
from Swiggy_Data;

--dim_category
INSERT INTO dim_category(Category)
SELECT DISTINCT
 Category
from Swiggy_Data;

--dim_dish
INSERT INTO dim_dish(dish_Name)
SELECT DISTINCT
 dish_Name
from Swiggy_Data;

--fact_table
INSERT INTO fact_swiggy_orders
(
  date_id,
  Price_INR,
  Rating,
  Rating_Count,
  Location_id,
  Restaurant_id,
  Category_id,
  dish_id
)
select
   dd.date_id,
   s.Price_INR,
   s.Rating,
   s.Rating_Count,

   dl.Location_id,
   dr.Restaurant_id,
   dc.Category_id,
   dsh.dish_id
from Swiggy_Data s

JOIN dim_date dd
  ON dd.Full_Date = s.Order_Date

JOIN dim_loaction dl
  ON dl.State = s.State
  AND dl.City = s.City
  AND dl.Location =s.Location

JOIN dim_restaurant dr
   ON dr.Restaurant_Name = s.Restaurant_Name

JOIN dim_category dc
   ON dc.Category = s.Category

JOIN dim_dish dsh
   ON dsh.dish_Name = s.Dish_Name;

select *from dim_date;
select *from dim_loaction;
select *from dim_restaurant;
select *from dim_category;
select *from dim_dish;
select *from fact_swiggy_orders;


select * from fact_swiggy_orders f
JOIN dim_date d ON f.date_id = d.date_id
JOIN dim_loaction l ON f.Location_id = l.location_id
JOIN dim_restaurant r ON f.Restaurant_id = r.Restaurant_id
JOIN dim_category c ON f.Category_id= c.Category_id
JOIN dim_dish di ON f.date_id = di.dish_id;

--KPI'S
--TOTAL ORDERS

select count(*) AS Total_Orders
from fact_swiggy_orders

--Total Revenue (INR Million)
select 
FORMAT(sum(convert(FLOAT,Price_INR))/1000000,'N2')+ 'INR Million'
AS Total_Revenue
FROM fact_swiggy_orders

--Average Dish Price
select
FORMAT(AVG(CONVERT(FLOAT,Price_INR)),'N2') +'INR'
AS Total_Revenue
FROM fact_swiggy_orders

--Average Dish Price
SELECT
AVG(Rating) AS Avg_Rating
from fact_swiggy_orders

--Deep-Drive Bussiness analysis

-- Monthly order trends
select
d.year,
d.month,
d.month_name,
count(*) AS Total_Orders
from fact_swiggy_orders f
JOIN dim_date d ON f.date_id = d.date_id
GROUP BY d.Year,
d.Month,
d.Month_Name
ORDER BY COUNT(*) DESC

select
d.year,
d.month,
d.month_name,
SUM(Price_INR) AS Total_Revenue
from fact_swiggy_orders f
JOIN dim_date d ON f.date_id = d.date_id
GROUP BY d.Year,
d.Month,
d.Month_Name
ORDER BY SUM(Price_INR) DESC

--	Quarterly order trends
select
d.year,
d.quarter,
count(*) AS Total_Orders
from fact_swiggy_orders f
JOIN dim_date d ON f.date_id = d.date_id
GROUP BY d.Year,
d.Quarter
Order BY count(*) DESC

--Year-wise growth OR YEARLY  TREND
select
d.year,
count(*) AS Total_Orders
from fact_swiggy_orders f
JOIN dim_date d ON f.date_id = d.date_id
GROUP BY d.Year
Order BY count(*) DESC

--	Day-of-week patterns 
--Orders by day of week (mon-sun)
select
  DATENAME(WEEKDAY,d.full_date) AS day_name,
  COUNT(*) AS total_orders
from fact_swiggy_orders f
JOIN dim_date d ON f.date_id=d.date_id
GROUP BY DATENAME(WEEKDAY,d.full_date),DATEPART(WEEKDAY,d.full_date)
ORDER BY DATEPART(WEEKDAY,d.full_date);

--Top 10 cities by order volume
SELECT TOP 10
l.City,
count(*) AS Total_Orders FROM fact_swiggy_orders f
JOIN dim_loaction l
ON l.location_id = f.location_id 
GROUP BY l.City
Order by count(*) DESC

SELECT TOP 10
l.City,
count(*) AS Total_Orders FROM fact_swiggy_orders f
JOIN dim_loaction l
ON l.location_id = f.location_id 
GROUP BY l.City
Order by count(*) ASC

SELECT TOP 10
l.City,
SUM(f.Price_INR) AS Total_Revenue FROM fact_swiggy_orders f
JOIN dim_loaction l
ON l.location_id = f.location_id 
GROUP BY l.City
Order by SUM(f.Price_INR) ASC

SELECT TOP 10
l.City,
SUM(f.Price_INR) AS Total_Revenue FROM fact_swiggy_orders f
JOIN dim_loaction l
ON l.location_id = f.location_id 
GROUP BY l.City
Order by SUM(f.Price_INR) desc

--Revenue contribution by states
SELECT 
l.State,
SUM(f.Price_INR) AS Total_Revenue FROM fact_swiggy_orders f
JOIN dim_loaction l
ON l.location_id = f.location_id 
GROUP BY l.State
Order by SUM(f.Price_INR) DESC

--Top 10 restaurants by orders
SELECT top 10
r.restaurant_name,
SUM(f.Price_INR) AS Total_Revenue FROM fact_swiggy_orders f
JOIN dim_restaurant r
ON r. restaurant_id = f.restaurant_id 
GROUP BY r.restaurant_name
Order by SUM(f.Price_INR) DESC

--Most ordered dishes
SELECT
  c.category,
  COUNT(*) AS Total_Orders
from fact_swiggy_orders f
JOIN dim_category c ON f.Category_id = c.Category_id
GROUP BY C.Category
ORDER BY Total_Orders DESC;

--MOST ORDERED DISHES
SELECT top 10
  d.dish_name,
  COUNT(*) AS order_count
from fact_swiggy_orders f
JOIN dim_dish d ON f.dish_id = d.dish_id 
GROUP BY d.dish_name
ORDER BY Order_count DESC;

--Cuisine performance → Orders + Avg Rating
select
  c.category,
  COUNT(*) AS Total_Orders,
  AVG(f.rating) AS avg_rating
from fact_swiggy_orders f
JOIN dim_category c ON f.Category_id = c. Category_id
GROUP BY c.category
ORDER BY Total_Orders DESC;

--Customer Spending Insights
--TOTAL ORDERS BY PRICE RANGE
SELECT
  CASE
      WHEN CONVERT(FLOAT,Price_inr) <100 THEN 'UNDR 100'
      WHEN CONVERT(FLOAT,Price_inr) BETWEEN 100 AND 199 THEN '100 - 199'
      WHEN CONVERT(FLOAT,Price_inr) BETWEEN 200 AND 299 THEN '200 - 299'
      WHEN CONVERT(FLOAT,Price_inr) BETWEEN 300 AND 499 THEN '300 - 499'
      ELSE '500+'
    END  AS Price_range,
    COUNT(*) AS Total_orders
from fact_swiggy_orders
GROUP BY 
   CASE
       WHEN CONVERT(FLOAT,Price_inr) <100 THEN 'UNDR 100'
      WHEN CONVERT(FLOAT,Price_inr) BETWEEN 100 AND 199 THEN '100 - 199'
      WHEN CONVERT(FLOAT,Price_inr) BETWEEN 200 AND 299 THEN '200 - 299'
      WHEN CONVERT(FLOAT,Price_inr) BETWEEN 300 AND 499 THEN '300 - 499'
      ELSE '500+'
  END 
ORDER BY Total_orders DESC;

--Rating count Distribution (1-5)
select
   rating,
   count(*) AS rating_count
from fact_swiggy_orders
GROUP BY Rating
ORDER BY Rating DESC;

select
   rating,
   count(*) AS rating_count
from fact_swiggy_orders
GROUP BY Rating
ORDER BY COUNT(*) DESC;



