# Analiza portfela kredytowego

**SQL Server · Python · Power BI**

Jakość danych, segmentacja portfela i porównanie dwóch modeli. Źródło: [Credit Risk Dataset — laotse, Kaggle](https://www.kaggle.com/datasets/laotse/credit-risk-dataset/data).

📄 [Raport portfolio](docs/Ryzyko_Kredytowe.pdf)

## Najważniejsze wyniki

- **32 416 kredytów**, w tym **7 089 defaultów (21,87%)**.
- Kredyty z relacją kwoty do dochodu **≥30%**: **13,16% rekordów** i **39,47% defaultów**.
- Random Forest wykrył **248 defaultów więcej** i wygenerował **207 fałszywych alarmów mniej** niż regresja logistyczna na tym samym teście.

## Dashboard Power BI

![Struktura portfela i defaulty według segmentów](docs/images/dashboard_portfela.webp)

![Porównanie modeli i interpretacja wyników](docs/images/dashboard_modeli.webp)

Odświeżając PBIX, wskaż CSV z **`powerbi/data/`**, zgodne z obecnym importerem. DAX pozostaje bez zmian. Zrzuty i PDF dokumentują pierwotny etap; aktualne reguły opisano poniżej.

## Kontrola jakości danych

- Widok SQL deduplikuje rekordy; pierwotna kontrola wykazała **165 identycznych kopii**. Python ponawia kontrolę duplikatów.
- Wiek **>100 lat** zastępowany jest `NULL`.
- Staż ujemny, **>86 lat** lub **>wiek−14** przy znanym wieku zastępowany jest `NULL`. **14 lat** to założenie kontroli jakości dotyczące rozpoczęcia pracy; 86 = 100−14. Gdy wieku brakuje, zachowujemy staż w zakresie 0–86.
- Braki liczbowe do modeli uzupełniają mediany treningowe. Skrajnych dochodów nie przycinano. Wiek `<20` i brak wieku mają osobne grupy w SQL.

[Reguły, agregacje i zapytania kontrolne](sql/01_data_quality_and_segmentation.sql). Reguły nie zmieniły wartości w dostarczonym eksporcie ani wyników modeli.

## Modele bazowe

Podział stratyfikowany **80/20**, `random_state=42`: 25 932 rekordy treningowe i 6 484 testowe. Imputację, skalowanie i one-hot encoding dopasowano wyłącznie na treningu.

| Miara | Regresja logistyczna | Random Forest |
|---|---:|---:|
| Recall defaultów | 56,35% | **73,84%** |
| Precision defaultów | 77,72% | **97,94%** |
| Accuracy | 86,92% | **93,94%** |
| ROC-AUC | 0,8725 | **0,9427** |
| Average Precision | 0,7347 | **0,9006** |

Oba modele są **baseline'ami bez strojenia**, z `class_weight=None`. Regresja: L2, `C=1`, `max_iter=1000`; las: 200 drzew. Domyślny próg około 0,5. Random Forest przeoczył **371 defaultów**.

## Pliki i odtwarzanie wyników

| Plik / folder | Rola i format |
|---|---|
| `sql/` | Kontrola typów, jeden widok czyszczący i segmentacja |
| `python/risk_analysis.py` | Czyszczenie, modele, wyniki i wykres; działa bez GUI |
| `data/credit_risk_clean.csv` | Główny zbiór: nagłówek, separator `,`, kropka dziesiętna |
| `data/model_results.csv` | Aktualne wyniki skryptu, ten sam standard CSV; miary 0–1 |
| `powerbi/data/` | Te same wartości w formacie PBIX: `;` i przecinek dziesiętny; kredyty bez nagłówka, wyniki z nagłówkiem |
| `docs/images/model_comparison.png` | Aktualny wykres generowany przez skrypt |
| `powerbi/`, `docs/` | PBIX, portfolio PDF i zrzuty dashboardów |

```bash
python -m pip install -r requirements.txt
python python/risk_analysis.py
```

Python 3.12. Nagłówki są odczytywane z CSV, ścieżki względem skryptu. Wszystkie wyniki są w repozytorium i odtwarzają się jednym uruchomieniem; nie ma osobnej kopii wyników w `docs/results/`.

## Wnioski biznesowe

- Udział defaultów rośnie z **11,59%** przy relacji kwoty do dochodu `<10%` do **65,57%** przy `≥30%`: ten segment warto objąć dodatkową analizą.
- Oceny **D–G** skupiają **42,21% defaultów** przy **15,08% rekordów**. Grupa G to tylko **64 kredyty**, więc jej wysoki odsetek wymaga ostrożnej interpretacji.
- Są to zależności w zbiorze, bez dowodu przyczynowości. Ocena i oprocentowanie mogą odzwierciedlać wcześniejszą ocenę kredytodawcy.

## Co dalej

- Sprawdzić stabilność wyników na innych podziałach danych.
- Dobrać próg decyzji na osobnej walidacji, uwzględniając koszty błędów.
- Potwierdzić dostępność oceny kredytowej i oprocentowania w chwili predykcji.
