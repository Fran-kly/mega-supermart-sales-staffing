-- ==========================================
-- MEGA SUPERMART TASK 2
-- DATA IMPORT AND PREPARATION
-- ==========================================

-- 1. EMPLOYEES TABLE

CREATE TABLE raw_employees (
    EmployeeID TEXT PRIMARY KEY,
    SourceRecordID TEXT,
    StoreID TEXT,
    Department TEXT,
    JobTitle TEXT,
    Gender TEXT,
    BirthDate TEXT,
    HireDate TEXT,
    AgeYears INTEGER,
    LengthOfServiceYears REAL,
    EmploymentType TEXT,
    HourlyRateCAD REAL,
    Task1ScheduledHours2025 REAL,
    Task1AbsentHours REAL,
    Task1AbsenceRate REAL,
    Task2ScheduledHours2025 REAL,
    Task2AbsentHours2025 REAL,
    AbsenceValueBasis TEXT
);

-- Verify that our Employees table exists

SELECT table_name
FROM information_schema.tables
WHERE table_schema = 'public'
AND table_name = 'raw_employees';

-- ==========================================
-- EMPLOYEES DATA IMPORT VERIFICATION
-- ==========================================

-- Check total number of imported employees
SELECT COUNT(*) AS total_employees
FROM raw_employees;

-- Preview first five employee records
SELECT *
FROM raw_employees
LIMIT 5;

-- ==========================================
-- EMPLOYEES DATA QUALITY CHECKS
-- ==========================================

-- Check missing values in important columns

SELECT
    COUNT(*) AS total_records,
    COUNT(*) FILTER (WHERE employeeid IS NULL) AS missing_employee_id,
    COUNT(*) FILTER (WHERE storeid IS NULL) AS missing_store_id,
    COUNT(*) FILTER (WHERE department IS NULL) AS missing_department,
    COUNT(*) FILTER (WHERE hourlyratecad IS NULL) AS missing_hourly_rate
FROM raw_employees;

-- Check for duplicate EmployeeIDs

SELECT
    employeeid,
    COUNT(*) AS occurrence
FROM raw_employees
GROUP BY employeeid
HAVING COUNT(*) > 1;

-- Check for invalid numerical values

SELECT *
FROM raw_employees
WHERE
    ageyears < 0
    OR lengthofserviceyears < 0
    OR hourlyratecad <= 0
    OR task1scheduledhours2025 < 0
    OR task2scheduledhours2025 < 0
    OR task2absenthours2025 < 0;

-- =========================================
-- 2. CREATE RAW STORES TABLE
-- =========================================

CREATE TABLE raw_stores (
    StoreID TEXT PRIMARY KEY,
    StoreName TEXT,
    City TEXT,
    Province TEXT,
    BusinessUnit TEXT,
    Division TEXT,
    FloorAreaSqFt INTEGER,
    OpeningHour INTEGER,
    ClosingHour INTEGER
);

-- =========================================
-- 3. STORES DATA QUALITY CHECKS
-- =========================================

-- Check for missing values
SELECT
    COUNT(*) AS total_stores,
    COUNT(*) FILTER (WHERE storeid IS NULL) AS missing_store_id,
    COUNT(*) FILTER (WHERE storename IS NULL) AS missing_store_name,
    COUNT(*) FILTER (WHERE city IS NULL) AS missing_city,
    COUNT(*) FILTER (WHERE province IS NULL) AS missing_province
FROM raw_stores;


-- Check for duplicate StoreIDs
SELECT
    storeid,
    COUNT(*) AS occurrence
FROM raw_stores
GROUP BY storeid
HAVING COUNT(*) > 1;


-- Check for invalid store details
SELECT *
FROM raw_stores
WHERE
    floorareasqft <= 0
    OR openinghour < 0
    OR closinghour > 24
    OR openinghour >= closinghour;

