/*
================================================================================
  DATA CLEANING PROJECT: Nashville Housing Dataset
  Tool     : SQL Server Management Studio (SSMS)
  Database : PortfolioProject
  Table    : dbo.NashvilleHousing
  Author   : Gogo Harrison
  Date     : 11 March 2026
--------------------------------------------------------------------------------
  WORKFLOW OVERVIEW
  ─────────────────
  Step 1  │ Exploratory Data Inspection
  Step 2  │ Standardize Date Format
  Step 3  │ Populate NULL Property Addresses
  Step 4  │ Split PropertyAddress into Address + City
  Step 5  │ Split OwnerAddress  into Address + City + State
  Step 6  │ Standardize 'SoldAsVacant' (Y/N → Yes/No)
  Step 7  │ Remove Duplicate Records
  Step 8  │ Trim & Standardize Free-Text Fields
  Step 9  │ Flag & Inspect Outliers
  Step 10 │ Drop Redundant / Raw Columns
================================================================================
*/


/*
================================================================================
  STEP 1 – EXPLORATORY DATA INSPECTION
  Purpose : To understand shape, nulls, and value distributions before touching data.
================================================================================
*/

-- 1a. Full table preview
SELECT TOP 100 *
FROM PortfolioProject.dbo.NashvilleHousing;


-- 1b. Row count
SELECT COUNT(*) AS TotalRows
FROM PortfolioProject.dbo.NashvilleHousing;


-- 1c. NULL counts for every column
--     Paste this template and run; expand as needed.
SELECT
    SUM(CASE WHEN UniqueID       IS NULL THEN 1 ELSE 0 END) AS Null_UniqueID,
    SUM(CASE WHEN ParcelID       IS NULL THEN 1 ELSE 0 END) AS Null_ParcelID,
    SUM(CASE WHEN LandUse        IS NULL THEN 1 ELSE 0 END) AS Null_LandUse,
    SUM(CASE WHEN PropertyAddress IS NULL THEN 1 ELSE 0 END) AS Null_PropertyAddress,
    SUM(CASE WHEN SaleDate        IS NULL THEN 1 ELSE 0 END) AS Null_SaleDate,
    SUM(CASE WHEN SalePrice       IS NULL THEN 1 ELSE 0 END) AS Null_SalePrice,
    SUM(CASE WHEN LegalReference  IS NULL THEN 1 ELSE 0 END) AS Null_LegalReference,
    SUM(CASE WHEN SoldAsVacant    IS NULL THEN 1 ELSE 0 END) AS Null_SoldAsVacant,
    SUM(CASE WHEN OwnerName       IS NULL THEN 1 ELSE 0 END) AS Null_OwnerName,
    SUM(CASE WHEN OwnerAddress    IS NULL THEN 1 ELSE 0 END) AS Null_OwnerAddress,
    SUM(CASE WHEN Acreage         IS NULL THEN 1 ELSE 0 END) AS Null_Acreage,
    SUM(CASE WHEN TaxDistrict     IS NULL THEN 1 ELSE 0 END) AS Null_TaxDistrict,
    SUM(CASE WHEN LandValue       IS NULL THEN 1 ELSE 0 END) AS Null_LandValue,
    SUM(CASE WHEN BuildingValue   IS NULL THEN 1 ELSE 0 END) AS Null_BuildingValue,
    SUM(CASE WHEN TotalValue      IS NULL THEN 1 ELSE 0 END) AS Null_TotalValue,
    SUM(CASE WHEN YearBuilt       IS NULL THEN 1 ELSE 0 END) AS Null_YearBuilt,
    SUM(CASE WHEN Bedrooms        IS NULL THEN 1 ELSE 0 END) AS Null_Bedrooms,
    SUM(CASE WHEN FullBath        IS NULL THEN 1 ELSE 0 END) AS Null_FullBath,
    SUM(CASE WHEN HalfBath        IS NULL THEN 1 ELSE 0 END) AS Null_HalfBath
FROM PortfolioProject.dbo.NashvilleHousing;


