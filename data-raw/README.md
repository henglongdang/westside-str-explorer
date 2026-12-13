# data-raw/

Raw inputs and the script that turns them into the app's data.

| File | What it is |
|---|---|
| `listings.csv.gz` | Inside Airbnb "detailed listings" for Los Angeles, snapshot 2026-09-14 (43,781 rows × 90 columns, CC BY 4.0) |
| `neighbourhoods.geojson` | Inside Airbnb neighborhood boundaries for LA County (270 polygons) |
| `prepare_data.R` | Cleaning pipeline that writes `app/data/` |

Rebuild the app data from the project root:

```bash
Rscript data-raw/prepare_data.R
```

If `listings.csv.gz` is missing, the script downloads it from Inside Airbnb.
Inside Airbnb may retire old snapshots from its public site, which is
why the compressed file is kept here.

Each step and its row count are documented in
[../docs/METHODOLOGY.md](../docs/METHODOLOGY.md).