-- =========================================
-- 4. EMPLOYEE-TO-STORE REFERENTIAL INTEGRITY
-- =========================================

SELECT
    e.employeeid,
    e.storeid
FROM raw_employees AS e
LEFT JOIN raw_stores AS s
    ON e.storeid = s.storeid
WHERE s.storeid IS NULL;

-- =========================================
-- 5. CREATE RAW PRODUCTS TABLE
-- =========================================

CREATE TABLE raw_products (
    ProductID TEXT PRIMARY KEY,
    ProductName TEXT,
    Category TEXT,
    StandardUnitCostCAD NUMERIC(10,2),
    ListPriceCAD NUMERIC(10,2)
);

-- =========================================
-- 6. PRODUCTS DATA QUALITY CHECKS
-- =========================================

-- Check for missing values
SELECT
    COUNT(*) AS total_products,
    COUNT(*) FILTER (WHERE productid IS NULL) AS missing_product_id,
    COUNT(*) FILTER (WHERE productname IS NULL) AS missing_product_name,
    COUNT(*) FILTER (WHERE category IS NULL) AS missing_category,
    COUNT(*) FILTER (WHERE standardunitcostcad IS NULL) AS missing_unit_cost,
    COUNT(*) FILTER (WHERE listpricecad IS NULL) AS missing_list_price
FROM raw_products;

-- =========================================
-- 7. CREATE RAW SALES TRANSACTIONS TABLE
-- =========================================

CREATE TABLE raw_sales_transactions (
    TransactionID TEXT PRIMARY KEY,
    StoreID TEXT,
    TransactionDateTime TIMESTAMP,
    TransactionType TEXT,
    OriginalTransactionID TEXT
);

-- =========================================
-- 8. CREATE SALES TRANSACTIONS STAGING TABLE
-- =========================================

CREATE TABLE stg_sales_transactions (
    TransactionID TEXT,
    StoreID TEXT,
    TransactionDateTime TEXT,
    TransactionType TEXT,
    OriginalTransactionID TEXT
);

-- Data quality finding:
-- SalesTransactions contains 2 records with invalid timestamps.
-- TX00000251 and TX00000901.
-- Both records have TransactionType = 'Sale' and StoreID = 'ST01'.
-- Original records are preserved in stg_sales_transactions.

-- =========================================
-- 9. SALES TRANSACTION DATA QUALITY CHECKS
-- =========================================

-- Check duplicate transaction IDs
SELECT
    transactionid,
    COUNT(*) AS occurrence
FROM stg_sales_transactions
GROUP BY transactionid
HAVING COUNT(*) > 1;

-- Inspect duplicate transaction records
SELECT *
FROM stg_sales_transactions
WHERE transactionid IN (
    SELECT transactionid
    FROM stg_sales_transactions
    GROUP BY transactionid
    HAVING COUNT(*) > 1
)
ORDER BY transactionid;

-- Duplicate transaction investigation:
-- Four TransactionIDs occur twice.
-- Both records for each ID are identical.
-- Affected IDs:
-- TX00000071
-- TX00000411
-- TX00001501
-- TX00003001
-- Eight records are involved in total.
-- No records deleted; original staging data preserved.

/*
SALES TRANSACTIONS - INITIAL DATA QUALITY FINDINGS

Total staging records: 1,000,004
Sale records: 975,004
Return records: 25,000

Invalid transaction timestamps: 2
Duplicate TransactionIDs: 4
Each duplicate TransactionID occurs twice.
The duplicate rows were inspected and confirmed to be exact copies.

The original raw staging data is preserved.
Cleaning will be performed separately after validation.
*/

/*
ORIGINAL TRANSACTION REFERENCE CHECK

All 25,000 Return records have an OriginalTransactionID
that matches an existing transaction in the staging table.

Further validation is required to confirm that each referenced
transaction is a Sale.
*/

