"""Przygotowanie danych i porownanie dwoch bazowych modeli ryzyka kredytowego."""

from pathlib import Path

import matplotlib

matplotlib.use("Agg")  # Zapis wykresu bez okna GUI, takze w terminalu i CI.
import matplotlib.pyplot as plt
import numpy as np
import pandas as pd
from sklearn.ensemble import RandomForestClassifier
from sklearn.impute import SimpleImputer
from sklearn.linear_model import LogisticRegression
from sklearn.metrics import (
    accuracy_score,
    average_precision_score,
    confusion_matrix,
    precision_score,
    recall_score,
    roc_auc_score,
)
from sklearn.model_selection import train_test_split
from sklearn.pipeline import Pipeline
from sklearn.preprocessing import OneHotEncoder, StandardScaler

ROOT = Path(__file__).resolve().parents[1]
DATA_DIR = ROOT / "data"
IMAGE_DIR = ROOT / "docs" / "images"
POWERBI_DATA_DIR = ROOT / "powerbi" / "data"
MAX_AGE = 100
MIN_WORKING_AGE = 14  # Zalozenie kontroli jakosci, opisane w README.


def clean_data(frame):
    """Te same reguly deduplikacji, wieku i stazu co w widoku SQL."""
    frame = frame.drop_duplicates().copy()
    frame.loc[frame["person_age"] > MAX_AGE, "person_age"] = np.nan
    invalid_employment = (
        (frame["person_emp_length"] < 0)
        | (frame["person_emp_length"] > MAX_AGE - MIN_WORKING_AGE)
        | (frame["person_emp_length"] > frame["person_age"] - MIN_WORKING_AGE)
    )
    # Przy braku wieku porownanie z wiek-14 jest nieokreslone: zachowujemy staz
    # mieszczacy sie w ogolnym zakresie 0-86 lat, zamiast go zgadywac lub zerowac.
    frame.loc[invalid_employment, "person_emp_length"] = np.nan
    return frame


def main():
    IMAGE_DIR.mkdir(parents=True, exist_ok=True)
    POWERBI_DATA_DIR.mkdir(parents=True, exist_ok=True)

    # Glowne CSV maja naglowek, separator ',' i kropke dziesietna.
    frame = pd.read_csv(DATA_DIR / "credit_risk_clean.csv")
    if "loan_status" not in frame.columns:
        raise ValueError("CSV musi zawierac naglowek z kolumna loan_status.")
    frame = clean_data(frame)
    if frame["loan_status"].isna().any() or not frame["loan_status"].isin([0, 1]).all():
        raise ValueError("loan_status musi zawierac tylko 0 i 1, bez brakow.")
    frame.to_csv(DATA_DIR / "credit_risk_clean.csv", index=False)

    # Cel usuwamy z cech; oba modele korzystaja z tego samego podzialu 80/20.
    features = frame.drop(columns="loan_status")
    target = frame["loan_status"]
    x_train, x_test, y_train, y_test = train_test_split(
        features, target, test_size=0.2, random_state=42, stratify=target
    )
    numeric_columns = x_train.select_dtypes(include="number").columns
    categorical_columns = x_train.select_dtypes(exclude="number").columns

    # Mediany, skalowanie i kodowanie dopasowujemy tylko na treningu.
    numeric_pipeline = Pipeline([
        ("imputer", SimpleImputer(strategy="median")),
        ("scaler", StandardScaler()),
    ])
    category_encoder = OneHotEncoder(handle_unknown="ignore", sparse_output=False)
    train_prepared = np.hstack((
        numeric_pipeline.fit_transform(x_train[numeric_columns]),
        category_encoder.fit_transform(x_train[categorical_columns]),
    ))
    test_prepared = np.hstack((
        numeric_pipeline.transform(x_test[numeric_columns]),
        category_encoder.transform(x_test[categorical_columns]),
    ))

    # Te same baseline'y co w pierwotnym projekcie; bez strojenia i balansowania.
    models = {
        "Logistic Regression": LogisticRegression(max_iter=1000),
        "Random Forest": RandomForestClassifier(n_estimators=200, random_state=42),
    }
    rows = []
    for model_name, model in models.items():
        model.fit(train_prepared, y_train)
        predictions = model.predict(test_prepared)
        probabilities = model.predict_proba(test_prepared)[:, 1]
        print(f"\n{model_name} - macierz pomylek [TN FP; FN TP]:")
        print(confusion_matrix(y_test, predictions))
        rows.append({
            "Model": model_name,
            "Recall": recall_score(y_test, predictions, zero_division=0),
            "Precision": precision_score(y_test, predictions, zero_division=0),
            "Accuracy": accuracy_score(y_test, predictions),
            "ROC AUC": roc_auc_score(y_test, probabilities),
            "Average Precision": average_precision_score(y_test, probabilities),
        })

    results = pd.DataFrame(rows)
    results.to_csv(DATA_DIR / "model_results.csv", index=False)
    print(f"\nKredyty: {len(frame)}; defaulty: {int(target.sum())}")
    print(results.to_string(index=False))

    # Kopie zgodne z istniejacym importerem PBIX; te same wartosci, inny format.
    frame.to_csv(
        POWERBI_DATA_DIR / "credit_risk_clean.csv", index=False, header=False,
        sep=";", decimal=",", encoding="utf-8-sig", float_format="%.15g",
        lineterminator="\r\n", na_rep="NULL",
    )
    results.to_csv(
        POWERBI_DATA_DIR / "model_results.csv", index=False,
        sep=";", decimal=",", encoding="utf-8-sig",
    )

    axis = results.set_index("Model").T.plot(
        kind="bar", figsize=(10, 6), rot=0, ylim=(0, 1.05),
        color=["#3566A8", "#148467"],
    )
    for bars in axis.containers:
        axis.bar_label(bars, fmt="%.4f", padding=3, fontsize=8)
    axis.set_title("Porównanie modeli ryzyka kredytowego")
    axis.set_ylabel("Wartość miary (0–1)")
    plt.tight_layout()
    plt.savefig(IMAGE_DIR / "model_comparison.png", dpi=180, bbox_inches="tight")
    plt.close()


if __name__ == "__main__":
    main()
