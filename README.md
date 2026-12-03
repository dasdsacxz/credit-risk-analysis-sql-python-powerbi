# Analiza portfela kredytowego

**SQL Server · Python · Power BI**

Analiza jakości danych, segmentacja portfela i porównanie dwóch modeli wykrywających defaulty. Źródło: [Credit Risk Dataset — laotse, Kaggle](https://www.kaggle.com/datasets/laotse/credit-risk-dataset/data).

📄 [Raport portfolio](docs/Ryzyko_Kredytowe.pdf)

## Najważniejsze wyniki

- **32 416 kredytów**, w tym **7 089 defaultów (21,87%)** po deduplikacji.
- Relacja kwoty kredytu do dochodu **≥30%**: **13,16% rekordów** i **39,47% defaultów**.
- Random Forest: **248 dodatkowo wykrytych defaultów** i **207 mniej fałszywych alarmów** niż regresja logistyczna na wspólnym teście.

## Dashboard Power BI

![Struktura portfela i defaulty według segmentów](docs/images/dashboard_portfela.webp)

![Porównanie modeli i interpretacja wyników](docs/images/dashboard_modeli.webp)

PBIX zawiera zapisany model i obie strony. Do odświeżenia ustaw lokalne ścieżki do CSV w `data/`. Zrzuty są dostępne bez Power BI.

## Modele bazowe

Podział stratyfikowany **80/20**, `random_state=42`: 25 932 rekordy treningowe i 6 484 testowe. Imputację medianą, skalowanie i one-hot encoding dopasowano wyłącznie na treningu.

| Miara | Regresja logistyczna | Random Forest |
|---|---:|---:|
| Recall defaultów | 56,35% | **73,84%** |
| Precision defaultów | 77,72% | **97,94%** |
| Accuracy | 86,92% | **93,94%** |
| ROC-AUC | 0,8725 | **0,9427** |
| Average Precision | 0,7347 | **0,9006** |

Oba modele są **baseline'ami bez strojenia**, z `class_weight=None`. Regresja: **L2, C=1, max_iter=1000**; las: **200 drzew**. Domyślny próg około 0,5. Random Forest przeoczył **371 defaultów**.

## Jakość danych i ograniczenia

SQL dokumentuje usunięcie **165 identycznych kopii**. Wiek **123/144** i staż większy niż wiek zastąpiono `NULL`. Mediany treningowe uzupełniają braki w modelach. Skrajnych dochodów nie przycinano. [Reguły czyszczenia](sql/01_data_quality_and_segmentation.sql).

Ocena i oprocentowanie mogą odzwierciedlać wcześniejszą ocenę kredytodawcy; ich dostępność zależy od momentu predykcji. Grupa G liczy tylko 64 rekordy. Zależności nie dowodzą przyczynowości.

## Struktura i uruchomienie

| Folder | Zawartość |
|---|---|
| `sql/` | Kontrola typów, jakości i segmentacja |
| `python/` | Przygotowanie danych i modele |
| `powerbi/` | Raport PBIX |
| `data/` | Oczyszczony eksport i oryginalne miary modeli |
| `docs/` | Portfolio PDF i podglądy dashboardów |

```bash
python -m pip install -r requirements.txt
python python/risk_analysis.py
```

Python 3.12. Skrypty używają ścieżek względem projektu. Nowe wyniki: `docs/results/`, wykresy: `docs/images/`.
