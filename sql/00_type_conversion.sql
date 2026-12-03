-- Kontrola tekstowych wartosci przed konwersja typow (SQL Server).
-- Puste napisy i NULL sa traktowane jako braki; sprawdz pozostale nieudane konwersje.
SELECT DISTINCT loan_int_rate
FROM dbo.credit_risk_dataset
WHERE TRY_CONVERT(FLOAT, NULLIF(TRIM(loan_int_rate), '')) IS NULL;

SELECT DISTINCT loan_percent_income
FROM dbo.credit_risk_dataset
WHERE TRY_CONVERT(FLOAT, NULLIF(TRIM(loan_percent_income), '')) IS NULL;

SELECT DISTINCT person_emp_length
FROM dbo.credit_risk_dataset
WHERE TRY_CONVERT(FLOAT, NULLIF(TRIM(person_emp_length), '')) IS NULL;

-- Docelowe typy pozostaja FLOAT NULL; ten skrypt nie zmienia precyzji na DECIMAL.
ALTER TABLE dbo.credit_risk_dataset
ALTER COLUMN loan_int_rate FLOAT NULL;

ALTER TABLE dbo.credit_risk_dataset
ALTER COLUMN loan_percent_income FLOAT NULL;

ALTER TABLE dbo.credit_risk_dataset
ALTER COLUMN person_emp_length FLOAT NULL;
