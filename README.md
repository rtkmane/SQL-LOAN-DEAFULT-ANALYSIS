# SQL-LOAN-DEAFULT-ANALYSIS
Which borrower and loan characteristics predict default? An exploratory analysis of 32,581 consumer loans in SQLite, ending in a simple two-condition rule that sorts loans into High, Medium and Low risk tiers.

## Dataset

[Credit Risk Dataset](https://www.kaggle.com/datasets/laotse/credit-risk-dataset) (Kaggle, `credit_risk_dataset.csv`): 32,581 loans, 12 columns covering the borrower (age, income, home ownership, employment length, credit history length, prior default on file) and the loan (purpose, grade, amount, interest rate, loan as a share of income, and `loan_status`, where 1 = defaulted).

Tools: SQLite (DB Browser for SQLite). Every query is in [`queries.sql`](queries.sql).

## Cleaning

| Check | Result | What I did |
|---|---|---|
| Rows | 32,581 | |
| Age above 100 (max was 144) | 5 rows | Removed: data-entry errors |
| Employment length above 60 years (max was 123) | 2 rows | Removed: impossible for working-age borrowers |
| Blank employment length | 895 rows | Kept, converted to NULL |
| Blank interest rate | 3,116 rows | Kept, converted to NULL (see Q8) |
| **Clean rows** | **32,574** | 7 removed (0.02%) |

The cleaned data lives in a view (`clean`) that casts every column to a numeric type, turns blanks into NULL and gives the columns short names. A view keeps the raw table untouched, so the cleaning rules are visible and easy to change.

## Questions and results

Overall default rate: **21.8%** (Q1).

**Q2. Purpose:** debt consolidation 28.6%, medical 26.7%, home improvement 26.1%, personal 19.9%, education 17.2%, venture 14.8%.

**Q3. Income:**

| Income | Loans | Default % |
|---|---|---|
| Under 30k | 3,669 | 47.1 |
| 30k-60k | 14,010 | 25.8 |
| 60k-100k | 10,329 | 13.2 |
| 100k+ | 4,566 | 8.9 |

**Q4. Debt-to-income (loan as a share of income):**

| Loan / income | Loans | Default % |
|---|---|---|
| Under 10% | 8,948 | 11.5 |
| 10-20% | 12,527 | 14.7 |
| 20-30% | 6,815 | 20.9 |
| 30%+ | 4,284 | 65.5 |

**Q5. Grade:** default rate rises from 10.0% (A, avg rate 7.33%) to 59.0% (D, 15.36%) and 98.4% (G, 20.25%). Pricing follows risk, but the jump between C (20.7%) and D (59.0%) is much bigger than the rate difference (13.46% vs 15.36%).

**Q6. Home ownership:** rent 31.6%, other 30.8%, mortgage 12.6%, own 7.5%.

**Q7. Prior default on file:** Y 37.8% vs N 18.4%, about 2x.

**Q8. Missing interest rate:** 20.7% default when missing vs 21.9% when present. They are close, so keeping those rows doesn't bias the results.

**Q9. Risk tiers:**

| Tier | Rule | Loans | Default % |
|---|---|---|---|
| High | DTI ≥ 30% or prior default | 9,192 | 47.5 |
| Medium | DTI ≥ 20% or grade D-G | 6,820 | 23.9 |
| Low | everything else | 16,562 | 6.7 |

## Findings

1. **Debt-to-income is the strongest single driver.** Loans over 30% of income defaulted at 65.5%, versus 11.5% for loans under 10%: a 54-point gap.
2. **Income matters a lot.** Borrowers under $30k defaulted at 47.1%, more than 5x the 8.9% rate for those over $100k.
3. **Grade is priced, but not enough at the bottom.** Default rates jump from 20.7% at grade C to 59.0% at D, while the average interest rate rises only about 1.9 points.
4. **Renters default at about 4x the rate of owners** (31.6% vs 7.5%), and a prior default on file doubles the risk (37.8% vs 18.4%).
5. **A two-condition rule already separates risk well.** The High tier defaults at 47.5%, about 7x the Low tier's 6.7%, and the Low tier covers half of all loans.

## How to reproduce

1. Download `credit_risk_dataset.csv` from Kaggle.
2. In DB Browser for SQLite: New Database `loans.db` > File > Import > Table from CSV > name the table `loans`.
3. Run `queries.sql` in the Execute SQL tab.
