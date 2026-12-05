# UPI Transaction Analysis | SQL, Python & Fraud Pattern Detection

## Project Overview

This project explores UPI transaction behaviour through SQL-based analytics, transaction monitoring and rule-based fraud pattern detection.

Using a synthetically generated dataset of 60,230 transactions across 2,000 users and 60 merchants, the project investigates payment trends, monthly active users, merchant performance and potentially suspicious transaction patterns.

The primary objective is to demonstrate how SQL and analytical techniques can be used to extract meaningful insights from digital payment data and identify unusual transaction behaviour.

**Note:** The dataset is synthetically generated for demonstration and analytical purposes. It does not contain actual customer or banking records.

## Objectives

- Analyse UPI transaction patterns and payment activity.
- Measure monthly active users and transaction growth.
- Perform data quality checks to identify inconsistent records.
- Identify potentially suspicious high-value transaction bursts.
- Segment merchants based on transaction value.
- Analyse daily payment trends using cumulative and moving-average calculations.

## Technology Stack

| Technology | Application |
|---|---|
| SQL (DuckDB) | Data querying and analytical operations |
| Python | Data generation and analytical workflow |
| Pandas | Data manipulation and validation |
| NumPy | Synthetic transaction generation |
| Matplotlib | Data visualisation |
| Jupyter Notebook | Development and documentation |

## Dataset Description

The project uses a reproducible synthetic dataset generated using Python and NumPy.

| Dataset Component | Records |
|---|---:|
| Users | 2,000 |
| Merchants | 60 |
| UPI Transactions | 60,230 |

The transaction dataset includes:

- Transaction ID
- Sender ID
- Receiver ID
- Merchant ID
- Transaction amount
- Transaction timestamp
- Transaction status

The dataset covers January–December 2025.

It includes successful and failed transactions, merchant payments, person-to-person transfers, deliberately planted suspicious transaction bursts, legitimate high-value transfers and near-miss scenarios.

## Key Analytical Modules

### 1. Database Creation and Data Quality

- Created SQL tables for users, merchants and UPI transactions.
- Applied primary keys, data types and transaction-level constraints.
- Checked for orphan sender IDs, receiver IDs and merchant IDs.
- Validated that self-transactions were absent.

**Result:** All four implemented data-quality checks returned zero violations.

### 2. Monthly Active User Analysis

Analysed monthly active senders using SQL aggregation and Common Table Expressions (CTEs).

Techniques:
- COUNT(DISTINCT)
- DATE_TRUNC()
- CTEs
- LAG()
- Month-over-month growth calculations

**Key Finding:** December 2025 recorded 1,376 monthly active senders.

### 3. Suspicious Transaction Pattern Detection

Developed a rule-based transaction monitoring query to identify unusually frequent high-value transfers.

Detection criteria:
- Successful transactions.
- Individual transaction amount of at least ₹25,000.
- Three or more qualifying transactions within a rolling 10-minute window for the same sender.

SQL techniques:
- Window functions
- COUNT() OVER()
- SUM() OVER()
- PARTITION BY
- Time-based RANGE windows
- CTEs

**Validation Result:** The detection logic identified all 12 deliberately planted burst-pattern users, without flagging the 150 designed legitimate large-transfer cases or six near-miss users.

This is a controlled synthetic validation, not a measure of real-world fraud detection accuracy.

### 4. Merchant Segmentation

Segmented merchants into four performance tiers based on successful transaction value.

Techniques:
- NTILE()
- CASE statements
- CTEs
- Aggregations
- Window functions

**Key Finding:** The top merchant tier accounted for 45.8% of total merchant transaction value.

### 5. Transaction Trend Analysis

Analysed daily payment activity and cumulative transaction value.

Techniques:
- Daily aggregations
- Running totals
- Moving averages
- SUM() OVER()
- AVG() OVER()
- Window frame specifications

A seven-day moving average was used to examine short-term payment-value trends.

## Key Findings

| Metric | Result |
|---|---:|
| Total transactions | 60,230 |
| Users | 2,000 |
| Merchants | 60 |
| Successful transaction value | ₹4,46,02,032.80 |
| December monthly active senders | 1,376 |
| Flagged burst-pattern transactions | 44 |
| Planted burst-pattern users detected | 12 |
| Top merchant tier value share | 45.8% |

## SQL Concepts Demonstrated

- SELECT, WHERE and ORDER BY
- Aggregate functions
- GROUP BY
- Common Table Expressions (CTEs)
- Subqueries
- Window functions
- LAG()
- NTILE()
- ROW_NUMBER()
- CASE statements
- Date and time functions
- Rolling time windows
- Running totals and moving averages

## Project Structure

```text
UPI-Transaction-Analysis/
│
├── UPI_Transaction_Analysis.ipynb
│
└── README.md
```

## How to Run

1. Clone or download this repository.
2. Open the notebook in Jupyter Notebook or Google Colab.
3. Install the required dependencies:

```python
%pip install duckdb numpy pandas matplotlib
```

4. Execute the notebook cells sequentially.
5. The synthetic dataset and DuckDB tables will be generated within the notebook environment.

No external transaction dataset or database server is required.

## Limitations

- The dataset is synthetic and does not represent actual UPI transactions.
- Suspicious transaction detection is based on predefined heuristic rules.
- The detection thresholds are illustrative and are not validated banking or regulatory fraud criteria.
- The project does not implement machine learning-based fraud classification.
- Results should not be interpreted as actual financial-system performance.

## Conclusion

This project demonstrates the application of SQL and Python in digital payment analytics, transaction monitoring and merchant performance analysis.

It combines data generation, database querying, data quality validation, analytical SQL and visualisation to explore how structured transaction data can support business intelligence and preliminary risk-monitoring workflows.

---

**Author:** [Your Name]

**Domain:** Data Analytics | Business Intelligence | Financial Technology
