from pathlib import Path

import pandas as pd
from sklearn.model_selection import train_test_split
from sklearn.preprocessing import StandardScaler, OneHotEncoder
from sklearn.impute import SimpleImputer
from sklearn.pipeline import Pipeline
from sklearn.linear_model import LogisticRegression
from sklearn.ensemble import RandomForestClassifier
from sklearn.metrics import classification_report, confusion_matrix, accuracy_score, roc_auc_score, average_precision_score
import matplotlib.pyplot as plt
import numpy as np

ROOT = Path(__file__).resolve().parents[1]
RESULTS = ROOT / 'docs' / 'results'
IMAGES = ROOT / 'docs' / 'images'
RESULTS.mkdir(parents=True, exist_ok=True)
IMAGES.mkdir(parents=True, exist_ok=True)

df = pd.read_csv(ROOT / 'data' / 'credit_risk_clean.csv', sep=";", decimal = ',', header= None)
df.columns = ['person_age', 'person_income', 'person_home_ownership', 'person_emp_length', 'loan_intent', 'loan_grade', 'loan_amnt', 'loan_int_rate', 'loan_status', 'loan_percent_income', 'cb_person_default_on_file', 'cb_person_cred_hist_length']

print(df.head())
print(df.shape)
print(df.info())

y = df['loan_status']
x = df.drop(columns=['loan_status'])
print(x.shape)
print(y.shape)

x_train, x_test, y_train, y_test = train_test_split(x, y, test_size=0.2, random_state=42, stratify=y)

print(x_train.shape)
print(x_test.shape)
print(y_train.shape)
print(y_test.shape)


#x_train 
num_cols = x_train.select_dtypes(include=['number']).columns
cat_cols = x_train.select_dtypes(exclude=['number']).columns

print(num_cols)
print(cat_cols)

num_pipeline = Pipeline([
    ('imputer', SimpleImputer(strategy='median')),
    ('scaler', StandardScaler())
])

cat_encoder = OneHotEncoder(handle_unknown='ignore', sparse_output=False)

num_prepared = num_pipeline.fit_transform(x_train[num_cols])
cat_prepared = cat_encoder.fit_transform(x_train[cat_cols])

x_train_prepared = np.hstack((num_prepared, cat_prepared))
print(x_train_prepared.shape)
#x_test
num_prepared_test = num_pipeline.transform(x_test[num_cols])
cat_prepared_test = cat_encoder.transform(x_test[cat_cols])
x_test_prepared = np.hstack((num_prepared_test, cat_prepared_test))
print(x_test_prepared.shape)

model = LogisticRegression(max_iter=1000)
model.fit(x_train_prepared, y_train)
print("Model trained successfully.")

y_pred = model.predict(x_test_prepared)
confusion = confusion_matrix(y_test, y_pred)
print("Confusion Matrix:")
print(confusion)

recall_default = (confusion[1, 1] / (confusion[1, 0] + confusion[1, 1])) * 100
print(f"Recall for Default: {recall_default:.2f}%")

precision_default = (confusion[1, 1] / (confusion[0, 1] + confusion[1, 1])) * 100
print(f"Precision for Default: {precision_default:.2f}%")

accuracy = (sum(confusion.diagonal())
            / confusion.sum()) * 100
print(f"Accuracy: {accuracy:.2f}%")

print("Predicted probabilities for the test set:")
proba = model.predict_proba(x_test_prepared)
print(proba[:5])

roc_auc = roc_auc_score(y_test, proba[:, 1])
print(f"ROC AUC Score: {roc_auc:.4f}")

average_precision = average_precision_score(y_test, proba[:, 1])
print(f"average precision score: {average_precision:.4f}")

rf_model = RandomForestClassifier(n_estimators= 200, random_state=42)
rf_model.fit(x_train_prepared, y_train)

rf_pred = rf_model.predict(x_test_prepared)
rf_confusion = confusion_matrix(y_test, rf_pred)
print("Random Forest Confusion Matrix:")
print(rf_confusion)

recall_default_rf = (rf_confusion[1, 1] / (rf_confusion[1, 0] + rf_confusion[1, 1])) * 100
print(f"Random Forest Recall for Default: {recall_default_rf:.2f}%")

precision_default_rf = (rf_confusion[1, 1] / (rf_confusion[0, 1] + rf_confusion[1, 1])) * 100
print(f"Random Forest Precision for Default: {precision_default_rf:.2f}%")

accuracy_rf = (sum(rf_confusion.diagonal())
            / rf_confusion.sum()) * 100
print(f"Random Forest Accuracy: {accuracy_rf:.2f}%") 

rf_proba = rf_model.predict_proba(x_test_prepared)
print("Random Forest Predicted probabilities for the test set:")
print(rf_proba[:5])

auc_rf = roc_auc_score(y_test, rf_proba[:, 1])  
print(f"Random Forest ROC AUC Score: {auc_rf:.4f}")

average_precision_rf = average_precision_score(y_test, rf_proba[:, 1])
print(f"Random Forest Average Precision Score: {average_precision_rf:.4f}")

results = pd.DataFrame({
    'Model': ['Logistic Regression', 'Random Forest'],
    'Recall': [recall_default, recall_default_rf],
    'Precision': [precision_default, precision_default_rf],
    'Accuracy': [accuracy, accuracy_rf],
    'ROC AUC': [roc_auc, auc_rf],
    'Average Precision': [average_precision, average_precision_rf]
})

cols =[ 'Recall', 'Precision', 'Accuracy'] 
results[cols] = results[cols] / 100
print(results)
results.to_csv(RESULTS / 'model_results_reproduced.csv', index=False, sep=';', decimal=',', encoding='utf-8-sig')

ax = results.set_index('Model').T.plot(
    kind='bar', figsize=(10, 6), rot=0, ylim=(0, 1.05)
)
for bars in ax.containers:
    ax.bar_label(bars, fmt='%.4f', padding=3, fontsize=8)
plt.title('Porównanie modeli ryzyka kredytowego')
plt.ylabel('Wartość miary (0–1)')
plt.tight_layout()
plt.savefig(IMAGES / 'model_comparison.png', dpi=300, bbox_inches='tight')
plt.show()