# Candy Logistics – gdzie dostawa zjada marżę?

Projekt portfolio (Python · SQL · PostgreSQL) na zbiorze **US Candy Distributor** z [Maven Analytics](https://mavenanalytics.io/data-playground).
🇬🇧 English version: [README.md](README.md) · Karta Projektu: [PL](docs/karta_projektu.md) / [EN](docs/project_charter.md)

## Wynik biznesowy w 30 sekund

- Firma **nie** traci na dalekich trasach – traci na **rozbitych wysyłkach**. Co trzecie zamówienie zawiera produkty
  z 2–4 fabryk i jedzie w kilku paczkach za jedną opłatą za dostawę: **ok. −3,2 tys. $ rocznie** na dostawie.
- Gdyby obie fabryki czekolady produkowały wszystkie pięć batonów, a każde zamówienie wyjeżdżało z bliższej, koszt wysyłki spadłby o **30%**,
  a zysk wzrósłby o **ok. 5,2 tys. $ rocznie (+23% zysku brutto)**. Marża po dostawie: **43,7% → 53,7%**.
- Pierwszy krok o niskim ryzyku: **region Pacyfiku obsługiwany w całości z fabryki w Arizonie** – ok. **1,7 tys. $ rocznie**, sama Kalifornia 1,1 tys. $.

*Kwoty w USD są poglądowe (publiczny cennik USPS bez rabatów, opłata za dostawę to założenie); wiarygodne są proporcje i kierunki.*

![Wynik na dostawie według kodu pocztowego klienta](images/delivery_result_map.png)

## Problem biznesowy

Każdy produkt powstaje w jednej, stałej fabryce (pięć fabryk, 15 produktów), a klienci zamawiają z całych Stanów.
W danych nie ma kosztów wysyłki, dlatego projekt wycenia każdą paczkę z cennika przewoźnika i pyta:

1. Jaka jest dziś marża po dostawie i gdzie firma dokłada do dostawy?
2. Które trasy fabryka → klient są najbardziej, a które najmniej efektywne?
3. Które linie produktowe mają najlepszą marżę – przed dostawą i po niej?
4. Czy opłaca się produkować całą czekoladę w jednej fabryce?
5. O ile wzrośnie marża, jeśli zamówienia będą wysyłane z bliższej fabryki?
6. Które opcje dają najwięcej zysku rocznie?

## Podejście

Każdy krok to odczyt z tabeli, grupowanie albo porównanie scenariuszy – bez modeli statystycznych. Całość dałoby się policzyć w Excelu.

| Etap | Co zrobiono | Notebook / plik |
|---|---|---|
| Przegląd i czyszczenie danych | Daty wysyłki przesunięte o stałe 2 000 dni – poprawione; 200 pozycji z Kanady wykluczonych (brak współrzędnych); 9 994 pozycje, **5 009 zamówień**, lata 2021–2024 | `01`, `02` |
| Odległość i strefa | Odległość w linii prostej między kodem pocztowym klienta a fabryką (biblioteka `haversine`) → strefa USPS (przedziały mil); tabela odległości zapisana w `distances.csv` | `03` |
| Koszt wysyłki | Paczka = zamówienie × fabryka; waga 2 oz na sztukę + 0,5 lb opakowania, zaokrąglona w górę; **cena odczytana z cennika USPS Ground Advantage – Commercial (lipiec 2026): waga × strefa** | `03` |
| Opłata za dostawę i marża | Klient płaci stałą opłatę za zamówienie = dzisiejszy średni koszt wysyłki (14,05 $); marża po dostawie = zysk brutto + opłata − koszt przewoźnika | `03` |
| Scenariusze | Wysyłka z najbliższej dozwolonej fabryki. **obecny** (stała fabryka dla produktu), **realistyczny** (obie fabryki czekolady robią wszystkie batony, czekolada z bliższej), **optymalny** (najbliższa z pięciu – granica teoretyczna), **Plan B Arizona / Georgia** (cała czekolada w jednej fabryce) | `03`, `05` |
| Baza danych | Schemat PostgreSQL z kluczami głównymi i obcymi; cennik i strefy jako tabele; zapytania walidacyjne; widok analityczny (zamówienie × scenariusz) | `04`, `sql/` |
| Analiza zysku | Straty na dostawie, marże linii produktowych, efektywność tras, porównanie wariantów Planu B, opcje w $ rocznie | `05`, `sql/03_analysis.sql` |

Każdy wniosek w notebookach ma **sanity check** – próbę obalenia go danymi lub zdrowym rozsądkiem.
Dodatkowo oszczędność liczymy osobno dla każdego roku: w scenariuszu realistycznym wynosi 29–30% w każdym roku 2021–2024.

## Najważniejsze wnioski

**Q1 – Gdzie firma traci.** Na rozbitych wysyłkach: zamówienia z 2+ paczkami tracą na dostawie ok. 3,2 tys. $ rocznie
(marża po dostawie 38,5% / 31,5% wobec 49,5% przy jednej paczce). Sama odległość rzadko sprawia, że dostawa jest nierentowna:
wśród zamówień jednopaczkowych dostawa zarabia na każdej odległości (marża 55% poniżej 500 mil → 45% powyżej 2 000 mil).
Małe zamówienia nie są problemem – ich marża po dostawie (43–45%) jest taka sama jak dużych.

**Dlaczego liczba paczek waży więcej niż odległość?** Odczyt z cennika: paczka 1 lb kosztuje 7,61 $ w strefie 1 i 10,67 $ w strefie 8.
Przejazd przez cały kraj dodaje ok. 3 $, a każda dodatkowa paczka co najmniej 7,61 $.

**Q2 – Trasy.** Najbardziej efektywne trasy obsługują klientów blisko właściwej fabryki (Arizona → CO, AZ, CA, OR; Georgia → VA): do przewoźnika trafia 38–43% sprzedaży.
Najmniej efektywne biegną z wybrzeża na wybrzeże (Georgia → CA, WA; Arizona → IL, FL, NJ): 59–63%. Najdroższa trasa to
**Georgia → Kalifornia (1,8 tys. $ rocznie)**, choć druga fabryka czekolady stoi w sąsiedniej Arizonie. **48% wszystkich mil jest zbędnych.**

**Q3 – Linie produktowe.** Czekolada daje 93% sprzedaży i 96% zysku po dostawie. Najsłabsze po dostawie są oba batony z Georgii
(Milk Chocolate 40,4%, Triple Dazzle Caramel 43,3% wobec 45–48% dla batonów z Arizony). Kazookles ma 7,7% marży brutto i jest na minusie po dostawie – to problem cenowy.

**Q4 – Cała czekolada w jednej fabryce (Plan B).** Zmniejsza liczbę paczek tak samo jak scenariusz realistyczny (−23%), ale klienci z drugiego wybrzeża dostają dłuższe trasy.
**Georgia: +4,0 tys. $ rocznie (+17%), produkcja +136%. Arizona: +3,3 tys. $ rocznie (+14%), produkcja +74%.**
Georgia oszczędza więcej, bo większość klientów mieszka na wschodzie; Arizona wygrywa tylko w regionie Pacyfiku. W obu wariantach druga fabryka czekolady zostaje bez produkcji.

**Q5–Q6 – Opcje według zysku rocznie (cennik USPS):**

| Opcja | Zysk rocznie | % zysku brutto | Wymaga |
|---|---|---|---|
| **Realistyczny:** obie fabryki czekolady robią wszystkie batony, wysyłka z bliższej | **+5 233 $** | **+23%** | rozszerzenia asortymentu w obu fabrykach (Georgia +45% wolumenu) |
| Plan B Georgia: cała czekolada w Georgii | +3 968 $ | +17% | +136% produkcji w Georgii |
| Plan B Arizona: cała czekolada w Arizonie | +3 307 $ | +14% | +74% produkcji w Arizonie |
| Pilotaż: region Pacyfiku z Arizony | +1 698 $ | +7% | zmiany w jednym regionie |
| Optymalny: najbliższa z pięciu fabryk (granica teoretyczna) | +6 226 $ | +27% | każda fabryka robi wszystko |

Scenariusz realistyczny daje 84% granicy teoretycznej. Każda opcja zmniejsza liczbę paczek o ok. 23% – główna wartość to wysyłka zamówienia w jednej paczce.

## Rekomendacje

1. **Produkować wszystkie pięć batonów w obu fabrykach czekolady i wysyłać każde zamówienie z bliższej** (scenariusz realistyczny):
   +5,2 tys. $ rocznie, +23% zysku brutto, marża po dostawie 43,7% → 53,7%. To rozszerzenie asortymentu istniejących linii, a nie budowa nowych.
2. **Zacząć od pilotażu na Zachodzie:** fabryka w Arizonie produkuje też dwa batony z Georgii dla klientów z regionu Pacyfiku (ok. 1,7 tys. $ rocznie, jedna trzecia potencjału).
3. **Plan B, jeśli obie fabryki nie mogą rozszerzyć asortymentu: cała czekolada w jednej fabryce.** Georgia daje więcej (+4,0 tys. $), ale wymaga +136% produkcji;
   Arizona mniej (+3,3 tys. $), przy +74% produkcji. Wybór zależy od mocy produkcyjnych.
4. **Przed wdrożeniem sprawdzić moce produkcyjne i koszty zmian** – oszczędności trzeba z nimi zestawić (brak tych danych w zbiorze).
5. **Przejrzeć cenę Kazookles** (7,7% marży brutto) i Wonka Gum.
6. **Nie zmieniać opłaty za dostawę dla małych zamówień** – są rentowne; problemem jest liczba paczek, a nie wielkość zamówienia.

## Rejestr problemów

| # | Problem | Dowód w danych | Proponowane rozwiązanie | Wpływ |
|---|---|---|---|---|
| 1 | Rozbite wysyłki | 1/3 zamówień jedzie w 2–4 paczkach za jedną opłatą; ok. −3,2 tys. $ rocznie na dostawie | Obie fabryki czekolady robią wszystkie batony (realistyczny) | +5,2 tys. $ rocznie |
| 2 | Trasy z wybrzeża na wybrzeże | 48% mil jest zbędnych; Georgia → Kalifornia kosztuje 1,8 tys. $ rocznie | Region Pacyfiku obsługiwany z Arizony (pilotaż) | ok. +1,7 tys. $ rocznie |
| 3 | Klienci dopłacają do siebie nawzajem | 35% zamówień kosztuje w wysyłce więcej niż opłata | W dużej mierze rozwiązuje to #1 (spadek do 5%); opłata strefowa jako opcja sprawiedliwości (neutralna dla zysku) | – |
| 4 | Produkty o niskiej marży | Kazookles: 7,7% marży brutto, minus po dostawie | Przegląd ceny | niewielki |
| 5 | Nieznane moce produkcyjne | Realistyczny: Georgia +45% wolumenu; Plan B: +74% (Arizona) lub +136% (Georgia) | Weryfikacja mocy przed wdrożeniem | kontrola ryzyka |
| 6 | Ekspres jedzie daleko | Zamówienia Same Day jadą średnio ok. 1 200 mil w linii prostej, tak jak Standard | Przegląd oferty ekspresowej; osobna wycena ekspresu | nie wyceniono |
| 7 | Centra logistyczne (huby) | Cała firma wysyła ok. 2 700 lb rocznie wobec ok. 40 000 lb w jednej pełnej ciężarówce | Przy obecnej skali bez sensu; wrócić do tematu przy wielokrotnym wzroście wolumenu | – |
| 8 | Dane: `order_id` ≠ zamówienie | `order_id` = zamówienie + kod produktu; 5 009 prawdziwych zamówień, a nie 8 389 | Paczka = zamówienie × fabryka | bez poprawki oszczędności były zaniżone (7–12% zamiast ok. 30%) |
| 9 | Dane: błędne założenie biznesowe | „Firma płaci całą wysyłkę” – większość paczek wychodziła stratna | Model z opłatą klienta za dostawę | realistyczny model |
| 10 | Metoda: model zbyt złożony | Wcześniejsza wersja: wzór ceny z regresji, dystanse drogowe z API, algorytm zachłanny | Cena prosto z cennika, odległość w linii prostej, warianty porównane wprost | wyniki zmieniły się o 1–2 pp; znaleziony lepszy wariant Planu B (Georgia) |

## Ograniczenia

- Ceny z publicznego cennika USPS (stawki bazowe, bez rabatów i dopłat); jeden przewoźnik.
- Strefę wyznaczamy z odległości w linii prostej; USPS liczy ją według kodów pocztowych nadania i odbioru – to przybliżenie.
- Paczki 6–7 lb (0,4%) wyceniamy regułą: stawka 5 lb + różnica 4→5 lb za każdy kolejny funt.
- Tryb wysyłki (Same Day, First Class) wyceniamy jak przesyłkę naziemną – kwoty są raczej ostrożne.
- Opłata klienta za dostawę to założenie – dane nie mówią, kto płaci za wysyłkę. Kwoty oszczędności od niej nie zależą, procenty marży tak.
- Brak danych o mocach produkcyjnych, kosztach produkcji w poszczególnych fabrykach i kosztach zmian.
- Dane syntetyczne: każdy klient złożył dokładnie jedno zamówienie; dywizja Sugar to tylko 137 sztuk w cztery lata.
- Waga sztuki (2 oz) jest jednakowa dla wszystkich produktów.

## Struktura repozytorium

```
candy-logistics/
├── data/
│   ├── raw/                  oryginalne pliki CSV (Maven Analytics)
│   └── processed/            oczyszczone tabele, cennik i strefy USPS, odległości, dzisiejsze paczki, zamówienia × scenariusze
├── docs/                     Karta Projektu (PL / EN)
├── images/                   ERD, mapa dostaw
├── notebooks/
│   ├── 01_data_review.ipynb
│   ├── 02_data_cleaning.ipynb
│   ├── 03_cost_model.ipynb
│   ├── 04_load_database.ipynb
│   └── 05_profit_analysis.ipynb
├── sql/
│   ├── 01_create_tables.sql  schemat z kluczami głównymi i obcymi
│   ├── 02_validation.sql     kontrola danych po załadowaniu
│   └── 03_analysis.sql       widok analityczny i pytania biznesowe
└── requirements.txt          lista bibliotek do instalacji
```

![Schemat bazy danych](images/erd.png)

## Jak odtworzyć

1. Python 3 i biblioteki z pliku `requirements.txt`: `pip install -r requirements.txt`; PostgreSQL.
2. Plik `.env` (poza repozytorium) z `DB_USER`, `DB_PASSWORD`, `DB_HOST`, `DB_PORT`, `DB_NAME` – potrzebny dopiero w notebooku `04`.
3. Uruchomić notebooki `01`–`03` po kolei.
4. Utworzyć bazę skryptem `sql/01_create_tables.sql`, załadować ją notebookiem `04`, sprawdzić skryptem `sql/02_validation.sql`.
5. Uruchomić notebook `05` i `sql/03_analysis.sql`.

## Narzędzia

Python (pandas, NumPy, matplotlib, haversine, pyjanitor), PostgreSQL + pgAdmin, Git/GitHub, VS Code (Jupyter). Dashboard w Power BI – kolejny krok.

---
Autor: Mateusz ([MW-12](https://github.com/MW-12)) – kandydat na stanowisko Junior Data Analyst, z doświadczeniem w spedycji międzynarodowej (FTL/LTL).
