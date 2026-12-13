# Data Dictionary

`app/data/listings_clean.csv` has one row per listing: **5,207 rows × 40 columns**.
Produced by `data-raw/prepare_data.R`. See [METHODOLOGY.md](METHODOLOGY.md) for
how each field is derived.

**Source** key: **IA** = Inside Airbnb field (renamed or type-converted only);
**IA-est** = Inside Airbnb modeled estimate; **D** = derived in this project.

## Listing

| Field | Type | Source | Description | Example |
|---|---|---|---|---|
| `id` | text (digits) | IA | Airbnb listing ID, stored as text to keep all digits | `765865135561926917` |
| `listing_url` | text (URL) | IA | Public Airbnb page | `https://www.airbnb.com/rooms/…` |
| `name` | text | IA | Listing title written by the host | `Ensuite Room in Serene Setting` |
| `property_type` | category | IA | Host-chosen property type | `Private room in home` |
| `room_type` | category | IA | `Entire home/apt`, `Private room`, `Hotel room`, `Shared room` | `Private room` |
| `accommodates` | integer | IA | Maximum guests | `2` |
| `bedrooms` | number | IA | Bedrooms (NA if not stated; 0 = studio) | `1` |
| `beds` | number | IA | Beds | `1` |
| `bathrooms` | number | IA / D | Bathrooms; parsed from text when the numeric field is empty | `1.5` |
| `bath_shared` | logical | D | Bathroom described as shared | `FALSE` |
| `instant_bookable` | logical | IA | Bookable without host approval | `TRUE` |

## Location

| Field | Type | Source | Description | Example |
|---|---|---|---|---|
| `neighborhood` | category | IA | One of the 17 study neighborhoods (`neighborhood_cleansed`) | `Westwood` |
| `region` | category | D | `Core (UCLA-adjacent)` or `Greater Westside` | `Core (UCLA-adjacent)` |
| `latitude`, `longitude` | number (°) | IA | Approximate location (Airbnb jitters up to ~150 m) | `34.0635`, `-118.4455` |
| `dist_ucla_km` | number (km) | D | Haversine distance to central UCLA | `0.621` |
| `distance_band` | category | D | `Under 1 km`, `1-3 km`, `3-5 km`, `5-10 km`, `Over 10 km` | `Under 1 km` |
| `walk_min` | integer (min) | D | Rough walk time (5 km/h, ×1.3 detour) | `10` |
| `bike_min` | integer (min) | D | Rough bike time (15 km/h, ×1.3 detour) | `3` |

## Price and stay

| Field | Type | Source | Description | Example |
|---|---|---|---|---|
| `price` | number (USD) | IA | Advertised nightly price, `$` and commas removed | `145.00` |
| `price_per_guest` | number (USD) | D | `price / accommodates` | `72.50` |
| `minimum_nights` | integer | IA | Shortest stay accepted | `30` |
| `stay_type` | category | D | `Under 30 nights (short stay)` or `30+ nights (mid/long stay)` | `30+ nights (mid/long stay)` |
| `availability_30` | integer | IA | Nights open in the next 30 days | `27` |
| `availability_365` | integer | IA | Nights open in the next 365 days (not bookings) | `362` |
| `estimated_occupancy_l365d` | integer (nights) | IA-est | Modeled booked nights, past 12 months | `120` |
| `estimated_revenue_l365d` | number (USD) | IA-est | Modeled revenue, past 12 months | `17400` |

## Reviews

| Field | Type | Source | Description | Example |
|---|---|---|---|---|
| `number_of_reviews` | integer | IA | Total reviews | `48` |
| `number_of_reviews_ltm` | integer | IA | Reviews in the last 12 months | `12` |
| `reviews_per_month` | number | IA | Average reviews per month since the first review | `1.3` |
| `last_review` | date | IA | Most recent review date | `2026-08-30` |
| `review_scores_rating` | number (0–5) | IA | Overall rating; NA if no reviews | `4.91` |
| `review_scores_location` | number (0–5) | IA | Location sub-score | `4.95` |
| `review_scores_value` | number (0–5) | IA | Value sub-score | `4.80` |

## Host

| Field | Type | Source | Description | Example |
|---|---|---|---|---|
| `host_id` | text (digits) | IA | Airbnb host ID; shown in the app only as anonymised ranks | `386571163` |
| `host_since` | date | IA | Date the host joined | `2019-04-02` |
| `host_is_superhost` | logical | IA | Superhost badge at scrape time | `FALSE` |
| `calculated_host_listings_count` | integer | IA | Host's total LA listings | `2` |
| `host_type` | category | D | `Single listing`, `2-5 listings`, `6-20 listings`, `21+ listings` | `2-5 listings` |
| `license_status` | category | D | `Registration number shown`, `Exempt`, `Pending`, `None shown` | `Registration number shown` |

## Companion files

| File | Contents |
|---|---|
| `app/data/westside_neighborhoods.geojson` | 17 neighborhood polygons (WGS84) with `neighborhood` and `region` properties |
| `app/data/metadata.json` | Source URL, snapshot date, preparation date, row counts at each pipeline step, price trim limits, UCLA coordinates, neighborhood lists |

## Fields deliberately excluded

Host names, host photos and profile text, listing photos, free-text
descriptions, neighborhood overviews, amenities, and calendar or price-quote
internals. The analysis does not need them, and leaving them out limits the
personal information the app carries.
