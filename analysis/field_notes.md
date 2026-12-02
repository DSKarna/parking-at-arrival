# Should a parking app show a backup option before a car park fills?

**Decision.** Test a quiet “See other parking” link on the results card when the last reported count is low. The historical results make a useful case for testing that option and give little support to predicting “almost full” or sending a push notification.

## Why this project exists

A person choosing where to park sees availability before they arrive. A count can change while they travel. The specific decision is whether a low count should prompt the app to make alternatives easier to find before the driver commits. Park+ publicly offers parking discovery and pre-booking, so this is a decision I would want to investigate for that product. The study uses published Birmingham readings as a demonstration of the method. [Park+ parking discovery and booking](https://parkplus.io/parking)

## Where the data came from

I used the original **Parking Birmingham** download from the UCI Machine Learning Repository. UCI attributes the data to Birmingham City Council car parks operated by NCP. The CSV records reported capacity, the number of occupied spaces, a source car park ID, and the reading’s timestamp. The original has **35,717 rows and 30 series**, from 4 October to 19 December 2016, mostly daytime readings roughly half an hour apart. One row is an observation of space counts at one site or source series. There are no driver, trip, or booking records.

The archive contains the original CSV without edits. The raw table in the SQLite file renames the columns for readability and stores the counts as integers. The views apply the analysis filters, so each decision is reversible and its effect can be audited. The included CSV has SHA-256 `f1e28b9c697769a1a05cd20148241b60b1a73fee4907611163efc6fd9d12770a`.

Source credit to Daniel Stolfi (2017), *Parking Birmingham*, UCI Machine Learning Repository, DOI 10.24432/C51K5Z. UCI lists CC BY 4.0 and notes the original UK Open Government Licence. [Dataset and official download](https://archive.ics.uci.edu/dataset/482/parking%2Bbirmingham) · [DOI](https://doi.org/10.24432/C51K5Z) · [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)

## How the analysis works

| Choice | Reason and consequence |
|---|---|
| Use the 17 source series starting with `BHM` | The download also includes labels such as “Shopping”. It provides no mapping that establishes whether those labels overlap with coded car parks. Using the coded subset makes the scope easy to audit. The study makes no citywide coverage claim. |
| Remove 151 exact duplicates, quarantine conflicts, exclude 373 out-of-range readings | Duplicate timestamps can double-count a point. The coded subset had no conflicting timestamps after exact deduplication. Counts outside zero to capacity were removed because keeping or capping them could turn suspect records into false evidence of near-capacity parking. |
| Pair each reading with the next valid reading at the same park, 20–40 minutes later | The data is reported roughly every 30 minutes, with irregular timestamps. This window allows some timing variation and avoids treating an overnight or long gap as the next half-hour. Requiring the same date and capacity keeps each comparison like-for-like. There were 17,873 comparable pairs. |
| Define “near-full” as at most 5 free spaces at the next reading | Five is a product working definition for near-capacity, useful even if a few bays are left. It is a proxy for a potentially frustrating arrival, and says nothing about the exact moment a car park filled. |
| Only test early prompts when the current count is above 5 | Sites already near capacity can already be identified from the current count. The question here is how often the app can signal before that condition appears. This leaves 17,544 eligible pairs. |
| Compare 10, 20, and 30 available spaces as candidate prompt thresholds | They are easy to explain and test. Each higher cutoff makes the link appear earlier and more frequently. Free-space counts are closer to a driver's question than percentage occupancy. The same threshold can behave differently at a 220-space and a 1,200-space park, so check results by site before applying it broadly. |
| Compare October–November with December | Testing on a later window shows whether results look similar as time moves forward. This is a retrospective comparison. Sixteen series contributed eligible pairs in the earlier period and 17 in December. |

## What the data shows

In October–November, there were 93 near-full outcomes across 13,483 eligible pairs. Going from a 10-space to a 20-space trigger flagged **22 more** of those outcomes and added **310 prompts**. Going from 20 to 30 flagged **7 more** and added **278 prompts**. I took 20 spaces as the candidate worth discussing with the product team because it picks up much of the additional coverage before the returns diminish. The costs involved are working assumptions and were not measured here.

In December, **47 of 4,061 eligible readings** became near-full at the next check. A prompt in this table means one snapshot meeting the rule, with no users or actual notifications involved.

| Show a prompt at this many free spaces or fewer | Prompts | Near-full outcomes flagged | Share of all 47 outcomes flagged | Share of prompts followed by a near-full reading |
|---|---:|---:|---:|---:|
| 10 | 49 | 13 | 27.7% | 26.5% |
| 20 | 142 | 25 | 53.2% | 17.6% |
| 30 | 246 | 32 | 68.1% | 13.0% |

**One row you can walk through.** At `BHMEURBRD01` on 1 December, the 10:25:43 update reported 455 occupied spaces out of 470, leaving 15 free. The 10:58:45 update reported zero free. The 20-space rule would have surfaced the link at the earlier reading. This is one checked example chosen after the analysis.

## What I would ship or test

Start with a quiet inline option for reliable sites, alongside a timestamped count. Example copy would be **“15 spaces last reported · See other parking.”** At the 20-space cutoff, 117 of 142 December flags were followed by a reading with more than five free spaces. That is too many for a predictive push alert in this study. Before testing, check how current the feed is, whether the reported count includes spaces a driver can actually use, and what counts as a practical nearby alternative. The CSV contains no coordinates to rank alternatives.

For a Park+ pilot, collect local, timestamped availability and session or arrival outcomes. Compare an inline link with the current experience. Measure successful parking or no-space arrivals where instrumented, and watch booking completion and how often the link appears. The Birmingham analysis establishes how to measure the rule. It cannot show local demand, actual trip duration, or the effect of the UI on drivers.

## Run it and make it your own

1. Open the included `parking.sqlite` in a SQLite editor. The database is already prepared.
2. Open `02_analysis.sql` and run its four numbered queries individually. They audit the source, count the baseline near-full outcomes, compare rules, and show the two source rows from the example.
3. Do the exercise at the end of `02_analysis.sql`. Group the December near-full outcomes by park ID. Pick one code and explain why you'd check it separately before testing a rule there.
4. For a deeper walkthrough, read `01_prepare_views.sql`. `LEAD` means “look at the next row for this park, in time order”. `GROUP BY` groups the results by period and rule. `CASE` turns a condition into a 1 or 0 so it can be counted with `SUM`.

For reproducibility, the included `build_database.py` recreates the SQLite database from the original CSV and the SQL views. Move the existing database aside before running it. The project analysis itself is SQL and the included database needs no Python to open.

## Interview answers

- **Why did you choose it?** “I wanted to study one decision in the parking search flow: when to surface a backup before the driver sets off. That needed time-stamped occupancy and capacity, which the public Birmingham data has.”
- **Why Birmingham for Park+?** “I wanted a public, citable source with repeated observations and reported capacity at each site. I used Birmingham to demonstrate the analysis. I’d need local Park+ data to calibrate a launch.”
- **Why SQL?** “The hard parts were checking the data, pairing observations, filtering to a comparable time window, and counting the trade-offs. SQL kept those steps visible and reproducible.”
- **Why not just choose 30?** “In December it found seven more near-full readings than 20, at the cost of 104 more prompts. That makes sense only if we decide the extra misses are expensive enough and the UI interruption is cheap.”
- **Why not call 20 the best cutoff?** “It’s a starting point for a quiet link, based on a measured trade-off. It flagged 25 of 47 December near-full outcomes, and only 25 of 142 flags were followed by near-full readings. A stricter or looser rule may fit different sites.”
- **What would you change with better data?** “I’d use the driver’s ETA to choose the matching time horizon. I’d calibrate by site or capacity, log sensor freshness, and validate against whether the driver actually found an eligible space.”

After you’ve run the queries and can explain your own subgroup check, a defensible résumé bullet is **Analysed 35,717 public Birmingham parking readings in SQLite to compare when a parking app should show backup options, quantifying the trade-off between early coverage and unnecessary prompts.**
