-- Mega Supermart Task 2: analytical SQL reference (DuckDB)
-- Run from the project root; source CSVs are preserved.
CREATE VIEW transactions AS
SELECT * EXCLUDE(rn) FROM (
 SELECT *, row_number() OVER(PARTITION BY TransactionID ORDER BY TransactionID) rn
 FROM read_csv_auto('data/raw/SalesTransactions.csv',header=true)
) WHERE rn=1;
CREATE VIEW products AS SELECT * FROM read_csv_auto('data/raw/Products.csv',header=true);
CREATE VIEW lines AS
SELECT l.*,t.StoreID,t.TransactionDateTime,t.TransactionType,
       coalesce(p.Category,'Unknown') Category,
       Quantity*UnitPriceCAD-DiscountAmountCAD NetSalesCAD,
       Quantity*UnitCostAtSaleCAD COGSCAD,
       Quantity*UnitPriceCAD-DiscountAmountCAD-Quantity*UnitCostAtSaleCAD GrossProfitCAD
FROM read_csv_auto('data/raw/SalesLineItems.csv',header=true) l
JOIN transactions t USING(TransactionID) LEFT JOIN products p USING(ProductID);
-- Store/category/month sales:
SELECT StoreID,sum(NetSalesCAD) NetSalesCAD,sum(GrossProfitCAD) GrossProfitCAD
FROM lines GROUP BY StoreID ORDER BY NetSalesCAD DESC;
SELECT Category,sum(NetSalesCAD) NetSalesCAD,sum(GrossProfitCAD) GrossProfitCAD
FROM lines GROUP BY Category ORDER BY NetSalesCAD DESC;
