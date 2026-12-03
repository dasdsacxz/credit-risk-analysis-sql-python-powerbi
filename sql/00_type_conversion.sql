SELECT DISTINCT loan_int_rate
FROM credit_risk_dataset
WHERE TRY_CONVERT( 
	float,
	NULLIF(TRIM(loan_int_rate), '')
	)IS NULL; 

SELECT DISTINCT loan_percent_income 
FROM credit_risk_dataset
WHERE TRY_CONVERT (
	float,
	NULLIF(TRIM(loan_percent_income), '')
	)IS NULL;

SELECT DISTINCT person_emp_length
FROM credit_risk_dataset
WHERE TRY_CONVERT(
	float,
	NULLIF(TRIM(person_emp_length), '')
	) IS NULL;

ALTER TABLE dbo.credit_risk_dataset 
ALTER COLUMN loan_int_rate FLOAT NULL;

ALTER TABLE dbo.credit_risk_dataset
ALTER COLUMN loan_percent_income FLOAT NULL;

ALTER TABLE dbo.credit_risk_dataset
ALTER COLUMN person_emp_length FLOAT NULL;