CREATE TABLE stg_sales_line_items (
    SalesLineID TEXT,
    TransactionID TEXT,
    ProductID TEXT,
    Quantity TEXT,
    UnitPriceCAD TEXT,
    DiscountAmountCAD TEXT,
    UnitCostAtSaleCAD TEXT,
    OriginalSalesLineID TEXT
);

/*
SALES LINE ITEMS - QUANTITY VALIDATION

Total records: 2,422,363
Duplicate SalesLineIDs: 0
Invalid numeric values: 0
Invalid sale/return quantity records: 0

Sale quantities are positive.
Return quantities are negative.
*/

/*
PRODUCT REFERENCE VALIDATION

Five sales line records reference ProductID PR9999,
which does not exist in raw_products.

Affected SalesLineIDs:
SL000000601
SL000004001
SL000008001
SL000012001
SL000016001

These records are flagged for investigation.
No records have been deleted or modified.
*/

/*
UNMATCHED PRODUCT REFERENCE

Five sales lines reference PR9999, which is absent
from raw_products.

All five records are Sale transactions.
Their quantities, selling prices and historical costs
are available and valid.

Decision:
Preserve the five records for financial calculations.
Flag their product category as unknown.
Do not invent a product classification.
*/

WITH unique_transactions AS (
    SELECT DISTINCT
        transactionid,
        storeid,
        transactiontype,
        originaltransactionid
    FROM stg_sales_transactions
)

WITH unique_transactions AS (
    SELECT DISTINCT
        transactionid,
        transactiontype
    FROM stg_sales_transactions
)
SELECT
    t.transactiontype,
    COUNT(*) AS invalid_reference_records
FROM stg_sales_line_items AS l
JOIN unique_transactions AS t
    ON l.transactionid = t.transactionid
WHERE
    (t.transactiontype = 'Return'
        AND (l.originalsaleslineid IS NULL
             OR TRIM(l.originalsaleslineid) = ''))
    OR
    (t.transactiontype = 'Sale'
        AND l.originalsaleslineid IS NOT NULL
        AND TRIM(l.originalsaleslineid) <> '')
GROUP BY t.transactiontype;


SELECT
    r.saleslineid AS return_line_id,
    r.originalsaleslineid,
    rt.storeid AS return_store,
    ot.storeid AS original_store,
    ot.transactiontype AS original_type,
    r.productid AS return_product,
    s.productid AS original_product
FROM stg_sales_line_items AS r
JOIN stg_sales_transactions AS rt
    ON r.transactionid = rt.transactionid
JOIN stg_sales_line_items AS s
    ON r.originalsaleslineid = s.saleslineid
JOIN stg_sales_transactions AS ot
    ON s.transactionid = ot.transactionid
WHERE
    ot.transactiontype <> 'Sale'
    OR rt.originaltransactionid <> s.transactionid
    OR rt.storeid <> ot.storeid
    OR r.productid <> s.productid;

SELECT
    r.saleslineid AS return_line_id,
    rt.transactiondatetime AS return_date,
    ot.transactiondatetime AS original_sale_date,
    rt.transactiondatetime::TIMESTAMP::DATE -
        ot.transactiondatetime::TIMESTAMP::DATE AS days_until_return
FROM stg_sales_line_items AS r
JOIN stg_sales_transactions AS rt
    ON r.transactionid = rt.transactionid
JOIN stg_sales_line_items AS s
    ON r.originalsaleslineid = s.saleslineid
JOIN stg_sales_transactions AS ot
    ON s.transactionid = ot.transactionid
WHERE
    rt.transactiontype = 'Return'
    AND (
        rt.transactiondatetime::TIMESTAMP::DATE -
            ot.transactiondatetime::TIMESTAMP::DATE < 1
        OR rt.transactiondatetime::TIMESTAMP::DATE -
            ot.transactiondatetime::TIMESTAMP::DATE > 28
        OR EXTRACT(YEAR FROM rt.transactiondatetime::TIMESTAMP) <> 2025
        OR EXTRACT(YEAR FROM ot.transactiondatetime::TIMESTAMP) <> 2025
    );