-- 1d. Distinct values for key categorical columns
SELECT DISTINCT LandUse
FROM PortfolioProject.dbo.NashvilleHousing
ORDER BY LandUse;

SELECT DISTINCT SoldAsVacant
FROM PortfolioProject.dbo.NashvilleHousing
ORDER BY SoldAsVacant;
---We can see that 'VACANT RESIDENTIAL LAND'is incorrectly spelled as 'VACANT RESIENTIAL LAND'.
-- We will correct this

-- First, confirm which spelling is the typo and how many rows it affects
SELECT LandUse, COUNT(*) AS Count
FROM PortfolioProject.dbo.NashvilleHousing
GROUP BY LandUse
HAVING LandUse IN ('VACANT RESIDENTIAL LAND', 'VACANT RESIENTIAL LAND');

-- Fix the misspelling
UPDATE PortfolioProject.dbo.NashvilleHousing
SET LandUse = 'VACANT RESIDENTIAL LAND'
WHERE LandUse = 'VACANT RESIENTIAL LAND';

-- Verify only one value remains
SELECT LandUse, COUNT(*) AS Count
FROM PortfolioProject.dbo.NashvilleHousing
WHERE LandUse = 'VACANT RESIDENTIAL LAND'
GROUP BY LandUse;

/*
================================================================================
  STEP 2 – STANDARDIZE DATE FORMAT
  Issue   : SaleDate is stored as DATETIME; only the date portion is meaningful.
  Fix     : Add a new DATE column SaleDateConverted; keep original for audit trail.
  NOTE    : Direct UPDATE on SaleDate can silently fail in some SSMS configurations
            because the column type stays DATETIME. Adding a new column is safer
            and preserves the raw value.
================================================================================
*/

-- 2a. Preview the conversion before applying it
SELECT
    SaleDate,
    CONVERT(DATE, SaleDate) AS SaleDateConverted
FROM PortfolioProject.dbo.NashvilleHousing;


-- 2b. Add a properly typed DATE column (run once)
ALTER TABLE PortfolioProject.dbo.NashvilleHousing
    ADD SaleDateConverted DATE;


-- 2c. Populate the new column
UPDATE PortfolioProject.dbo.NashvilleHousing
SET    SaleDateConverted = CONVERT(DATE, SaleDate);


-- 2d. Verify
SELECT TOP 10 SaleDate, SaleDateConverted
FROM PortfolioProject.dbo.NashvilleHousing;


/*
================================================================================
  STEP 3 – POPULATE NULL PROPERTY ADDRESSES
  Logic   : The same ParcelID always maps to the same physical address.
            We can borrow the address from any non-NULL sibling row that
            shares the ParcelID, as long as it is a different UniqueID.
================================================================================
*/

-- 3a. Audit: how many rows have a NULL PropertyAddress?
SELECT COUNT(*) AS NullAddressCount
FROM PortfolioProject.dbo.NashvilleHousing
WHERE PropertyAddress IS NULL;


-- 3b. Preview which rows will be filled and with what value
SELECT
    a.UniqueID,
    a.ParcelID,
    a.PropertyAddress                          AS Address_Before,
    b.PropertyAddress                          AS Address_Donor,
    ISNULL(a.PropertyAddress, b.PropertyAddress) AS Address_After
FROM PortfolioProject.dbo.NashvilleHousing  a
JOIN PortfolioProject.dbo.NashvilleHousing  b
    ON  a.ParcelID   = b.ParcelID
    AND a.[UniqueID] <> b.[UniqueID]
WHERE a.PropertyAddress IS NULL;


-- 3c. Apply the fill
UPDATE a
SET    a.PropertyAddress = ISNULL(a.PropertyAddress, b.PropertyAddress)
FROM PortfolioProject.dbo.NashvilleHousing  a
JOIN PortfolioProject.dbo.NashvilleHousing  b
    ON  a.ParcelID   = b.ParcelID
    AND a.[UniqueID] <> b.[UniqueID]
WHERE a.PropertyAddress IS NULL;


