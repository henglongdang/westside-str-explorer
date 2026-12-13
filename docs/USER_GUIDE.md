# User guide

How to get the most out of **Westside STR Explorer**. The same guide, in
shorter form, is built into the app under **About → How to use**.

- [1. Layout at a glance](#1-layout-at-a-glance)
- [2. Sidebar filters](#2-sidebar-filters)
- [3. Overview](#3-overview)
- [4. Map](#4-map)
- [5. Neighborhoods](#5-neighborhoods)
- [6. Prices](#6-prices)
- [7. Market & hosts](#7-market--hosts)
- [8. Estimator](#8-estimator)
- [9. Finder](#9-finder)
- [10. Data & methods, downloads](#10-data--methods-downloads)
- [11. Worked examples](#11-worked-examples)
- [12. Tips, troubleshooting and FAQ](#12-tips-troubleshooting-and-faq)
- [Glossary](#glossary)

---

## 1. Layout at a glance

```
┌───────────────────────────────────────────────────────────────────────────┐
│  Logo  Overview  Map  Neighborhoods  Prices  Market & hosts  Estimator   │
│        Finder                                                   About ▾   │
├──────────────┬────────────────────────────────────────────────────────────┤
│  FILTERS     │                                                            │
│  5,207 of    │                     Page content                           │
│  5,207       │       (cards: charts, maps, tables; hover the ⓘ icons)     │
│  Study area  │                                                            │
│  Neighbor-  │                                                            │
│  hoods       │                                                            │
│  Room type   │                                                            │
│  Price       │                                                            │
│  More ▾      │                                                            │
│  Reset       │                                                            │
├──────────────┴────────────────────────────────────────────────────────────┤
│  Footer: version, data source, copyright                                  │
└───────────────────────────────────────────────────────────────────────────┘
```

* **Navigation bar.** Each tab is one page. *About* is a menu with three
  sub-pages.
* **Filter sidebar.** Shared by the Overview, Map, Neighborhoods, Prices and
  Market & hosts pages. It collapses on the Estimator, Finder and About
  pages, which have their own inputs. Re-open it with the arrow at its top
  edge.
* **Cards.** Hover the ⓘ next to a card title for a definition. Hover a card
  and click the expand icon in its bottom-right corner to view it full screen.

## 2. Sidebar filters

| Control | What it does |
|---|---|
| **Listing counter** | How many listings pass every filter, out of 5,207. |
| **Study area** | *All 17 Westside neighborhoods* or *Core 5 around campus* (Westwood, Brentwood, Sawtelle, Palms, Santa Monica). Switching resets the neighborhood picker. |
| **Neighborhoods** | Add or remove individual neighborhoods. Click × on a chip to remove it; click in the box to add one back. |
| **Room type** | Entire home/apt, Private room, Hotel room, Shared room. |
| **Nightly price** | Drag either handle to set a price range. |
| **More filters** | Sleeps at least *n* guests; within *x* km of UCLA; minimum-stay type; minimum guest rating; include or exclude listings with no reviews; Superhosts only. |
| **Reset filters** | Restores every control to its default. |

Filters are applied a quarter-second after you stop adjusting them, so sliders
stay smooth.

## 3. Overview

* **Opening.** A one-sentence finding, a short introduction, buttons to the Map,
  Finder and this guide, and a dot map of every listing in your current selection.
* **Headline figures.** Listings, median nightly price, share of entire homes, share
  run by multi-listing hosts, median distance to UCLA, and share requiring a
  30+ night stay.
* **What stands out.** Five sentences written from your current filters:
  the busiest neighborhood, the priciest and cheapest neighborhoods, a near
  vs. far price comparison at 3 km, host concentration, and availability.
* **Charts.** Listings by neighborhood (stacked by room type), median price
  by distance band, and a bar chart of host size.

## 4. Map

![Map page](img/map.png)

**Map options** (the panel on the right of the map card):

| Option | Choices |
|---|---|
| Color listings by | Nightly price, room type, distance band, guest rating or host size |
| Display | **Points**: every listing. **Clusters**: grouped bubbles that split as you zoom. **Heatmap**: listing density. |
| Point size / Scale points by guests | Make points larger, or size them by guest capacity. |
| Zoom to filtered listings | Fits the map to whatever passes the sidebar filters. |

**On the map itself:**

* **Layer button** (top left): switch basemap (Light, Streets, Satellite,
  Dark) and toggle *Listings*, *Neighborhoods* (core outlined in dark blue),
  *Distance rings* and the *UCLA* marker.
* **Full-screen** and **reset view** buttons sit under the zoom controls.
* **Click a point** for a popup: title, price, room type and size, rating,
  minimum stay, availability, distance with walk and bike estimates, host size
  and Superhost status, and a link to the Airbnb listing.
* **In the current view** (the panel below the options) updates as you pan and
  zoom. It shows the listing count, median price and share of entire homes
  inside the visible map area.

![Heatmap mode](img/map_heatmap.png)

## 5. Neighborhoods

1. Pick a measure from **Map of ▾**. The choropleth and the **Ranking** chart
   update together. Measures: listings, median price, median price per guest,
   share of entire homes, share from multi-listing hosts, share with a 30+
   night minimum, median availability, median rating, median estimated revenue,
   and median distance.
2. Neighborhoods with fewer than 10 matching listings are drawn faded, as a
   warning that their figures are less reliable.
3. Below: room-type mix, box plots of price (log scale), availability and
   distance, and a **comparison table** with every measure. Click a header to
   sort, or type in the search box to filter.

## 6. Prices

* **Price distribution**: overlaid histograms by room type. The *Log scale*
  switch spreads out the long tail of expensive listings.
* **Price vs. guests**: one point per listing with an overall linear trend.
* **Price vs. distance**: points colored by region, with smoothed trend lines.
* **Regression**: a coefficient plot. Each dot is a factor's effect on price,
  holding the others constant; bars are 95% confidence intervals. Terracotta
  dots are statistically significant. Toggle between *Log price (% effects)*
  and *Price in dollars*.
* **Hypothesis tests**: Spearman and Pearson correlation of price with
  distance, and Kruskal-Wallis tests across room types and neighborhoods,
  each with a one-line verdict.
* **Plain-English summary**: typical price and spread, the per-guest and
  per-km effects, and how much of the variation the model explains.
* **Full R output**: expand the accordion at the bottom to see the raw
  `cor.test`, `kruskal.test` and `summary(lm)` output.

## 7. Market & hosts

![Market page](img/market.png)

These indicators show where short-term rentals are most likely to take homes
off the long-term market:

| Indicator | Reading it |
|---|---|
| Whole homes open 180+ days/yr | Entire units available at least half the year: a rough proxy for homes used mainly as rentals. |
| Listings from 21+ listing operators | Likely property managers rather than residents. |
| Host concentration (Gini) | 0 = every host has one listing; 1 = one host has them all. |
| Registration number shown | In City of LA neighborhoods only, the share of short-stay (<30 night) listings that display a Home-Sharing registration. Santa Monica, Beverly Hills and Culver City have their own rules and are excluded. |

The charts cover the Lorenz curve of listings per host, the 15 largest
operators (anonymized as *Host 1…15*), the minimum-stay mix, registration
status by neighborhood, estimated annual revenue by room type, and year-round
whole-home rentals by neighborhood.

## 8. Estimator

![Estimator page](img/estimator.png)

1. **Describe the place**: room type, nightly or monthly minimum stay, guests,
   bedrooms, bathrooms, and whether the bathroom is shared.
2. **Drop a pin**: click the mini-map inside any outlined neighborhood. The
   neighborhood, distance to UCLA and commute estimates update.
3. *(Optional)* Type an **asking price** to check it.

You get:

* **Estimated nightly price** with an **80% range**: about 8 in 10 comparable
  listings would fall in this band.
* **Comparable median**: the median price of the 15 nearest listings with the
  same room type and stay type and a similar size.
* **Asking price verdict**: *Below typical*, *Within range* or *Above
  typical*, with the percentage difference from the estimate.
* A histogram showing where the estimate and your asking price sit, and a
  table of the comparable listings with links.

## 9. Finder

![Finder page](img/finder.png)

Set a **budget**, **guests**, **room types**, a **commute limit** (15 or 30
minutes on foot or by bike, or anywhere), **length of stay**, a **minimum
rating**, and optional must-haves (instant book, private bathroom). Results
are ranked by a **score from 0 to 100**:

| Component | Default weight | How it is measured |
|---|---|---|
| Price | 0.5 | Rank of price per guest among matches of the same room type (cheaper = higher). |
| Proximity | 0.3 | Falls linearly from 1 at UCLA to 0 at 15 km. |
| Rating | 0.2 | 3.5 stars → 0, 5 stars → 1; unrated listings get 0.5. |

Move the **ranking weight** sliders to change what matters most. The weights
are normalized, so only their proportions count. Click a table row to fly the
map to that listing.

## 10. Data & methods, downloads

**About → Data & methods** shows the data pipeline illustration, the cleaning
steps with row counts, the definitions of every method, the limitations, and a
searchable **data dictionary**. Two buttons download:

* **Filtered data (CSV)**: the listings that pass your current sidebar
  filters, with every column.
* **Dictionary (CSV)**: field names, types, sources and descriptions.

## 11. Worked examples

**"I'm a visiting researcher and need a place for 3 weeks, walkable to
campus, under $200 a night."**
Finder → budget 200, guests 1, room types Entire home + Private room, commute
*30 min walk*, length of stay *A few nights*, rating 4.5. Raise the
*Proximity* weight to 0.6.

**"Is $320 a night fair for a 1-bed, 1-bath apartment in Sawtelle?"**
Estimator → Entire home/apt, Nightly, 2 guests, 1 bed, 1 bath, pin in
Sawtelle, asking price 320. Read the verdict and look at the comparables.

**"Which campus-adjacent neighborhood has the most commercial hosting?"**
Sidebar → Study area *Core 5*. Neighborhoods → Map of *Share from
multi-listing hosts*. Then Market & hosts for the top operators.

**"Do monthly rentals cluster closer to campus?"**
Map → color by *Distance band*. Sidebar → More filters → Minimum stay: tick
only *30+ nights*. Compare the In-the-current-view numbers with *Under 30
nights* selected instead.

## 12. Tips, troubleshooting and FAQ

* **Charts are interactive.** Drag to zoom, double-click to reset, click a
  legend entry to hide it, and double-click a legend entry to isolate it.
* **"No listings match the current filters."** Widen the price range, add
  neighborhoods, or press *Reset filters*.
* **The map looks gray.** Tiles are still loading or blocked by your network.
  Try another basemap from the layer button.
* **The app went idle.** The hosted app sleeps after a period of inactivity.
  Reload the page to wake it.
* **Why is Westwood the cheapest neighborhood by median?** Westwood has many
  private rooms and 30+ night rentals aimed at students, and both advertise
  low nightly rates. Filter to *Entire home/apt* and *Under 30 nights* for a
  like-for-like comparison.
* **Are these real booking prices?** No. They are advertised nightly rates on
  the scrape date, without cleaning fees or taxes.

## Glossary

| Term | Meaning |
|---|---|
| STR | Short-term rental, usually a stay under 30 nights. |
| Core neighborhoods | Westwood, Brentwood, Sawtelle, Palms, Santa Monica. |
| Greater Westside | Bel-Air, Beverly Hills, Century City, West Los Angeles, Rancho Park, Cheviot Hills, Beverlywood, Mar Vista, Culver City, Venice, Del Rey, Pacific Palisades. |
| Availability | Nights open on the host's calendar, not nights booked. |
| Multi-listing host | A host with two or more listings in Los Angeles. |
| Haversine distance | Straight-line distance over the Earth's surface. |
| Prediction interval | The range expected to contain a stated share (here 80%) of comparable listings' prices. |
| Gini coefficient | A 0–1 measure of how unevenly listings are spread across hosts. |
| Kruskal-Wallis test | A rank-based test of whether several groups share the same typical value. |