SELECT
    originalsaleslineid,
    COUNT(*) AS return_count
FROM stg_sales_line_items
WHERE originalsaleslineid IS NOT NULL
  AND TRIM(originalsaleslineid) <> ''
GROUP BY originalsaleslineid
HAVING COUNT(*) > 1;

SELECT *
FROM stg_sales_line_items
WHERE
    unitpricecad::NUMERIC <= 0
    OR unitcostatsalecad::NUMERIC <= 0
    OR discountamountcad::NUMERIC < 0;

SELECT *
FROM stg_sales_line_items
WHERE
    unitpricecad::NUMERIC <= 0
    OR unitcostatsalecad::NUMERIC <= 0;

SELECT
    t.transactiontype,
    COUNT(*) AS invalid_discount_records
FROM stg_sales_line_items AS l
JOIN (
    SELECT DISTINCT transactionid, transactiontype
    FROM stg_sales_transactions
) AS t
    ON l.transactionid = t.transactionid
WHERE
    (t.transactiontype = 'Sale'
        AND l.discountamountcad::NUMERIC < 0)
    OR
    (t.transactiontype = 'Return'
        AND l.discountamountcad::NUMERIC > 0)
GROUP BY t.transactiontype;

SELECT
    r.saleslineid AS return_line_id,
    s.saleslineid AS original_line_id,
    r.discountamountcad AS return_discount,
    s.discountamountcad AS original_discount,
    r.unitcostatsalecad AS return_unit_cost,
    s.unitcostatsalecad AS original_unit_cost
FROM stg_sales_line_items AS r
JOIN stg_sales_line_items AS s
    ON r.originalsaleslineid = s.saleslineid
WHERE
    r.discountamountcad::NUMERIC
        <> -s.discountamountcad::NUMERIC
    OR
    r.unitcostatsalecad::NUMERIC
        <> s.unitcostatsalecad::NUMERIC;

SELECT
    r.saleslineid AS return_line_id,
    s.saleslineid AS original_line_id,
    r.unitcostatsalecad AS return_unit_cost,
    s.unitcostatsalecad AS original_unit_cost
FROM stg_sales_line_items AS r
JOIN stg_sales_line_items AS s
    ON r.originalsaleslineid = s.saleslineid
WHERE
    r.unitcostatsalecad::NUMERIC
        <> s.unitcostatsalecad::NUMERIC;

SELECT
    r.saleslineid AS return_line_id,
    s.saleslineid AS original_line_id,
    r.unitpricecad AS return_price,
    s.unitpricecad AS original_price,
    r.quantity AS return_quantity,
    s.quantity AS original_quantity
FROM stg_sales_line_items AS r
JOIN stg_sales_line_items AS s
    ON r.originalsaleslineid = s.saleslineid
WHERE
    r.unitpricecad::NUMERIC <> s.unitpricecad::NUMERIC
    OR ABS(r.quantity::INTEGER) > s.quantity::INTEGER;

SELECT
    r.saleslineid AS return_line_id,
    r.discountamountcad AS actual_return_discount,
    s.discountamountcad AS original_discount,
    r.quantity AS returned_quantity,
    s.quantity AS original_quantity
FROM stg_sales_line_items AS r
JOIN stg_sales_line_items AS s
    ON r.originalsaleslineid = s.saleslineid
WHERE
    ROUND(
        r.discountamountcad::NUMERIC,
        2
    ) <>
    ROUND(
        -s.discountamountcad::NUMERIC
        * ABS(r.quantity::INTEGER)::NUMERIC
        / s.quantity::INTEGER,
        2
    );