-- 3d. Confirm: should return 0
SELECT COUNT(*) AS RemainingNullAddresses
FROM PortfolioProject.dbo.NashvilleHousing
WHERE PropertyAddress IS NULL;


/*
================================================================================
  STEP 4 – SPLIT PropertyAddress INTO Address + City
  Format  : "123 MAIN ST, NASHVILLE"
  Method  : SUBSTRING + CHARINDEX (no PARSENAME — no dots in this field)
================================================================================
*/

-- 4a. Preview the split
SELECT
    SUBSTRING(PropertyAddress, 1, CHARINDEX(',', PropertyAddress) - 1)       AS PropertyStreetAddress,
    LTRIM(SUBSTRING(PropertyAddress, CHARINDEX(',', PropertyAddress) + 1,
                    LEN(PropertyAddress)))                                     AS PropertyCity
FROM PortfolioProject.dbo.NashvilleHousing;


-- 4b. Add columns (run once)
ALTER TABLE PortfolioProject.dbo.NashvilleHousing
    ADD PropertySplitAddress NVARCHAR(255),
        PropertySplitCity    NVARCHAR(255);


-- 4c. Populate both columns in a single UPDATE for efficiency
UPDATE PortfolioProject.dbo.NashvilleHousing
SET
    PropertySplitAddress = SUBSTRING(PropertyAddress, 1, CHARINDEX(',', PropertyAddress) - 1),
    PropertySplitCity    = LTRIM(SUBSTRING(PropertyAddress, CHARINDEX(',', PropertyAddress) + 1,
                                           LEN(PropertyAddress)));


-- 4d. Verify
SELECT TOP 10 PropertyAddress, PropertySplitAddress, PropertySplitCity
FROM PortfolioProject.dbo.NashvilleHousing;


/*
================================================================================
  STEP 5 – SPLIT OwnerAddress INTO Address + City + State
  Format  : "123 MAIN ST, NASHVILLE, TN"
  Method  : PARSENAME after replacing commas with dots.
            PARSENAME reads right-to-left (part 1 = rightmost).
================================================================================
*/

-- 5a. Preview the three-way split
SELECT
    PARSENAME(REPLACE(OwnerAddress, ',', '.'), 3) AS OwnerStreetAddress,
    PARSENAME(REPLACE(OwnerAddress, ',', '.'), 2) AS OwnerCity,
    PARSENAME(REPLACE(OwnerAddress, ',', '.'), 1) AS OwnerState
FROM PortfolioProject.dbo.NashvilleHousing;


-- 5b. Add columns (run once)
ALTER TABLE PortfolioProject.dbo.NashvilleHousing
    ADD OwnerSplitAddress NVARCHAR(255),
        OwnerSplitCity    NVARCHAR(255),
        OwnerSplitState   NVARCHAR(50);


-- 5c. Populate all three columns in a single UPDATE
UPDATE PortfolioProject.dbo.NashvilleHousing
SET
    OwnerSplitAddress = LTRIM(PARSENAME(REPLACE(OwnerAddress, ',', '.'), 3)),
    OwnerSplitCity    = LTRIM(PARSENAME(REPLACE(OwnerAddress, ',', '.'), 2)),
    OwnerSplitState   = LTRIM(PARSENAME(REPLACE(OwnerAddress, ',', '.'), 1));


-- 5d. Verify
SELECT TOP 100 OwnerAddress, OwnerSplitAddress, OwnerSplitCity, OwnerSplitState
FROM PortfolioProject.dbo.NashvilleHousing;


/*
================================================================================
  STEP 6 – STANDARDIZE SoldAsVacant (Y/N → Yes/No)
  Issue   : Field contains four variants: 'Yes', 'No', 'Y', 'N'
================================================================================
*/

-- 6a. Audit current distribution
SELECT
    SoldAsVacant,
    COUNT(*) AS RecordCount
FROM PortfolioProject.dbo.NashvilleHousing
GROUP BY SoldAsVacant
ORDER BY RecordCount DESC;


