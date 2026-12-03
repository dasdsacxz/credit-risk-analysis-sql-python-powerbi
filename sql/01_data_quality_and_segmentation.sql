SELECT SUM(person_emp_length) AS walidacja1,
SUM(loan_int_rate) AS walidacja2,
SUM(loan_percent_income) AS walidacja3 
FROM credit_risk_dataset
SELECT 
COUNT(*) AS liczba_wierszy,
COUNT(*) - COUNT(person_emp_length) AS braki_stazu,
COUNT(*) - COUNT(loan_int_rate) AS braki_oprocentowania,
COUNT(*) - COUNT(loan_percent_income) AS braki_udzialu_kredytu
FROM credit_risk_dataset

SELECT 
MIN(person_age) AS min_wiek,
MAX(person_age) AS max_wiek,
MIN(person_emp_length) AS min_staz,
MAX(person_emp_length) AS max_staz,
MIN(person_income) AS min_dochod,
MAX(person_income) AS max_dochod
FROM credit_risk_dataset
/* max_wiek = 144 niewiarygodny wynik w tym kontekscie 
	max_staz = 123 niewiarygodny wynik w tym kontekscie
	min_dochod-max_dochod DUZA rozbieznosc 4000-6000000
	*/
SELECT person_age,
person_income,
person_emp_length,
loan_amnt,
loan_status
FROM credit_risk_dataset
WHERE person_age > 100
OR person_emp_length > 100
ORDER BY person_age DESC, person_emp_length DESC 

/* wiek 144 albo 123;
staż 123 lata w wieku 22,21 lat 
*/

CREATE VIEW v_credit_risk_clean AS 
SELECT 
	CASE 
		WHEN person_age IN (123, 144) THEN NULL
		ELSE person_age
	END AS person_age,
	person_income,
	person_home_ownership,
	CASE
		WHEN person_emp_length > person_age THEN NULL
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
	FROM credit_risk_dataset
	GO

	SELECT 
COUNT(*) AS liczba_wierszy,
COUNT(*) - COUNT(person_emp_length) AS braki_stazu,
COUNT(*) - COUNT(person_age) AS brak_wieku
FROM v_credit_risk_clean;

WITH unikalne AS(
SELECT DISTINCT *
FROM credit_risk_dataset
)
SELECT 
	(SELECT COUNT(*) FROM credit_risk_dataset)
	AS wszystkie_wiersze,
COUNT(*) AS unikalnie_wiersze,
(SELECT COUNT(*) FROM credit_risk_dataset) - COUNT(*)
AS powtorzenia
FROM unikalne;
-- 165 powtórzeń, na potrzeby projektu usune identyczne kopie

CREATE OR ALTER VIEW v_credit_risk_clean AS 
WITH unikalne AS(
SELECT DISTINCT * 
FROM credit_risk_dataset)
SELECT 
	CASE 
		WHEN person_age IN (123, 144) THEN NULL
		ELSE person_age
	END AS person_age,
	person_income,
	person_home_ownership,
	CASE
		WHEN person_emp_length > person_age THEN NULL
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
	FROM unikalne;
	GO

	SELECT COUNT(*) AS liczba_wierszy 
	FROM v_credit_risk_clean

SELECT loan_status, COUNT(loan_status)
	FROM v_credit_risk_clean
	GROUP BY loan_status

	WITH lili AS(
	SELECT loan_status, COUNT(loan_status) AS liczba_kredytow
	FROM v_credit_risk_clean
	GROUP BY loan_status, loan_grade
	)
	SELECT loan_status, liczba_kredytow,
	ROUND(liczba_kredytow * 100.0 / SUM(liczba_kredytow) OVER(), 2) AS procent
	FROM lili;



	WITH lili AS(
	SELECT loan_grade, loan_status, COUNT(loan_status) AS liczba_kredytow 
	FROM v_credit_risk_clean 
	GROUP BY loan_grade, loan_status)

	SELECT loan_grade, loan_status, liczba_kredytow, 
	ROUND(liczba_kredytow * 100.0 / SUM(liczba_kredytow) OVER(PARTITION BY loan_grade), 2) AS procent
	FROM lili;

	WITH procenty AS(
	SELECT loan_status, loan_percent_income, loan_grade,
	CASE WHEN loan_percent_income <0.1 THEN 'niski'
	WHEN loan_percent_income <0.2 THEN 'sredni'
	WHEN loan_percent_income  <0.3 THEN 'wysoki'
	ELSE 'najwiekszy'
	END AS kategoria
	FROM v_credit_risk_clean)
	SELECT kategoria, loan_status, COUNT(*) AS kredyty, loan_grade,
	ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER(PARTITION BY kategoria, loan_grade), 2) AS procent
	FROM procenty
	GROUP BY kategoria, loan_status, loan_grade

SELECT MIN(loan_amnt) AS najmniejsza_kwota_kredytu,
	MAX(loan_amnt) AS najwieksza_kwota_kredytu,
	MIN(loan_int_rate) AS najmniejsze_oprocentowanie,
	MAX(loan_int_rate) AS najwieksze_oprocentowanie,
	MIN(loan_percent_income) AS	najmniejsza_relcacja_kredytu_do_dochodu,
	MAX(loan_percent_income) AS najwieksza_relacja_kredytu_do_dochodu
	FROM v_credit_risk_clean

	SELECT *
FROM dbo.v_credit_risk_clean;

	WITH grupawiekowa AS(
	SELECT 
		CASE WHEN person_age BETWEEN 20 AND 29 THEN '20-29'
		 WHEN person_age BETWEEN 30 AND 39 THEN '30-39'
		 WHEN person_age BETWEEN 40 AND 49 THEN '40-49'
		 WHEN person_age >= 50 THEN '50+'
	END AS grupa_wiekowa
	FROM v_credit_risk_clean)
SELECT grupa_wiekowa, COUNT(*) AS liczba_klientow
FROM grupawiekowa
GROUP BY grupa_wiekowa

SELECT *
FROM v_credit_risk_clean
WHERE person_age IS NULL
   OR person_age < 20
   OR (person_age > 29 AND person_age < 30)
   OR (person_age > 39 AND person_age < 40)
   OR (person_age > 49 AND person_age < 50);