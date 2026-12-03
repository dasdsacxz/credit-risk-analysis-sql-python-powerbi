-- Kontrola jakosci i segmentacja portfela kredytowego (SQL Server).
-- Zrodlo: dbo.credit_risk_dataset po konwersji typow ze skryptu 00.

-- 1. Sumy kontrolne oraz braki przed czyszczeniem.
SELECT
    SUM(person_emp_length) AS employment_length_sum,
    SUM(loan_int_rate) AS interest_rate_sum,
    SUM(loan_percent_income) AS loan_income_ratio_sum
FROM dbo.credit_risk_dataset;

SELECT
    COUNT(*) AS row_count,
    COUNT(*) - COUNT(person_age) AS missing_age_count,
    COUNT(*) - COUNT(person_emp_length) AS missing_employment_count,
    COUNT(*) - COUNT(loan_int_rate) AS missing_interest_rate_count,
    COUNT(*) - COUNT(loan_percent_income) AS missing_loan_income_ratio_count
FROM dbo.credit_risk_dataset;

-- 2. Zakresy pomagaja wykryc niemozliwe lub wymagajace sprawdzenia wartosci.
SELECT
    MIN(person_age) AS min_age,
    MAX(person_age) AS max_age,
    MIN(person_emp_length) AS min_employment_length,
    MAX(person_emp_length) AS max_employment_length,
    MIN(person_income) AS min_income,
    MAX(person_income) AS max_income
FROM dbo.credit_risk_dataset;

-- Limit wieku 100 lat i rozpoczecie pracy od 14 lat to zalozenia projektu.
-- Ogolny limit stazu to 100-14=86 lat. Przy braku wieku zachowujemy staz 0-86.
-- Limit wzgledem konkretnego wieku sprawdzamy tylko, gdy wiek jest znany.
SELECT
    person_age,
    person_income,
    person_emp_length,
    loan_amnt,
    loan_status
FROM dbo.credit_risk_dataset
WHERE person_age > 100
   OR person_emp_length < 0
   OR person_emp_length > 100 - 14
   OR (
       person_age <= 100
       AND person_emp_length > person_age - 14
   )
ORDER BY person_age DESC, person_emp_length DESC;

-- 3. Identyczne kopie liczymy przed zamiana anomalii na NULL.
WITH unique_records AS (
    SELECT DISTINCT *
    FROM dbo.credit_risk_dataset
)
SELECT
    (SELECT COUNT(*) FROM dbo.credit_risk_dataset) AS source_row_count,
    COUNT(*) AS unique_row_count,
    (SELECT COUNT(*) FROM dbo.credit_risk_dataset) - COUNT(*) AS duplicate_count
FROM unique_records;
GO

-- 4. Jedna definicja widoku: deduplikacja oraz reguly wieku i stazu.
CREATE OR ALTER VIEW dbo.v_credit_risk_clean AS
WITH unique_records AS (
    SELECT DISTINCT *
    FROM dbo.credit_risk_dataset
),
validated_ages AS (
    SELECT
        CASE WHEN person_age > 100 THEN NULL ELSE person_age END AS person_age,
        person_income,
        person_home_ownership,
        person_emp_length,
        loan_intent,
        loan_grade,
        loan_amnt,
        loan_int_rate,
        loan_status,
        loan_percent_income,
        cb_person_default_on_file,
        cb_person_cred_hist_length
    FROM unique_records
)
SELECT
    person_age,
    person_income,
    person_home_ownership,
    CASE
        WHEN person_emp_length < 0 THEN NULL
        WHEN person_emp_length > 100 - 14 THEN NULL
        WHEN person_emp_length > person_age - 14 THEN NULL
        ELSE person_emp_length
    END AS person_emp_length,
    loan_intent,
    loan_grade,
    loan_amnt,
    loan_int_rate,
    loan_status,
    loan_percent_income,
    cb_person_default_on_file,
    cb_person_cred_hist_length
FROM validated_ages;
GO

-- 5. Kontrola liczebnosci i brakow po czyszczeniu.
SELECT
    COUNT(*) AS row_count,
    COUNT(*) - COUNT(person_age) AS missing_age_count,
    COUNT(*) - COUNT(person_emp_length) AS missing_employment_count,
    COUNT(*) - COUNT(loan_int_rate) AS missing_interest_rate_count
