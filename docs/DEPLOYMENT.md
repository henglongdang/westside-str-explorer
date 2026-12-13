# Deployment

The app is ready to publish on **shinyapps.io**. Everything is prepared except
linking your account, which needs your personal token and so is left for you
to do.

## Checklist

- [x] All packages install from CRAN (verified with `rsconnect::appDependencies("app")`).
- [x] The bundle is self-contained in `app/`: code, prepared data (about 2 MB) and assets.
- [x] Basemaps need no API keys.
- [x] `deploy/deploy.R` uploads only `app.R`, `R/`, `data/` and `www/`.
- [x] Account `westsidestr` linked.
- [x] Deployed: <https://westsidestr.shinyapps.io/westside-str-explorer/>

## 1. Install the deployment package (once)

```r
install.packages("rsconnect")
```

## 2. Link your shinyapps.io account (once per computer)

1. Sign in at <https://www.shinyapps.io>.
2. Click your name (top right), then **Tokens**, then **Show** next to a token
   (or **Add Token** if there is none).
3. Click **Show Secret**, then **Copy to clipboard**. You get a line like:

   ```r
   rsconnect::setAccountInfo(name   = "<your-account>",
                             token  = "<TOKEN>",
                             secret = "<SECRET>")
   ```

4. Paste it into the **R console** (not into a script file) and press Enter.

> **Keep the token private.** Don't save it in any project file, commit it to
> git, or paste it into chats. If it leaks, revoke it on the same Tokens page.
> `.gitignore` already excludes the `rsconnect/` folder that rsconnect creates.

## 3. Deploy

From the project root (open `westside-str-explorer.Rproj` in RStudio, or
`setwd()` to the folder that contains `app/`):

```r
source("deploy/deploy.R")
```

The first deployment takes a few minutes while shinyapps.io installs the
packages. When it finishes, the app opens at:

```
https://westsidestr.shinyapps.io/westside-str-explorer/
```

To use a different URL, change `APP_NAME` at the top of `deploy/deploy.R`. If
you have more than one linked account, set `ACCOUNT`.

Then replace the placeholder link in the *Live app* section of `README.md`.

## 4. Updating

Run `source("deploy/deploy.R")` again after any change. `forceUpdate = TRUE`
replaces the running version in place.

## 5. Recommended shinyapps.io settings

In the shinyapps.io dashboard → *Applications* → *westside-str-explorer* → *Settings*:

| Setting | Suggested value | Why |
|---|---|---|
| Instance size | Large (1 GB) if your plan allows, otherwise the default | `sf` and the plotly/leaflet widgets are memory-hungry on start-up |
| Instance idle timeout | 15 minutes | Fewer cold starts for visitors |
| Max worker processes | 1 | Data is loaded per process; one process per instance is efficient |
| Max connections per worker | 20–50 | Sessions share the loaded data |

## 6. Pinned packages

shinyapps.io compiles some packages from source on Ubuntu 22.04, which ships
GDAL 3.4. **terra 1.9 and later need a newer GDAL and fail to build there**
(`error: no matching function for call to 'GDALMDArray::AsClassicDataset'`).
The app never uses terra directly, but `leaflet` imports `raster`, which
imports `terra`. rsconnect deploys the version installed on your computer, so
keep **terra 1.8-93** installed locally:

```bash
curl -LO https://cran.r-project.org/src/contrib/Archive/terra/terra_1.8-93.tar.gz
R CMD INSTALL --no-test-load terra_1.8-93.tar.gz     # needs Rtools on Windows
```

`deploy/deploy.R` stops with this reminder if it finds terra ≥ 1.9. Avoid
`update.packages()` upgrading terra before a redeploy.

## 7. Troubleshooting

| Symptom | Fix |
|---|---|
| `No shinyapps.io account is linked` | Do step 2. |
| `Run this script from the project root` | `setwd()` to the folder containing `app/`, or open the `.Rproj`. |
| Build fails on `sf` | Retry. shinyapps.io provides GDAL/GEOS; transient mirror errors are common. Check the build log in the dashboard. |
| App shows "Disconnected from the server" | Open *Logs* in the dashboard. A memory limit usually means a larger instance is needed. |
| Map tiles gray | A network or ad blocker is blocking tile servers. Try another basemap from the layer button. |

## 7. Documentation site (GitHub Pages)

The documentation is published from the `docs/` folder of the `main` branch
of <https://github.com/henglongdang/westside-str-explorer> to
<https://henglongdang.github.io/westside-str-explorer/>. GitHub Pages
rebuilds it with Jekyll on every push to `main`, usually within a minute or
two.

| File | Role |
|---|---|
| `docs/_config.yml` | Site title, base URL, links to the app and repository, and the navigation list |
| `docs/_layouts/default.html` | Page template: header, navigation, footer, and the Mermaid loader for diagrams |
| `docs/assets/site.css` | Styles, using the same color and type tokens as the app |
| `docs/index.md` | Landing page |
| `docs/*.md` | One page per guide; `.md` links between them become `.html` links on the site |
| `docs/img/` | Screenshots, regenerated after visual changes |

### Keeping it current

1. Edit the Markdown in `docs/`. Link to other pages with their `.md` file
   names, as on GitHub; the site rewrites them.
2. To add a page, create `docs/NEW_PAGE.md` starting with a `# Title` line
   and add it to `nav` in `docs/_config.yml`.
3. After a release that changes the interface, retake the screenshots in
   `docs/img/` at 1440 px wide, bump `APP_VERSION` in `app/R/config.R`, and
   add a `CHANGELOG.md` entry.
4. Commit and push to `main`. Check the build under the repository's
   *Actions* tab (*pages build and deployment*).

Diagrams written as ```` ```mermaid ```` code blocks render both on GitHub and
on the site.
