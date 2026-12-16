# Candy Logistics – Where Does Delivery Eat the Margin?

Portfolio project (Python · SQL · PostgreSQL) based on the **US Candy Distributor** dataset from [Maven Analytics](https://mavenanalytics.io/data-playground).
🇵🇱 Polska wersja: [README_PL.md](README_PL.md) · Project charter: [EN](docs/project_charter.md) / [PL](docs/karta_projektu.md)

## Business result in 30 seconds

- The company does **not** lose money on long distances – it loses on **split shipments**. One in three orders contains products
  from 2–4 factories and ships as several parcels for a single delivery fee: **about −$3.2k per year** on delivery.
- If both chocolate factories made all five chocolate bars and every order shipped from the nearer one, shipping cost would fall by **30%**
  and profit would grow by **~$5.2k per year (+23% of gross profit)**. Margin after delivery: **43.7% → 53.7%**.
- Low-risk first step: serve the **Pacific region entirely from the Arizona factory** – about **$1.7k per year**, California alone $1.1k.

*Dollar amounts are illustrative (public USPS prices without discounts, the delivery fee is an assumption); proportions and directions are reliable.*

![Delivery result by customer ZIP code](images/delivery_result_map.png)

## Business problem

Every product is made in one fixed factory (five factories, 15 products), while customers order from all over the US.
The data has no shipping costs, so the project prices every parcel from the carrier's price list and asks:

1. What is the margin after delivery today, and where does the company lose money on delivery?
2. Which factory → customer routes are the most and least efficient?
3. Which product lines have the best margin – before and after delivery?
4. Does it pay to make all chocolate in one factory?
5. How much would the margin grow if orders shipped from the nearer factory?
6. Which options add the most profit per year?

## Approach

Every step is a table lookup, a grouping or a comparison of scenarios – no statistical models. The whole analysis could be done in Excel.

| Stage | What was done | Notebook / file |
|---|---|---|
| Data review and cleaning | Ship dates shifted by a constant 2,000 days – corrected; 200 Canadian lines excluded (no coordinates); 9,994 lines, **5,009 orders**, 2021–2024 | `01`, `02` |
| Distance and zone | Straight-line distance between the customer's ZIP code and the factory (`haversine` library) → USPS zone (mileage bands); distance table saved as `distances.csv` | `03` |
| Shipping cost | Parcel = order × factory; weight 2 oz per unit + 0.5 lb packaging, rounded up; **price read from the USPS Ground Advantage – Commercial price list (July 2026): weight × zone** | `03` |
| Delivery fee and margin | Customer pays a flat fee per order = today's average shipping cost ($14.05); margin after delivery = gross profit + fee − carrier cost | `03` |
| Scenarios | Ship from the nearest allowed factory. **current** (fixed factory per product), **realistic** (both chocolate factories make all bars, chocolate from the nearer one), **optimum** (nearest of all five – theoretical bound), **Plan B Arizona / Georgia** (all chocolate in one factory) | `03`, `05` |
| Database | PostgreSQL schema with primary and foreign keys; price list and zones as tables; validation queries; analytical view (order × scenario) | `04`, `sql/` |
| Profit analysis | Delivery losses, product line margins, route efficiency, Plan B comparison, options in $ per year | `05`, `sql/03_analysis.sql` |

Every conclusion in the notebooks has a **sanity check** – an attempt to disprove it with data or common sense.
The saving is also calculated year by year: in the realistic scenario it is 29–30% in every year 2021–2024.

## Key findings

**Q1 – Where the company loses money.** On split shipments: orders with 2+ parcels lose about $3.2k per year on delivery
(margin after delivery 38.5% / 31.5% vs 49.5% for single-parcel orders). Distance alone rarely makes delivery unprofitable:
among single-parcel orders delivery earns money at every distance (margin 55% under 500 miles → 45% over 2,000 miles).
Small orders are not the problem – their margin after delivery (43–45%) is the same as for large orders.

**Why does the number of parcels matter more than distance?** From the price list: a 1 lb parcel costs $7.61 in zone 1 and $10.67 in zone 8.
Shipping across the whole country adds about $3, while every additional parcel costs at least $7.61.

**Q2 – Routes.** The most efficient routes serve customers close to the right factory (Arizona → CO, AZ, CA, OR; Georgia → VA): 38–43% of sales goes to the carrier.
The least efficient run coast to coast (Georgia → CA, WA; Arizona → IL, FL, NJ): 59–63%. The most expensive route is
**Georgia → California ($1.8k per year)**, although the other chocolate factory is in neighbouring Arizona. **48% of all miles are excess miles.**

**Q3 – Product lines.** Chocolate brings 93% of sales and 96% of profit after delivery. The weakest after delivery are both Georgia bars
(Milk Chocolate 40.4%, Triple Dazzle Caramel 43.3% vs 45–48% for the Arizona bars). Kazookles has a 7.7% gross margin and is negative after delivery – a pricing issue.

**Q4 – All chocolate in one factory (Plan B).** It cuts parcels as much as the realistic scenario (−23%), but customers on the other coast get longer routes.
**Georgia: +$4.0k per year (+17%), production +136%. Arizona: +$3.3k per year (+14%), production +74%.**
Georgia saves more because most customers live in the east; Arizona wins only in the Pacific region. In both variants the other chocolate factory has no products left.

**Q5–Q6 – Options ranked by profit per year (USPS price list):**

| Option | Profit per year | % of gross profit | Requires |
|---|---|---|---|
| **Realistic:** both chocolate factories make all bars, ship from the nearer one | **+$5,233** | **+23%** | wider product range in both factories (Georgia +45% volume) |
| Plan B Georgia: all chocolate in Georgia | +$3,968 | +17% | +136% production in Georgia |
| Plan B Arizona: all chocolate in Arizona | +$3,307 | +14% | +74% production in Arizona |
| Pilot: Pacific region served from Arizona | +$1,698 | +7% | a change in one region |
| Optimum: nearest of all five factories (theoretical bound) | +$6,226 | +27% | every factory makes everything |

The realistic scenario captures 84% of the theoretical bound. Every option cuts parcels by about 23% – most of the value comes from shipping an order in one parcel.

## Recommendations

1. **Make all five bars in both chocolate factories and ship every order from the nearer one** (realistic scenario):
   +$5.2k per year, +23% of gross profit, margin after delivery 43.7% → 53.7%. This widens the product range of existing lines rather than building new ones.
2. **Start with a pilot in the West:** the Arizona factory also makes the two Georgia bars for customers in the Pacific region (about $1.7k per year, a third of the potential).
3. **Plan B, if both factories cannot widen their range: make all chocolate in one factory.** Georgia saves more (+$4.0k) but needs +136% production;
   Arizona saves less (+$3.3k) with +74% production. The choice depends on production capacity.
4. **Check production capacity and the cost of the change before implementation** – savings must be weighed against them (not in the dataset).
5. **Review the price of Kazookles** (7.7% gross margin) and Wonka Gum.
6. **Do not change the delivery fee for small orders** – they are profitable; the problem is the number of parcels, not order size.

## Problem register

| # | Problem | Evidence in data | Proposed solution | Impact |
|---|---|---|---|---|
| 1 | Split shipments | 1/3 of orders ship in 2–4 parcels for one fee; about −$3.2k per year on delivery | Both chocolate factories make all bars (realistic) | +$5.2k per year |
| 2 | Coast-to-coast routes | 48% of miles are excess; Georgia → California costs $1.8k per year | Pacific region served from Arizona (pilot) | about +$1.7k per year |
| 3 | Customers subsidise each other | 35% of orders cost more to ship than the fee | Mostly solved by #1 (down to 5%); zone-based fee as a fairness option (profit-neutral) | – |
| 4 | Low-margin products | Kazookles: 7.7% gross margin, negative after delivery | Price review | small |
| 5 | Unknown production capacity | Realistic: Georgia +45% volume; Plan B: +74% (Arizona) or +136% (Georgia) | Check capacity before implementation | risk control |
| 6 | Express travels far | Same Day orders travel about 1,200 straight-line miles on average, like Standard | Review the express offer; price express separately | not priced |
| 7 | Logistics hubs | The whole company ships about 2,700 lb per year vs about 40,000 lb in one full truck | Not viable at the current scale; revisit if volume grows many times | – |
| 8 | Data: `order_id` ≠ order | `order_id` = order + product code; 5,009 real orders, not 8,389 | Parcel = order × factory | without the fix savings were understated (7–12% instead of ~30%) |
| 9 | Data: wrong business assumption | "Company pays all shipping" – most parcels came out loss-making | Customer delivery fee model | realistic model |
| 10 | Method: model too complex | Earlier version: regression price formula, road distances from an API, greedy algorithm | Price straight from the price list, straight-line distance, variants compared side by side | results moved by 1–2 pp; found a better Plan B variant (Georgia) |

## Limitations

- Prices from the public USPS price list (base prices, no discounts or surcharges); one carrier.
- The zone is derived from straight-line distance; USPS sets it by the origin and destination ZIP codes – an approximation.
- Parcels of 6–7 lb (0.4%) are priced by a rule: 5 lb price + the 4→5 lb step for each extra pound.
- Ship mode (Same Day, First Class) is priced as ground shipping – amounts are rather conservative.
- The customer delivery fee is an assumption – the data does not say who pays for shipping. Dollar savings do not depend on it, margin percentages do.
- No data on production capacity, production costs per factory or the cost of the change.
- Synthetic data: every customer placed exactly one order; the Sugar division has only 137 units in four years.
- Unit weight (2 oz) is the same for all products.

## Repository structure

```
candy-logistics/
├── data/
│   ├── raw/                  original CSV files (Maven Analytics)
│   └── processed/            cleaned tables, USPS price list and zones, distances, today's parcels, orders × scenarios
├── docs/                     Project charter (EN / PL)
├── images/                   ERD, delivery map
├── notebooks/
│   ├── 01_data_review.ipynb
│   ├── 02_data_cleaning.ipynb
│   ├── 03_cost_model.ipynb
│   ├── 04_load_database.ipynb
│   └── 05_profit_analysis.ipynb
├── sql/
│   ├── 01_create_tables.sql  schema with primary and foreign keys
│   ├── 02_validation.sql     data checks after loading
│   └── 03_analysis.sql       analytical view and business questions
└── requirements.txt          libraries to install
```

![Database schema](images/erd.png)

## How to reproduce

1. Python 3 and the libraries from `requirements.txt`: `pip install -r requirements.txt`; PostgreSQL.
2. A `.env` file (not in the repo) with `DB_USER`, `DB_PASSWORD`, `DB_HOST`, `DB_PORT`, `DB_NAME` – needed only in notebook `04`.
3. Run notebooks `01`–`03` in order.
4. Create the database with `sql/01_create_tables.sql`, load it with notebook `04`, check it with `sql/02_validation.sql`.
5. Run notebook `05` and `sql/03_analysis.sql`.

## Tools

Python (pandas, NumPy, matplotlib, haversine, pyjanitor), PostgreSQL + pgAdmin, Git/GitHub, VS Code (Jupyter). Power BI dashboard – next step.

---
Author: Mateusz ([MW-12](https://github.com/MW-12)) – Junior Data Analyst candidate with a background in international freight forwarding (FTL/LTL).