FROM dbo.v_credit_risk_clean;

-- 6. Udzial statusow w calym portfelu: jeden wiersz na loan_status.
WITH status_counts AS (
    SELECT
        loan_status,
        COUNT(*) AS loan_count
    FROM dbo.v_credit_risk_clean
    GROUP BY loan_status
)
SELECT
    loan_status,
    loan_count,
    ROUND(100.0 * loan_count / NULLIF(SUM(loan_count) OVER (), 0), 2) AS percentage
FROM status_counts
ORDER BY loan_status;

-- 7. Udzial statusow wewnatrz kazdej oceny kredytowej.
WITH grade_status_counts AS (
    SELECT
        loan_grade,
        loan_status,
        COUNT(*) AS loan_count
    FROM dbo.v_credit_risk_clean
    GROUP BY loan_grade, loan_status
)
SELECT
    loan_grade,
    loan_status,
    loan_count,
    ROUND(
        100.0 * loan_count
        / NULLIF(SUM(loan_count) OVER (PARTITION BY loan_grade), 0),
        2
    ) AS percentage
FROM grade_status_counts
ORDER BY loan_grade, loan_status;

-- 8. Relacja kwoty kredytu do dochodu: granice 10%, 20% i 30%.
-- NULL ma osobna kategorie i nie trafia do przedzialu co najmniej 30%.
WITH income_segments AS (
    SELECT
        loan_grade,
        loan_status,
        CASE
            WHEN loan_percent_income IS NULL THEN 'brak danych'
            WHEN loan_percent_income < 0.1 THEN '<10%'
            WHEN loan_percent_income < 0.2 THEN '10-<20%'
            WHEN loan_percent_income < 0.3 THEN '20-<30%'
            ELSE '>=30%'
        END AS income_ratio_group
    FROM dbo.v_credit_risk_clean
),
segment_status_counts AS (
    SELECT
        income_ratio_group,
        loan_grade,
        loan_status,
        COUNT(*) AS loan_count
    FROM income_segments
    GROUP BY income_ratio_group, loan_grade, loan_status
)
SELECT
    income_ratio_group,
    loan_grade,
    loan_status,
    loan_count,
    ROUND(
        100.0 * loan_count
        / NULLIF(SUM(loan_count) OVER (PARTITION BY income_ratio_group, loan_grade), 0),
        2
    ) AS percentage
FROM segment_status_counts
ORDER BY income_ratio_group, loan_grade, loan_status;

-- 9. Zakresy parametrow kredytu po czyszczeniu.
SELECT
    MIN(loan_amnt) AS min_loan_amount,
    MAX(loan_amnt) AS max_loan_amount,
    MIN(loan_int_rate) AS min_interest_rate,
    MAX(loan_int_rate) AS max_interest_rate,
    MIN(loan_percent_income) AS min_loan_income_ratio,
    MAX(loan_percent_income) AS max_loan_income_ratio
FROM dbo.v_credit_risk_clean;

-- 10. Grupy wieku obejmuja tez osoby ponizej 20 lat i brak danych.
WITH age_groups AS (
    SELECT
        CASE
            WHEN person_age IS NULL THEN 'brak danych'
            WHEN person_age < 20 THEN '<20'
            WHEN person_age < 30 THEN '20-29'
            WHEN person_age < 40 THEN '30-39'
            WHEN person_age < 50 THEN '40-49'
            ELSE '50+'
        END AS age_group
    FROM dbo.v_credit_risk_clean
)
SELECT
    age_group,
    COUNT(*) AS loan_count
FROM age_groups
GROUP BY age_group
ORDER BY age_group;

-- 11. Rekordy nieobjete standardowymi grupami wieku 20+.
SELECT *
FROM dbo.v_credit_risk_clean
WHERE person_age IS NULL OR person_age < 20;

-- 12. Eksport: zachowaj nazwy kolumn w naglowku, separator ',' i kropke dziesietna.
SELECT *
FROM dbo.v_credit_risk_clean;