-- 6b. Preview the normalised values
SELECT
    SoldAsVacant,
    CASE
        WHEN SoldAsVacant = 'Y' THEN 'Yes'
        WHEN SoldAsVacant = 'N' THEN 'No'
        ELSE SoldAsVacant           -- leaves 'Yes' and 'No' untouched
    END AS SoldAsVacant_Cleaned
FROM PortfolioProject.dbo.NashvilleHousing
WHERE SoldAsVacant IN ('Y', 'N');   -- only show rows that will change


-- 6c. Apply the update
UPDATE PortfolioProject.dbo.NashvilleHousing
SET SoldAsVacant =
    CASE
        WHEN SoldAsVacant = 'Y' THEN 'Yes'
        WHEN SoldAsVacant = 'N' THEN 'No'
        ELSE SoldAsVacant
    END;


-- 6d. Confirm: should show only 'Yes' and 'No'
SELECT DISTINCT SoldAsVacant
FROM PortfolioProject.dbo.NashvilleHousing;


/*
================================================================================
  STEP 7 – REMOVE DUPLICATE RECORDS
  Logic   : A true duplicate shares the same ParcelID, PropertyAddress,
            SalePrice, SaleDate, and LegalReference.
            ROW_NUMBER() keeps the first UniqueID; all row_num > 1 are dupes.
  BEST PRACTICE : Always inspect duplicates in a SELECT before deleting.
================================================================================
*/

-- 7a. Audit: see all duplicate rows before deleting
WITH DuplicateCTE AS (
    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY
                ParcelID,
                PropertyAddress,
                SalePrice,
                SaleDate,
                LegalReference
            ORDER BY UniqueID
        ) AS RowNum
    FROM PortfolioProject.dbo.NashvilleHousing
)
SELECT *
FROM DuplicateCTE
WHERE RowNum > 1
ORDER BY ParcelID;


-- 7b. Count duplicates
WITH DuplicateCTE AS (
    SELECT
        ROW_NUMBER() OVER (
            PARTITION BY
                ParcelID,
                PropertyAddress,
                SalePrice,
                SaleDate,
                LegalReference
            ORDER BY UniqueID
        ) AS RowNum
    FROM PortfolioProject.dbo.NashvilleHousing
)
SELECT COUNT(*) AS DuplicateRowsToDelete
FROM DuplicateCTE
WHERE RowNum > 1;


-- 7c. Delete duplicates
WITH DuplicateCTE AS (
    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY
                ParcelID,
                PropertyAddress,
                SalePrice,
                SaleDate,
                LegalReference
            ORDER BY UniqueID
        ) AS RowNum
    FROM PortfolioProject.dbo.NashvilleHousing
)
DELETE FROM DuplicateCTE
WHERE RowNum > 1;


/*
================================================================================
  STEP 8 – TRIM & STANDARDIZE FREE-TEXT FIELDS
  Issue   : Leading/trailing whitespace and inconsistent casing in text columns
            causes incorrect GROUP BY counts and broken JOINs.
================================================================================
*/

-- 8a. Preview trimmed values
SELECT
    OwnerName,
    LTRIM(RTRIM(OwnerName))   AS OwnerName_Trimmed,
    LandUse,
    UPPER(LTRIM(RTRIM(LandUse))) AS LandUse_Standardized
FROM PortfolioProject.dbo.NashvilleHousing
WHERE OwnerName <> LTRIM(RTRIM(OwnerName))
   OR LandUse   <> LTRIM(RTRIM(LandUse));


-- 8b. Apply trimming
UPDATE PortfolioProject.dbo.NashvilleHousing
SET
    OwnerName = LTRIM(RTRIM(OwnerName)),
    LandUse   = UPPER(LTRIM(RTRIM(LandUse)));


/*
================================================================================
  STEP 9 – FLAG & INSPECT OUTLIERS
  Purpose : Surface data quality issues before analysis.
            Never silently delete outlier rows — flag them for stakeholder review.
================================================================================
*/

-- 9a. Unrealistic sale prices
SELECT *
FROM PortfolioProject.dbo.NashvilleHousing
WHERE SalePrice <= 0
   OR SalePrice > 10000000
