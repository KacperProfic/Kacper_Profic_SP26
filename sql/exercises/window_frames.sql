/*
Create a query for analyzing the annual sales data for the years 1999 to 2001, 
focusing on different sales channels and regions: 'Americas,' 'Asia,' and 'Europe.' 
The resulting report should contain the following columns:
AMOUNT_SOLD: This column should show the total sales amount for each sales channel
% BY CHANNELS: In this column, we should display the percentage of total sales for each channel 
(e.g. 100% - total sales for Americas in 1999, 63.64% - percentage of sales for the channel “Direct Sales”)
% PREVIOUS PERIOD: This column should display the same percentage values as in the '% BY CHANNELS' 
column but for the previous year
% DIFF: This column should show the difference between the '% BY CHANNELS' and '% PREVIOUS PERIOD' 
columns, indicating the change in sales percentage from the previous year.
The final result should be sorted in ascending order based on three criteria: 
first by 'country_region,' then by 'calendar_year,' and finally by 'channel_desc'


*/

WITH Sales AS (
    SELECT 
        co.country_region, 
        t.calendar_year, 
        ch.channel_desc, 
        SUM(s.amount_sold) AS amount_sold
    FROM sh.sales s
    INNER JOIN sh.times t ON s.time_id = t.time_id
    INNER JOIN sh.channels ch ON s.channel_id = ch.channel_id
    INNER JOIN sh.customers cu ON s.cust_id = cu.cust_id 
    INNER JOIN sh.countries co ON cu.country_id = co.country_id
    WHERE t.calendar_year IN (1998, 1999, 2000, 2001)
      AND UPPER(co.country_region) IN ('AMERICAS', 'ASIA', 'EUROPE')
    GROUP BY co.country_region, t.calendar_year, ch.channel_desc
),

ChannelPercentages AS (
    SELECT 
        country_region, 
        calendar_year, 
        channel_desc, 
        amount_sold,
        (amount_sold / SUM(amount_sold) OVER (PARTITION BY country_region, calendar_year)) * 100 AS percentage_by_channel
    FROM Sales
),

FinalCalculations AS (
    SELECT 
        country_region, 
        calendar_year, 
        channel_desc, 
        amount_sold,
        percentage_by_channel AS pct_current,
        LAG(percentage_by_channel) OVER (PARTITION BY country_region, channel_desc ORDER BY calendar_year) AS pct_prev,
        percentage_by_channel - LAG(percentage_by_channel) OVER (PARTITION BY country_region, channel_desc ORDER BY calendar_year) AS pct_diff
    FROM ChannelPercentages
)

SELECT 
    country_region, 
    calendar_year, 
    channel_desc,
    ROUND(amount_sold, 0)::text || ' $' AS amount_sold,
    ROUND(pct_current, 2)::text || ' %' AS "% BY CHANNELS",
    ROUND(pct_prev, 2)::text || ' %' AS "% PREVIOUS PERIOD",
    ROUND(pct_diff, 2)::text || ' %' AS "% DIFF"
FROM FinalCalculations
WHERE calendar_year >= 1999
ORDER BY country_region, calendar_year, channel_desc;



/*
You need to create a query that meets the following requirements:
Generate a sales report for the 49th, 50th, and 51st weeks of 1999.
Include a column named CUM_SUM to display the amounts accumulated during each week.
Include a column named CENTERED_3_DAY_AVG to show the average sales for the previous, current, and following 
days using a centered moving average.
For Monday, calculate the average sales based on the weekend sales (Saturday and Sunday) as well as Monday and Tuesday.
For Friday, calculate the average sales on Thursday, Friday, and the weekend.


Ensure that your calculations are accurate for the beginning of week 49 and the end of week 51.

*/


WITH DailySales AS (
    SELECT 
        t.calendar_week_number,
        t.time_id,
        TRIM(t.day_name) AS day_name, 
        COALESCE(SUM(s.amount_sold), 0) AS sales
    FROM sh.times t
    LEFT JOIN sh.sales s ON t.time_id = s.time_id
    WHERE t.calendar_year = 1999 
    GROUP BY t.calendar_week_number, t.time_id, t.day_name
),

CalculatedMetrics AS (
    SELECT 
        calendar_week_number,
        time_id,
        day_name,
        sales,
        SUM(sales) OVER (PARTITION BY calendar_week_number ORDER BY time_id) AS cum_sum,
        
        CASE 
            WHEN day_name ILIKE 'Monday%' THEN 
                AVG(sales) OVER (ORDER BY time_id ROWS BETWEEN 2 PRECEDING AND 1 FOLLOWING)
            WHEN day_name ILIKE 'Friday%' THEN 
                AVG(sales) OVER (ORDER BY time_id ROWS BETWEEN 1 PRECEDING AND 2 FOLLOWING)
            ELSE 
                AVG(sales) OVER (ORDER BY time_id ROWS BETWEEN 1 PRECEDING AND 1 FOLLOWING)
        END AS centered_3_day_avg
        
    FROM DailySales
)

SELECT 
    calendar_week_number,
    time_id,
    day_name,
    ROUND(sales, 2) AS sales,
    ROUND(cum_sum, 2) AS cum_sum,
    ROUND(centered_3_day_avg, 2) AS centered_3_day_avg
FROM CalculatedMetrics
WHERE calendar_week_number IN (49, 50, 51)
ORDER BY time_id;

/*
Please provide 3 instances of utilizing window functions that include a frame clause, using RANGE, ROWS, and GROUPS modes. 
Additionally, explain the reason for choosing a specific frame type for each example. 
This can be presented as a single query or as three distinct queries.

*/


--ROWS Mode

-- Calculate a 3-day moving average across the last three trading days, regardless of date continuity.
-- We get a strictly defined window of 3 physical rows. Even if the dates are non-consecutive

SELECT 
    time_id,
    amount_sold,
    AVG(amount_sold) OVER (
        ORDER BY time_id 
        ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
    ) AS moving_avg_3_days
FROM sh.sales;

--RANGE Mode

--Calculate the 7-day rolling total based on the calendar week ending on the current row's date.
--RANGE looks at the value of the date, ensuring the window covers the actual time period of one week,
-- no matter how many rows exist within that week

SELECT 
    time_id,
    amount_sold,
    SUM(amount_sold) OVER (
        ORDER BY time_id 
        RANGE BETWEEN INTERVAL '7' DAY PRECEDING AND CURRENT ROW
    ) AS sum_last_7_calendar_days
FROM sh.sales;


--GROUPS Mode

-- Average the monthly sales totals for the current month and the two previous months across all data rows

--Using GROUPS mode to treat each month as a single unit, allowing us to 
--look back exactly two months regardless of varying month lengths.

SELECT 
    calendar_month_desc,
    amount_sold,
    AVG(amount_sold) OVER (
        ORDER BY calendar_month_desc 
        GROUPS BETWEEN 2 PRECEDING AND CURRENT ROW
    ) AS avg_last_3_months
FROM sh.sales;