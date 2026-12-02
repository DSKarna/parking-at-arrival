# Parking at arrival

An interactive SQL case study about when a parking app should help a driver find a backup. It uses real, historical Birmingham car park readings from the UCI Machine Learning Repository. The site has no frontend framework, account, server-side database, or build step.

## Open and deploy

1. Open `index.html` locally to explore the project. It works offline.
2. For GitHub Pages, create a repository and upload **the extracted contents of the ZIP**, so `index.html`, `.nojekyll`, and the folders sit at the repository root. Keep those folder names. If you use a file picker, make sure it includes `.nojekyll`.
3. In the repository, choose **Settings → Pages → Deploy from a branch**. Choose your branch, usually `main`, and **/(root)**. Save and open the address shown by GitHub Pages after it publishes. [GitHub's publishing instructions](https://docs.github.com/en/pages/getting-started-with-github-pages/configuring-a-publishing-source-for-your-github-pages-site)

## Explain the project from source to screen

| Step | File | What to say |
|---|---|---|
| Get the source | `data/dataset.csv` | The UCI download records the car park code, capacity, occupied spaces, and the time of each reading. It has 35,717 rows. Each row measures availability at the car park level. |
| Prepare the comparable observations | `analysis/01_prepare_views.sql` | A view is a saved query. These views keep the raw table intact, narrow the scope to the BHM-coded series, remove duplicates and implausible readings, and find the next comparable reading at the same car park. |
| Run the analysis | `analysis/02_analysis.sql` | In SQLite, run the four numbered queries. The decision query compares thresholds of 10, 20, and 30 free spaces and tests whether the next reading had five or fewer. |
| Export the result | `tools/export_results.py`, `assets/results.js` | The script runs the four queries against the SQLite database and writes the returned rows to a JavaScript file. Every number shown by the interactive comparison is from that export. |
| Make it interactive | `index.html`, `assets/style.css`, `assets/site.js` | HTML gives the page structure. CSS provides the visual layout and bars. JavaScript reads the active period and threshold, selects the matching precomputed row, then updates the chart and counts. |

For a demo, start on December’s 20-space rule. Switch from 20 to 30 and explain that the rule flagged seven more near-full readings but generated 104 more prompts. Switch back to 20, open **Compare the three thresholds** under **How the SQL works**, and point to the `CASE` expression that decides whether each row would show a prompt. Then give your product decision about an inline link.

For data-cleaning rationale, why five spaces and 20–40 minutes were chosen, limitations, and sample interview answers, see [the study notes](analysis/field_notes.md). Own one result before presenting. Run the final grouping exercise yourself and explain whether that would change where you pilot the rule.

## Reproduce the numbers

- Open `data/parking.sqlite` in a SQLite editor. The original records and prepared views are already present. Run `analysis/02_analysis.sql` one section at a time.
- To regenerate the website results after editing the analysis, run `python3 tools/export_results.py` from the repository. Python is only used when reproducing the artifacts.
- To rebuild the database from the original CSV, move the existing `data/parking.sqlite` aside, run `python3 tools/rebuild_database.py`, then run the export again.

## Data credit

Daniel Stolfi (2017), *Parking Birmingham*, UCI Machine Learning Repository, DOI [10.24432/C51K5Z](https://doi.org/10.24432/C51K5Z). UCI lists [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) and notes the original UK Open Government Licence. The CSV is unchanged. See the [source page](https://archive.ics.uci.edu/dataset/482/parking%2Bbirmingham).

## Typography

The local type files use Open Sans Condensed Bold and DejaVu Sans Mono. Their notices and licenses are in `assets/fonts`. Body copy uses Georgia or a system serif.
