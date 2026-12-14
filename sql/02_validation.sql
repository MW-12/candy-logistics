-- 1. Row counts per table
SELECT 'factories' AS table_name, COUNT(*) AS row_count FROM factories
UNION ALL SELECT 'products', COUNT(*) FROM products
UNION ALL SELECT 'zips', COUNT(*) FROM zips
UNION ALL SELECT 'zones', COUNT(*) FROM zones
UNION ALL SELECT 'rate_card', COUNT(*) FROM rate_card
UNION ALL SELECT 'orders_scenarios', COUNT(*) FROM orders_scenarios
UNION ALL SELECT 'sales', COUNT(*) FROM sales;

-- 2. Price list is complete: every weight × zone combination has a price
SELECT COUNT(*)                     AS prices,
       COUNT(DISTINCT billable_lb)  AS weights,
       COUNT(DISTINCT zone)         AS zones,
       MIN(price)                   AS min_price,
       MAX(price)                   AS max_price
FROM rate_card;

-- 3. Full chain check: sales line -> product -> factory coordinates and customer ZIP coordinates
SELECT COUNT(*)            AS sales_lines,
       COUNT(f.factory)    AS lines_with_factory,
       COUNT(z.zip)        AS lines_with_customer_zip
FROM sales s
JOIN products p       ON p.product_id = s.product_id
LEFT JOIN factories f ON f.factory = p.factory
LEFT JOIN zips z      ON z.zip = s.postal_code;

-- 4. Order lines add up to their orders (units, sales, gross profit) – expected: 0 mismatches
SELECT COUNT(*) AS orders_with_mismatch
FROM orders_scenarios o
JOIN (
    SELECT order_no,
           SUM(units)        AS units,
           SUM(sales)        AS sales,
           SUM(gross_profit) AS gross_profit
    FROM sales
    GROUP BY order_no
) s USING (order_no)
WHERE s.units <> o.units
   OR ABS(s.sales - o.sales) > 0.01
   OR ABS(s.gross_profit - o.gross_profit) > 0.01;

-- 5. Scenario totals – should match notebook 03
SELECT 'current' AS scenario, SUM(current_parcels) AS parcels, ROUND(SUM(current_miles)) AS miles, SUM(current_cost) AS cost
FROM orders_scenarios
UNION ALL SELECT 'realistic', SUM(realistic_parcels), ROUND(SUM(realistic_miles)), SUM(realistic_cost) FROM orders_scenarios
UNION ALL SELECT 'optimum',   SUM(optimum_parcels),   ROUND(SUM(optimum_miles)),   SUM(optimum_cost)   FROM orders_scenarios
UNION ALL SELECT 'plan_b_az', SUM(plan_b_az_parcels), ROUND(SUM(plan_b_az_miles)), SUM(plan_b_az_cost) FROM orders_scenarios
UNION ALL SELECT 'plan_b_ga', SUM(plan_b_ga_parcels), ROUND(SUM(plan_b_ga_miles)), SUM(plan_b_ga_cost) FROM orders_scenarios;

-- 6. No order is more expensive in realistic than today, or in optimum than in realistic – expected: 0 and 0
SELECT COUNT(*) FILTER (WHERE realistic_cost > current_cost)   AS realistic_more_expensive,
       COUNT(*) FILTER (WHERE optimum_cost   > realistic_cost) AS optimum_more_expensive
FROM orders_scenarios;
-- Results (Dec 2026): row counts match the loaded CSVs (orders_scenarios: 5,009 orders, sales: 9,994 lines);
-- price list complete: 56 prices = 7 weights × 8 zones ($7.61–$21.55);
-- 9,994 / 9,994 sales lines link to a factory and a customer ZIP code with coordinates;
-- 0 orders whose lines do not add up to the order (units, sales, gross profit) → order_no links correctly;
-- scenario totals match notebook 03: parcels 6,825 / 5,250 / 5,009 / 5,250 / 5,250,
-- cost $70,373 / $49,439 / $45,467 / $57,143 / $54,501 (current / realistic / optimum / plan B Arizona / plan B Georgia);
-- 0 orders more expensive in realistic than today and 0 in optimum than in realistic.
