# Methodology

How the raw data becomes the numbers in Westside STR Explorer, and how to
read them responsibly.

![Data pipeline](../app/www/img/pipeline.svg)

## 1. Source data

| Item | Detail |
|---|---|
| Publisher | [Inside Airbnb](https://insideairbnb.com), an independent project that compiles public Airbnb listing data |
| File | Los Angeles *detailed listings* (`listings.csv.gz`, 90 columns) and `neighbourhoods.geojson` |
| Snapshot | Scraped September 14–15, 2026 |
| License | CC BY 4.0 |
| URL | `https://data.insideairbnb.com/united-states/ca/los-angeles/2026-09-14/data/listings.csv.gz` |

## 2. Study area

Seventeen neighborhoods, named exactly as in Inside Airbnb's
`neighborhood_cleansed` field:

* **Core (UCLA-adjacent):** Westwood, Brentwood, Sawtelle, Palms, Santa Monica.
* **Greater Westside:** Bel-Air, Beverly Hills, Century City, West Los
  Angeles, Rancho Park, Cheviot Hills, Beverlywood, Mar Vista, Culver City,
  Venice, Del Rey, Pacific Palisades.

The core five are the neighborhoods students and staff most often live in.
The ring of twelve gives context: coastal, hillside and commercial
neighborhoods with very different housing stock.

## 3. Cleaning pipeline (`data-raw/prepare_data.R`)

| Step | Action | Rows |
|---|---|---|
| 1 | Import the LA snapshot | 43,781 |
| 2 | Keep 32 analysis fields. Host names, photos and descriptions are dropped. | 43,781 |
| 3 | Keep the 17 study-area neighborhoods. The script stops if any is missing. | 6,557 |
| 4 | Parse price text (`"$1,250.00"` → 1250), bathrooms (numeric field, or parsed from text such as `"1.5 shared baths"`), dates and t/f flags | 6,557 |
| 5 | Drop rows missing any core field (ID, coordinates, room type, guests, price, availability, host ID, host listing count). Most of these are listings with no published price. | 5,313 |
| 6 | Drop impossible values (price ≤ 0, guests ≤ 0) and duplicate IDs | 5,313 |
| 7 | Trim prices below the 1st percentile ($52) and above the 99th percentile ($4,702.48) | **5,207** |
| 8 | Add derived fields (§4) | 5,207 |

Missing review scores, bedrooms and similar non-core fields are kept as `NA`,
so listings without reviews still appear. Listing and host IDs are read as
text so their 18–19 digits are not rounded.

## 4. Derived fields

| Field | Definition |
|---|---|
| `dist_ucla_km` | Haversine great-circle distance from the listing to central UCLA (34.0689, −118.4452), Earth radius 6,371 km |
| `walk_min`, `bike_min` | `dist × 1.3 ÷ speed × 60`, with speed 5 km/h walking and 15 km/h cycling. The 1.3 detour factor approximates street distance from straight-line distance. |
| `distance_band` | Under 1, 1–3, 3–5, 5–10, over 10 km |
| `region` | Core or Greater Westside |
| `price_per_guest` | `price ÷ accommodates` |
| `stay_type` | 30+ nights if `minimum_nights ≥ 30`, otherwise under 30 nights |
| `host_type` | From `calculated_host_listings_count`: 1, 2–5, 6–20, 21+ |
| `license_status` | Registration number shown / Exempt / Pending / None shown, parsed from the `license` text |
| `bath_shared` | `TRUE` when the bathroom text contains "shared" |

## 5. Analysis methods

### 5.1 Descriptive statistics
Medians are the default summary because nightly prices are strongly
right-skewed (mean $386 vs. median $261). Shares are simple proportions of
the filtered listings.

### 5.2 Correlation
`cor.test()` with Pearson (linear, sensitive to outliers) and Spearman (rank,
robust) between price and distance.

### 5.3 Group comparisons
Kruskal-Wallis rank-sum tests (`kruskal.test()`) of price across room types
and across neighborhoods. These are non-parametric, so they need no
normality assumption.

### 5.4 Price regression (Prices page)

```
log(price) ~ accommodates + dist_ucla_km + room_type + neighborhood
```

Fitted with OLS on the filtered data (n ≥ 20). The reference levels are
*Entire home/apt* and *Westwood*. Coefficients β on the log scale are shown as
`exp(β) − 1`, the approximate % change in price. A dollar-scale model is
available as an alternative. Factors with one remaining level after filtering
are dropped.

### 5.5 Estimator model (Estimator page)

```
log(price) ~ room_type + neighborhood + min(guests, 12) + min(bedrooms, 6)
             + min(bathrooms, 5) + bath_shared + dist_ucla_km + monthly
```

Fitted once at startup on the 5,200 listings with bedroom and bathroom data
(R² ≈ 0.70). `monthly` is `minimum_nights ≥ 30`. It matters because monthly
listings advertise much lower nightly rates. Size variables are capped to
limit leverage from very large properties. The 80% prediction interval from
`predict(..., interval = "prediction")` is back-transformed with `exp()`, so
the point estimate is a geometric-mean (roughly median) estimate.

### 5.6 Host concentration
For the filtered listings, count listings per `host_id`, sort the counts,
and plot the Lorenz curve. The Gini coefficient is
`G = 2 Σ i·xᵢ / (n Σ xᵢ) − (n + 1)/n` over the sorted counts `xᵢ`.

### 5.7 Finder score

```
score = 100 × (w_p · price_rank + w_d · proximity + w_r · rating_score) / (w_p + w_d + w_r)
price_rank   = 1 − (rank of price_per_guest within room type − 1) / (n − 1)
proximity    = max(0, 1 − dist_ucla_km / 15)
rating_score = max(0, (rating − 3.5) / 1.5)   (unrated → 0.5)
```

### 5.8 Housing-market indicators
* **Year-round whole-home rental:** `room_type == "Entire home/apt"` and `availability_365 ≥ 180`.
* **Commercial operator:** `calculated_host_listings_count > 20`.
* **Registration rate:** among City of LA neighborhoods and listings with
  `minimum_nights < 30`, the share showing a registration number. Santa
  Monica, Beverly Hills and Culver City are separate cities with their own
  rules and are excluded.

## 6. Limitations and how to read the numbers

1. **One snapshot.** Prices and availability are seasonal. September (start
   of the academic year) may differ from June (graduation).
2. **Advertised, not paid, prices.** Cleaning fees, taxes and discounts are
   not included.
3. **Availability is not occupancy.** A calendar can be open because nobody
   booked it or closed because the host blocked it.
4. **Location jitter.** Airbnb shifts coordinates by up to about 150 m, so
   individual points (and short distances) are approximate.
5. **Estimates.** Occupancy and revenue are Inside Airbnb model outputs.
6. **Platform coverage.** Airbnb only; Vrbo, Furnished Finder, sublets and
   direct rentals are absent.
7. **Registration field.** "None shown" is not evidence of a violation.
   Monthly rentals, hotels and some other categories are exempt, and hosts may
   simply omit the number.
8. **Associations, not causes.** Distance effects mix proximity with
   neighborhood character (beach access, hillside homes, zoning).
9. **Trimming.** Removing the top and bottom 1% stabilizes charts, but the
   remaining maximum ($4,702) is still far above the median. Use log scales
   and medians.

## 7. Reproducing the results

```bash
# from the project root
Rscript data-raw/prepare_data.R   # rebuilds app/data/ (downloads the raw file if absent)
Rscript tests/run_tests.R         # checks the data contract and helpers
```

`app/data/metadata.json` records the row counts and trim limits from the most
recent run.