SELECT
    r.saleslineid AS return_line_id,
    s.saleslineid AS original_line_id,
    r.discountamountcad AS actual_return_discount,
    s.discountamountcad AS original_discount,
    r.quantity AS returned_quantity,
    s.quantity AS original_quantity,
    ROUND(
        -s.discountamountcad::NUMERIC
        * ABS(r.quantity::INTEGER)::NUMERIC
        / s.quantity::INTEGER,
        2
    ) AS expected_return_discount
FROM stg_sales_line_items AS r
JOIN stg_sales_line_items AS s
    ON r.originalsaleslineid = s.saleslineid
WHERE
    ROUND(r.discountamountcad::NUMERIC, 2)
    <>
    ROUND(
        -s.discountamountcad::NUMERIC
        * ABS(r.quantity::INTEGER)::NUMERIC
        / s.quantity::INTEGER,
        2
    )
LIMIT 10;

SELECT
    COUNT(*) AS flagged_records,
    COUNT(*) FILTER (
        WHERE ABS(
            r.discountamountcad::NUMERIC -
            (
                -s.discountamountcad::NUMERIC
                * ABS(r.quantity::INTEGER)::NUMERIC
                / s.quantity::INTEGER
            )
        ) <= 0.01
    ) AS within_one_cent,
    COUNT(*) FILTER (
        WHERE ABS(
            r.discountamountcad::NUMERIC -
            (
                -s.discountamountcad::NUMERIC
                * ABS(r.quantity::INTEGER)::NUMERIC
                / s.quantity::INTEGER
            )
        ) > 0.01
    ) AS above_one_cent,
    MAX(ABS(
        r.discountamountcad::NUMERIC -
        (
            -s.discountamountcad::NUMERIC
            * ABS(r.quantity::INTEGER)::NUMERIC
            / s.quantity::INTEGER
        )
    )) AS largest_difference
FROM stg_sales_line_items AS r
JOIN stg_sales_line_items AS s
    ON r.originalsaleslineid = s.saleslineid
WHERE
    ROUND(r.discountamountcad::NUMERIC, 2)
    <>
    ROUND(
        -s.discountamountcad::NUMERIC
        * ABS(r.quantity::INTEGER)::NUMERIC
        / s.quantity::INTEGER,
        2
    );

SELECT
    COUNT(*) AS total_lines,
    MIN(quantity::INTEGER) AS minimum_quantity,
    MAX(quantity::INTEGER) AS maximum_quantity,
    MIN(unitpricecad::NUMERIC) AS minimum_unit_price,
    MAX(unitpricecad::NUMERIC) AS maximum_unit_price,
    MIN(unitcostatsalecad::NUMERIC) AS minimum_unit_cost,
    MAX(unitcostatsalecad::NUMERIC) AS maximum_unit_cost,
    SUM(
        CASE WHEN originalsaleslineid IS NOT NULL
        THEN 1 ELSE 0 END
    ) AS return_lines
FROM stg_sales_line_items;

CREATE TABLE stg_staff_shifts (
    ShiftID TEXT,
    EmployeeID TEXT,
    StoreID TEXT,
    ShiftDate TEXT,
    ScheduledStart TEXT,
    ScheduledEnd TEXT,
    ScheduledHours TEXT,
    AbsentHours TEXT,
    OvertimeHours TEXT
);

DROP TABLE IF EXISTS stg_staff_shifts;

CREATE TABLE stg_staff_shifts (
    ShiftID TEXT,
    EmployeeID TEXT,
    StoreID TEXT,
    ShiftDate TEXT,
    StartTime TEXT,
    EndTime TEXT,
    ScheduledHours TEXT,
    WorkedHours TEXT,
    AbsentHours TEXT,
    OvertimeHours TEXT,
    LabourCostCAD TEXT
);

SELECT
    shiftid,
    COUNT(*) AS occurrence
FROM stg_staff_shifts
GROUP BY shiftid
HAVING COUNT(*) > 1;

SELECT
    sh.shiftid,
    sh.employeeid,
    sh.storeid
