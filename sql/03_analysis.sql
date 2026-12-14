-- =====================================================================
-- Candy Logistics – SQL analysis (cost model v3: price read from the USPS price list)
-- Parcel = order × factory; customer pays a flat delivery fee per order
-- (= average shipping cost per order today).
-- Margin after delivery = gross profit + fee − carrier cost.
-- Price list: USPS Ground Advantage – Commercial (July 12, 2026).
-- Yearly values = 4 years of data (2021–2024) / 4.
-- =====================================================================

-- ---------------------------------------------------------------------
-- View: one row per order and scenario (long format, ready for Power BI)
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW v_order_scenarios AS
WITH fee AS (
    SELECT AVG(current_cost) AS fee FROM orders_scenarios
),
long AS (
    SELECT order_no, 'current'   AS scenario, current_parcels   AS parcels, current_miles   AS miles, current_cost   AS cost FROM orders_scenarios
    UNION ALL
    SELECT order_no, 'realistic', realistic_parcels, realistic_miles, realistic_cost FROM orders_scenarios
    UNION ALL
    SELECT order_no, 'optimum',   optimum_parcels,   optimum_miles,   optimum_cost   FROM orders_scenarios
    UNION ALL
    SELECT order_no, 'plan_b_az', plan_b_az_parcels, plan_b_az_miles, plan_b_az_cost FROM orders_scenarios
    UNION ALL
    SELECT order_no, 'plan_b_ga', plan_b_ga_parcels, plan_b_ga_miles, plan_b_ga_cost FROM orders_scenarios
)
SELECT o.order_no, o.customer_id, o.postal_code, z.city, z.state_id, o.order_date, o.ship_mode,
       o.units, o.sales, o.gross_profit,
       l.scenario, l.parcels, l.miles, l.cost, f.fee,
       f.fee - l.cost                  AS delivery_result,
       o.gross_profit + f.fee - l.cost AS margin_after_delivery
FROM long l
JOIN orders_scenarios o USING (order_no)
JOIN zips z ON z.zip = o.postal_code
CROSS JOIN fee f;

-- Check: 5 scenarios × 5,009 orders = 25,045 rows
SELECT scenario, COUNT(*) AS orders FROM v_order_scenarios GROUP BY scenario ORDER BY scenario;
-- Result: 5 scenarios × 5,009 orders = 25,045 rows.


-- =====================================================================
-- Q1. Margin after delivery and savings by scenario
-- =====================================================================
WITH s AS (
    SELECT scenario,
           SUM(parcels)                                       AS parcels,
           SUM(miles)                                         AS miles,
           SUM(cost) / 4                                      AS cost_per_year,
           SUM(margin_after_delivery) / SUM(sales + fee) * 100 AS margin_pct,
           SUM(gross_profit) / 4                              AS gross_profit_per_year
    FROM v_order_scenarios
    GROUP BY scenario
)
SELECT s.scenario,
       s.parcels,
       ROUND(s.miles)                                                         AS miles,
       ROUND(s.cost_per_year)                                                 AS cost_per_year,
       ROUND(s.margin_pct, 1)                                                 AS margin_after_delivery_pct,
       ROUND(c.cost_per_year - s.cost_per_year)                               AS saving_per_year,
       ROUND((c.cost_per_year - s.cost_per_year) / s.gross_profit_per_year * 100, 1) AS saving_pct_of_gross_profit
FROM s
CROSS JOIN (SELECT * FROM s WHERE scenario = 'current') c
ORDER BY saving_per_year;
-- Findings: today the margin after delivery is 43.7%. Realistic: 53.7%, parcels 6,825 → 5,250, miles −59%,
-- saving $5,233 per year (+22.9% of gross profit). Optimum (ceiling) $6,226 → realistic captures 84% of it.
-- Plan B (all chocolate in one factory): Georgia $3,968 (+17.3%), Arizona $3,307 (+14.5%).


-- =====================================================================
-- Q2. Where does the company lose money on delivery? (today)
-- =====================================================================
SELECT CASE WHEN parcels >= 3 THEN '3+' ELSE parcels::text END             AS parcels_per_order,
       COUNT(*)                                                             AS orders,
       ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 1)                   AS orders_pct,
       ROUND(AVG(sales), 2)                                                 AS avg_sales,
       ROUND(AVG(cost), 2)                                                  AS avg_shipping_cost,
       ROUND(AVG(delivery_result), 2)                                       AS avg_delivery_result,
       ROUND(SUM(delivery_result) / 4)                                      AS delivery_result_per_year,
       ROUND(SUM(margin_after_delivery) / SUM(sales + fee) * 100, 1)        AS margin_after_delivery_pct
