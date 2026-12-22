# QuickHelp: home-services operations dashboard (MySQL and Power BI)

A quick home-services company in Bengaluru leaves one booking in five unserved. This project uses SQL and a four-page Power BI dashboard to find where and when that happens, and where its 350 workers should be instead.

![Executive Overview page](images/executive_overview.png)

## Team

A group project by Akhil Thomas, Alex Abraham, Nikhil Jiji and Rohan Julius.

## Data

A **synthetic** dataset built for this study: 119,477 bookings, 30,239 customers, 350 workers and 23,338 shifts from September to November 2026. It's in `data/` and on [Kaggle](https://www.kaggle.com/datasets/alexabraham629/quick-service-on-demand-house-services-2026). The findings show the method and the decision logic. They don't measure a real market.

## Method

1. Seven CSV tables loaded into MySQL 8
2. Nine analysis queries using CTEs, joins, window functions and CASE logic
3. A Power BI star schema with 33 DAX measures
4. A four-page dashboard with slicers and cross-filtering
5. Dashboard KPIs checked against the SQL results

## Key findings

- **One booking in five goes unserved.** Fulfilment is 80.2%. No worker was free for 11.6% of bookings, and customers cancelled another 8.2%. At list price that's ₹55.1 lakh, against ₹1.85 crore earned.
- **Shifts miss the peaks.** At 8 AM, 87 workers face 171 bookings a day and 31% are lost. At 1 PM, 232 workers wait for 51.
- **Three areas are short of staff.** Whitefield, Bellandur and Sarjapur Road run at 69-79% utilisation and lose 15-21% of bookings.
- **The pre-Diwali rush did most of the damage.** Four weeks account for 55% of the quarter's lost revenue.

![Workforce Allocation page](images/workforce_allocation.png)

![Demand and Traffic page](images/demand_traffic.png)

## Recommendation

Re-time shifts around the morning and evening peaks and move surplus workers first, because both cost almost nothing. Then hire 46 workers for the three short areas and plan festival capacity three weeks ahead.

## Limitations

Lost revenue is valued at list price, so the real loss is lower. Travel between areas, worker skills and customer churn are simplified, and one quarter can't show seasonality beyond Diwali.

## Repository structure

```
├── sql/quickhelp_analysis.sql              # Creates the database, loads the data, runs the 9 queries
├── powerbi/
│   ├── QuickHelp_PowerBI_project.zip       # Power BI project (.pbip)
│   └── dax_measures.tmdl                   # The 33 DAX measures, readable on GitHub
├── data/quickhelp_data.zip                 # Seven CSV tables
├── reports/                                # Report (18 pages), 10-slide deck, dashboard PDF
└── images/                                 # Dashboard pages
```

## How to run

**SQL:** extract `quickhelp_data.zip` into a `quickhelp` folder inside MySQL's `Uploads` folder, then run the script in MySQL Workbench. Edit the paths if your MySQL is installed elsewhere.

**Power BI:** extract the project zip and open `QuickHelp.pbip` in Power BI Desktop. Extract the CSVs into `C:\quickhelp\data`, or change the `ProjectFolder` parameter, then refresh.

## Tech stack

MySQL 8 · Power BI (DAX, Power Query) · Python (pandas, NumPy) for data generation

An AI assistant helped with the scripts and the report draft. Section 7 of the report lists the prompts and the checks we ran.

MBA coursework in Applied Business Data Modelling, CHRIST (Deemed to be University), December 2026.
