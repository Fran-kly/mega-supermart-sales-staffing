# Mega Supermart – Retail Sales & Staffing Efficiency Analysis

## Project Overview

This project analyses Mega Supermart's retail sales, profitability, labour efficiency and customer demand patterns using supplied operational datasets.

Completed as part of the RDAMP Data Analytics Programme. This is an educational case study, not paid client work.

## Business Questions

- How do sales and profitability vary across stores and product categories?
- How efficiently are labour hours being used to generate sales?
- How do customer demand patterns relate to staffing and store performance?

## Tools Used

- SQL (DuckDB)
- Microsoft Excel
- Power BI
- Power Query and DAX

## Key Findings

- Total net sales: CAD 275,313,915.30.
- Gross profit: CAD 101,035,601.10.
- ST04 (Vancouver) recorded the highest net sales: CAD 56,588,603.25.
- ST09 (Brandon) recorded the highest sales per worked labour hour.
- Hour 16 recorded the highest transaction counts.

## Data Preparation

- Identified and removed four duplicate transaction records.
- Investigated two invalid transaction timestamps.
- Retained five sales lines with unknown product IDs under an Unknown category.
- Excluded three shifts with negative absence hours.
- Aggregated sales and labour data appropriately for business metrics.

## Recommendations

- Review labour efficiency across stores.
- Investigate stores with relatively high labour costs as a percentage of sales.
- Align shift coverage with observed customer demand.
- Standardise inconsistent product category labels.

## Limitations

The analysis uses historical simulated business data. Observed relationships do not establish causation or prove that staffing changes will increase sales.

## Repository Structure

- `sql/` – SQL preparation and analysis scripts.
- `workbooks/` – Excel analysis workbook.
- `dashboard/` – Power BI dashboard.
- `reports/` – Management report.
- `docs/` – Reproduction instructions.

## Author

Franklyn Chigozirim Ngurukwem

RDAMP Data Analytics Portfolio – Educational Case Study