ORDER BY SalePrice DESC;


-- 9b. Future or very old sale dates
SELECT *
FROM PortfolioProject.dbo.NashvilleHousing
WHERE SaleDateConverted > GETDATE()
   OR SaleDateConverted < '1900-01-01';


-- 9c. Logical value check: TotalValue should equal LandValue + BuildingValue
SELECT
    UniqueID,
    LandValue,
    BuildingValue,
    TotalValue,
    (LandValue + BuildingValue)         AS Calculated_Total,
    (TotalValue - (LandValue + BuildingValue)) AS Discrepancy
FROM PortfolioProject.dbo.NashvilleHousing
WHERE TotalValue <> (LandValue + BuildingValue)
  AND LandValue IS NOT NULL
  AND BuildingValue IS NOT NULL
  AND TotalValue IS NOT NULL
ORDER BY ABS(TotalValue - (LandValue + BuildingValue)) DESC;


-- 9d. Summary statistics for numeric columns
SELECT
    MIN(SalePrice)     AS MinSalePrice,
    MAX(SalePrice)     AS MaxSalePrice,
    AVG(SalePrice)     AS AvgSalePrice,
    MIN(YearBuilt)     AS MinYearBuilt,
    MAX(YearBuilt)     AS MaxYearBuilt,
    MIN(Acreage)       AS MinAcreage,
    MAX(Acreage)       AS MaxAcreage
FROM PortfolioProject.dbo.NashvilleHousing;


/*
================================================================================
  STEP 10 – DROP REDUNDANT / RAW COLUMNS
  Rationale : We retain the split columns and drop the originals that have
              been fully replaced. SaleDate is replaced by SaleDateConverted.
  CAUTION   : Only run after all transformations above are verified.
              Document dropped columns for lineage tracking.
================================================================================
*/

-- Columns being dropped and reason:
--  OwnerAddress    → replaced by OwnerSplitAddress, OwnerSplitCity, OwnerSplitState
--  PropertyAddress → replaced by PropertySplitAddress, PropertySplitCity
--  TaxDistrict     → not needed for planned analysis
--  SaleDate        → replaced by SaleDateConverted (clean DATE type)

ALTER TABLE PortfolioProject.dbo.NashvilleHousing
    DROP COLUMN
        OwnerAddress,
        PropertyAddress,
        TaxDistrict,
        SaleDate;


-- Final verification: confirm clean schema
SELECT *
FROM PortfolioProject.dbo.NashvilleHousing;


/*
================================================================================
  APPENDIX – QUICK-REFERENCE QUERY LIBRARY
  We can use these queries for ongoing data quality checks post-cleaning.
================================================================================
*/

-- A. Distinct land use categories
SELECT LandUse, COUNT(*) AS Count
FROM PortfolioProject.dbo.NashvilleHousing
GROUP BY LandUse
ORDER BY Count DESC;

-- B. Sales by year
SELECT
    YEAR(SaleDateConverted) AS SaleYear,
    COUNT(*)                AS TotalSales,
    AVG(SalePrice)          AS AvgSalePrice,
    MIN(SalePrice)          AS MinSalePrice,
    MAX(SalePrice)          AS MaxSalePrice
FROM PortfolioProject.dbo.NashvilleHousing
GROUP BY YEAR(SaleDateConverted)
ORDER BY SaleYear;

-- C. Top 10 most expensive sales
SELECT TOP 10
    UniqueID,
    PropertySplitAddress,
    PropertySplitCity,
    SaleDateConverted,
    SalePrice,
    YearBuilt,
    Bedrooms,
    FullBath
FROM PortfolioProject.dbo.NashvilleHousing
ORDER BY SalePrice DESC;

-- D. Vacancy rate
SELECT
    SoldAsVacant,
    COUNT(*)                                  AS Count,
    CAST(COUNT(*) * 100.0 /
         SUM(COUNT(*)) OVER ()   AS DECIMAL(5,2)) AS Percentage
FROM PortfolioProject.dbo.NashvilleHousing
GROUP BY SoldAsVacant;
