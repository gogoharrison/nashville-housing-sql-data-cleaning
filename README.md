# Nashville Housing — SQL Data Cleaning Project

![SQL Server](https://img.shields.io/badge/SQL%20Server-SSMS-blue?logo=microsoftsqlserver&logoColor=white)
![Status](https://img.shields.io/badge/Status-Completed-brightgreen)
![Domain](https://img.shields.io/badge/Domain-Real%20Estate-orange)
![Type](https://img.shields.io/badge/Type-Data%20Cleaning-lightgrey)

---

## Table of Contents

1. [Project Overview](#project-overview)
2. [Business Problem & Objectives](#business-problem--objectives)
3. [Dataset Description](#dataset-description)
4. [Methodology & Analytical Approach](#methodology--analytical-approach)
5. [Key Findings](#key-findings)
6. [Tools & Technologies](#tools--technologies)
7. [Business Recommendations](#business-recommendations)
8. [Limitations & Future Work](#limitations--future-work)
9. [How to Use](#how-to-use)

---

## Project Overview

This project demonstrates a **professional-grade SQL data cleaning pipeline** applied to a real-world Nashville, Tennessee housing dataset. Raw transactional real estate data rarely arrives in an analysis-ready state — it contains duplicate records, inconsistently formatted fields, NULL values, and columns that carry mixed concerns. This project addresses all of those issues systematically using **SQL Server Management Studio (SSMS)**, producing a clean, structured, and reliable dataset suitable for downstream analysis, reporting, or dashboard integration.

The work follows an industry-standard data preparation workflow and is written to the quality standard expected in production analytics environments.

---

## Business Problem & Objectives

### Problem Statement
Real estate datasets sourced from transactional systems frequently suffer from data quality issues that undermine the reliability of any analysis built on top of them. Specifically, the Nashville Housing dataset presented the following challenges:

- Property address fields stored as a single unstructured string, preventing city-level analysis
- Sale dates stored as `DATETIME` with no consistent formatting, complicating time-series work
- NULL property addresses caused by incomplete data entry at the point of transaction
- Duplicate transaction records inflating sale counts and distorting price metrics
- Categorical fields (`SoldAsVacant`) using inconsistent shorthand (`Y`/`N` vs `Yes`/`No`)
- Owner address stored as a single field, preventing state- or city-level owner analysis
- Free-text fields with leading/trailing whitespace breaking aggregations and joins

### Objectives
- Resolve all identifiable data quality issues using SQL best practices
- Enrich the dataset by decomposing composite address fields into structured components
- Standardise categorical and date fields for consistent querying
- Remove duplicate records while preserving data integrity
- Produce a clean, well-documented SQL script suitable for version control and reproducibility

---

## Dataset Description

| Attribute | Detail |
|---|---|
| **Source** | Nashville, TN public property transaction records |
| **Format** | Microsoft Excel (`.xlsx`), imported via SSMS Import Wizard |
| **Destination** | `PortfolioProject.dbo.NashvilleHousing` (SQL Server) |

### Original Columns

| Column | Type | Description |
|---|---|---|
| `UniqueID` | INT | Primary key — unique row identifier |
| `ParcelID` | NVARCHAR | Land parcel identifier (shared across same-property sales) |
| `LandUse` | NVARCHAR | Zoning/use classification (e.g., SINGLE FAMILY, VACANT) |
| `PropertyAddress` | NVARCHAR | Full property address as a single string |
| `SaleDate` | DATETIME | Date of sale (raw DATETIME format) |
| `SalePrice` | INT | Transaction sale price in USD |
| `LegalReference` | NVARCHAR | Legal deed/instrument reference number |
| `SoldAsVacant` | NVARCHAR | Whether property was sold vacant (Y/N/Yes/No) |
| `OwnerName` | NVARCHAR | Registered owner name at time of sale |
| `OwnerAddress` | NVARCHAR | Full owner mailing address as a single string |
| `Acreage` | FLOAT | Property lot size in acres |
| `TaxDistrict` | NVARCHAR | Tax authority district |
| `LandValue` | INT | Assessed value of the land |
| `BuildingValue` | INT | Assessed value of the structure |
| `TotalValue` | INT | Total assessed property value |
| `YearBuilt` | INT | Year the structure was built |
| `Bedrooms` | INT | Number of bedrooms |
| `FullBath` | INT | Number of full bathrooms |
| `HalfBath` | INT | Number of half bathrooms |

---

## Methodology & Analytical Approach

The cleaning process followed a structured, ten-step workflow. Each step included a **preview query** before any data modification, ensuring changes were audited and validated throughout.

### Step-by-Step Workflow

```
Step 1  →  Exploratory Data Inspection       (row counts, NULL audit, distributions)
Step 2  →  Standardize Date Format           (DATETIME → DATE)
Step 3  →  Populate NULL Property Addresses  (self-JOIN on ParcelID)
Step 4  →  Split PropertyAddress             (Street Address + City)
Step 5  →  Split OwnerAddress               (Street Address + City + State)
Step 6  →  Standardize SoldAsVacant         (Y/N → Yes/No)
Step 7  →  Remove Duplicate Records         (ROW_NUMBER() + CTE)
Step 8  →  Trim & Standardize Text Fields   (LTRIM/RTRIM + UPPER)
Step 9  →  Outlier Inspection               (price, date, and value logic checks)
Step 10 →  Drop Redundant Columns           (raw/replaced columns removed)
```

### Key SQL Techniques Demonstrated

| Technique | Applied In |
|---|---|
| `CONVERT()` / `DATE` casting | Step 2 — Date standardisation |
| Self-`JOIN` with `ISNULL()` | Step 3 — NULL address imputation |
| `SUBSTRING()` + `CHARINDEX()` | Step 4 — PropertyAddress splitting |
| `PARSENAME()` + `REPLACE()` | Step 5 — OwnerAddress splitting |
| `CASE` expression | Step 6 — Categorical standardisation |
| `ROW_NUMBER()` + `PARTITION BY` in CTE | Step 7 — Duplicate removal |
| `LTRIM()` / `RTRIM()` / `UPPER()` | Step 8 — Text normalisation |
| Aggregated `CASE` for NULL counting | Step 1 — Null audit |
| `ALTER TABLE` / `DROP COLUMN` | Step 10 — Schema cleanup |

---

## Key Findings

The exploratory and cleaning steps surfaced the following data quality issues in the raw dataset:

- **NULL Property Addresses** were successfully imputed using a self-join on `ParcelID`, restoring address data for affected rows without introducing assumptions
- **Four distinct values** existed in `SoldAsVacant` (`Y`, `N`, `Yes`, `No`) — normalised to two (`Yes`, `No`)
- **Duplicate transactions** were identified using a composite key of `ParcelID`, `PropertyAddress`, `SalePrice`, `SaleDate`, and `LegalReference` and removed while preserving the earliest `UniqueID`
- **`PARSENAME()` returned leading whitespace** in split address components — corrected with `LTRIM()`, a defect not present in the original script
- **`PropertyAddress` split query** contained a duplicate column alias (`Address` used twice) — corrected to `PropertyStreetAddress` and `PropertyCity`
- **`TotalValue` discrepancies** were flagged where `LandValue + BuildingValue ≠ TotalValue`, surfacing potential data entry errors for stakeholder review
- **`SaleDate`** stored as `DATETIME` was safely converted via a new `SaleDateConverted DATE` column, preserving the raw value for audit purposes

---

## Tools & Technologies

| Tool | Purpose |
|---|---|
| **SQL Server Management Studio (SSMS)** | Query development, execution, and schema management |
| **Microsoft SQL Server** | Database engine hosting `PortfolioProject` |
| **Microsoft Excel** | Source data format; imported via SSMS Import Wizard |
| **T-SQL** | Query language for all data transformation logic |
| **GitHub** | Version control and portfolio publishing |

---

## Business Recommendations

While this project is scoped to data preparation, the cleaned dataset enables the following analytical directions with direct business value:

1. **City-Level Price Benchmarking** — Now that `PropertySplitCity` is a structured field, average sale prices can be compared across Nashville neighbourhoods to identify undervalued or overperforming areas for investment targeting.

2. **Vacancy Trend Analysis** — With `SoldAsVacant` normalised, analysts can reliably segment vacant vs. occupied sales over time, informing land acquisition or redevelopment strategies.

3. **Owner Portfolio Mapping** — `OwnerSplitState` enables identification of out-of-state investors, a key signal in housing affordability and market speculation research.

4. **Value Assessment Integrity Review** — Rows where `TotalValue ≠ LandValue + BuildingValue` should be reviewed by the assessment office; inaccurate valuations affect tax revenue calculations.

5. **Time-Series Sales Analysis** — The clean `SaleDateConverted` column supports reliable year-over-year and quarter-over-quarter sales volume and pricing trend analysis.

---

## Limitations & Future Work

### Current Limitations

- **No source system validation** — It was not possible to verify imputed `PropertyAddress` values against an external authoritative source (e.g., county assessor records)
- **Outliers retained** — Rows with unusual sale prices or `TotalValue` discrepancies were flagged but not removed, as doing so requires domain expert sign-off
- **`OwnerName` not deduplicated** — Owner names may contain spelling variations referring to the same entity; entity resolution was out of scope
- **No referential integrity enforcement** — The dataset was cleaned in isolation; no foreign key constraints or domain validation rules were applied

### Future Work

- [ ] Connect the cleaned dataset to a **Power BI or Tableau dashboard** for visual analysis
- [ ] Apply **window functions** to calculate rolling average sale prices by city and year
- [ ] Perform **owner entity resolution** using fuzzy string matching to consolidate ownership records
- [ ] Enrich the dataset with **external data** (census demographics, school district ratings, crime indices) for predictive modelling
- [ ] Build a **stored procedure** to automate the cleaning pipeline for future data refreshes

---

## How to Use

### Prerequisites
- Microsoft SQL Server (any recent edition)
- SQL Server Management Studio (SSMS)
- The raw `Nashville Housing Data for Data Cleaning.xlsx` source file

### Setup Instructions

1. **Create the database**
   ```sql
   CREATE DATABASE PortfolioProject;
   ```

2. **Import the Excel file**
   - In SSMS: right-click `PortfolioProject` → **Tasks → Import Data**
   - Source: Microsoft Excel → select the `.xlsx` file → check *First row has column names*
   - Destination: SQL Server Native Client → `PortfolioProject`
   - Accept defaults and finish the wizard

3. **Run the cleaning script**
   - Open `NashvilleHousing_DataCleaning.sql` in SSMS
   - Execute each step sequentially, reviewing preview queries before each `UPDATE` or `DELETE`

4. **Verify the output**
   ```sql
   SELECT * FROM PortfolioProject.dbo.NashvilleHousing;
   ```

---

## Project Structure

```
nashville-housing-sql-data-cleaning/
│
├── NashvilleHousing_DataCleaning.sql   # Full cleaning script (10 steps + appendix)
├── README.md                           # Project documentation (this file)
└── Nashville Housing Data.xlsx         # Raw source data
```

---

*All SQL is written in T-SQL dialect targeting Microsoft SQL Server.*