FROM stg_staff_shifts AS sh
LEFT JOIN raw_employees AS e
    ON sh.employeeid = e.employeeid
LEFT JOIN raw_stores AS s
    ON sh.storeid = s.storeid
WHERE e.employeeid IS NULL
   OR s.storeid IS NULL;

SELECT *
FROM stg_staff_shifts
WHERE scheduledhours !~ '^[0-9]+(\.[0-9]+)?$'
   OR workedhours !~ '^[0-9]+(\.[0-9]+)?$'
   OR absenthours !~ '^[0-9]+(\.[0-9]+)?$'
   OR overtimehours !~ '^[0-9]+(\.[0-9]+)?$'
   OR labourcostcad !~ '^[0-9]+(\.[0-9]+)?$';

SELECT
    shiftid,
    scheduledhours,
    scheduledhours !~ '^[0-9]+(\.[0-9]+)?$' AS bad_scheduled,
    workedhours,
    workedhours !~ '^[0-9]+(\.[0-9]+)?$' AS bad_worked,
    absenthours,
    absenthours !~ '^[0-9]+(\.[0-9]+)?$' AS bad_absent,
    overtimehours,
    overtimehours !~ '^[0-9]+(\.[0-9]+)?$' AS bad_overtime,
    labourcostcad,
    labourcostcad !~ '^[0-9]+(\.[0-9]+)?$' AS bad_labour_cost
FROM stg_staff_shifts
WHERE scheduledhours !~ '^[0-9]+(\.[0-9]+)?$'
   OR workedhours !~ '^[0-9]+(\.[0-9]+)?$'
   OR absenthours !~ '^[0-9]+(\.[0-9]+)?$'
   OR overtimehours !~ '^[0-9]+(\.[0-9]+)?$'
   OR labourcostcad !~ '^[0-9]+(\.[0-9]+)?$';

SELECT
    shiftid,
    scheduledhours !~ '^[0-9]+(\.[0-9]+)?$' AS bad_scheduled,
    workedhours !~ '^[0-9]+(\.[0-9]+)?$' AS bad_worked,
    absenthours !~ '^[0-9]+(\.[0-9]+)?$' AS bad_absent,
    overtimehours !~ '^[0-9]+(\.[0-9]+)?$' AS bad_overtime,
    labourcostcad !~ '^[0-9]+(\.[0-9]+)?$' AS bad_labour_cost
FROM stg_staff_shifts
WHERE scheduledhours !~ '^[0-9]+(\.[0-9]+)?$'
   OR workedhours !~ '^[0-9]+(\.[0-9]+)?$'
   OR absenthours !~ '^[0-9]+(\.[0-9]+)?$'
   OR overtimehours !~ '^[0-9]+(\.[0-9]+)?$'
   OR labourcostcad !~ '^[0-9]+(\.[0-9]+)?$';

SELECT
    shiftid,
    absenthours,
    overtimehours,
    labourcostcad
FROM stg_staff_shifts
WHERE shiftid IN (
    'SH0000081',
    'SH0000421',
    'SH0000911'
);

SELECT *
FROM stg_staff_shifts
WHERE shiftid IN (
    'SH0000081',
    'SH0000421',
    'SH0000911'
);

SELECT
    shiftid,
    scheduledhours,
    workedhours,
    absenthours,
    overtimehours,
    labourcostcad
FROM stg_staff_shifts
WHERE shiftid IN (
    'SH0000081',
    'SH0000421',
    'SH0000911'
);

SELECT
    CONCAT(
        'Shift: ', shiftid,
        ' | Scheduled: ', scheduledhours,
        ' | Worked: ', workedhours,
        ' | Absent: ', absenthours,
        ' | Overtime: ', overtimehours,
        ' | Labour cost: ', labourcostcad
    ) AS shift_details
FROM stg_staff_shifts
WHERE shiftid IN (
    'SH0000081',
    'SH0000421',
    'SH0000911'
);