FROM v_order_scenarios
WHERE scenario = 'current'
GROUP BY 1
ORDER BY 1;
-- Findings: split shipments are the loss driver. One third of orders ship as 2+ parcels for one fee and lose
-- about $3,170 per year on delivery (margin after delivery 38.5% / 31.5% vs 49.5% for single-parcel orders);
-- single-parcel orders earn the same amount back (+$3,166). Distance alone rarely makes delivery unprofitable (notebook 05).


-- =====================================================================
-- Q3. Product lines: gross margin and share of gross profit
-- (margin after delivery per product needs parcel-level allocation → notebook 05)
-- =====================================================================
SELECT p.division,
       p.product_name,
       p.factory,
       SUM(s.units)                                                         AS units,
       ROUND(SUM(s.sales) / 4)                                              AS sales_per_year,
       ROUND(SUM(s.gross_profit) / 4)                                       AS gross_profit_per_year,
       ROUND(SUM(s.gross_profit) / SUM(s.sales) * 100, 1)                   AS gross_margin_pct,
       ROUND(SUM(s.gross_profit) * 100 / SUM(SUM(s.gross_profit)) OVER (), 1) AS share_of_gross_profit_pct
FROM sales s
JOIN products p USING (product_id)
GROUP BY p.division, p.product_name, p.factory
ORDER BY gross_profit_per_year DESC;
-- Findings: the five chocolate bars bring ~95% of gross profit (gross margins 65–71%).
-- Kazookles has the weakest gross margin (7.7%: price $3.25 vs cost $3.00) → a pricing issue.
-- After delivery (notebook 05) the two Wicked Choccy's bars are the weakest bars.


-- =====================================================================
-- Q4. Where is the saving? Realistic vs today by customer state
-- =====================================================================
WITH by_state AS (
    SELECT state_id,
           COUNT(*) FILTER (WHERE scenario = 'current')              AS orders,
           SUM(cost) FILTER (WHERE scenario = 'current')   / 4       AS cost_now_per_year,
           SUM(cost) FILTER (WHERE scenario = 'realistic') / 4       AS cost_realistic_per_year
    FROM v_order_scenarios
    GROUP BY state_id
)
SELECT state_id,
       orders,
       ROUND(cost_now_per_year - cost_realistic_per_year)                   AS saving_per_year,
       ROUND((cost_now_per_year - cost_realistic_per_year) * 100
             / SUM(cost_now_per_year - cost_realistic_per_year) OVER (), 1) AS share_of_total_saving_pct
FROM by_state
ORDER BY saving_per_year DESC
LIMIT 10;
-- Findings: California alone gives $1,091 per year (21% of the realistic saving) – mostly chocolate shipped
-- from Georgia although the other chocolate factory is in neighbouring Arizona. The top 8 states give 64% of the saving.
-- The Pacific region gives $1,698 per year (Q5) → a pilot "the West served from Arizona" captures about a third of the potential.


-- =====================================================================
-- Q5. Plan B: all chocolate in Arizona or in Georgia – where does each variant win?
-- (customer region from the sales table; saving vs today, per year)
-- =====================================================================
WITH order_region AS (
    SELECT DISTINCT order_no, region FROM sales
)
SELECT r.region,
       COUNT(*) FILTER (WHERE v.scenario = 'current')                                             AS orders,
       ROUND((SUM(v.cost) FILTER (WHERE v.scenario = 'current')
            - SUM(v.cost) FILTER (WHERE v.scenario = 'plan_b_az')) / 4)                          AS saving_arizona,
       ROUND((SUM(v.cost) FILTER (WHERE v.scenario = 'current')
            - SUM(v.cost) FILTER (WHERE v.scenario = 'plan_b_ga')) / 4)                          AS saving_georgia,
       ROUND((SUM(v.cost) FILTER (WHERE v.scenario = 'current')
            - SUM(v.cost) FILTER (WHERE v.scenario = 'realistic')) / 4)                          AS saving_realistic
FROM v_order_scenarios v
JOIN order_region r USING (order_no)
GROUP BY r.region
ORDER BY orders DESC;
-- Findings: Arizona wins only in the Pacific region ($1,698 vs $471 per year); Georgia wins in the Atlantic,
-- Interior and Gulf regions. Because more customers live in the east, all chocolate in Georgia saves more in total
-- ($3,968 vs $3,307 per year). Trade-off: Georgia would need +136% production, Arizona +74% (notebook 03).
-- In the Pacific region realistic = Arizona ($1,698) – this is the pilot.
