# Parking at arrival

**When should a parking app show another option before the driver leaves?**

A car park can have spaces when someone checks and be full by the time they arrive. At one Birmingham car park, the reported count went from **15 free spaces to zero** between two readings 33 minutes apart. This project uses real parking records and SQLite to test when a backup link might help.

The interactive site lets visitors switch between **10, 20, and 30 free spaces**, compare two time periods, and open the SQL behind each result.

## What the analysis found

Among **4,061 eligible December readings**, 47 were followed by a near-full reading. Each rule asks the same question. Would a link shown at this cutoff have flagged the upcoming near-full reading?

| Show a link at or below | Times the link would appear | Upcoming near-full readings flagged | Share of prompts followed by a near-full reading |
| ---: | ---: | ---: | ---: |
| 10 free spaces | 49 | 13 of 47 | 26.5% |
| 20 free spaces | 142 | 25 of 47 | 17.6% |
| 30 free spaces | 246 | 32 of 47 | 13.0% |

Moving from 20 to 30 spaces caught **7 more** near-full readings and would have shown **104 more** prompts. I’d use 20 spaces as a starting point for testing an inline **“See other parking”** link alongside the last reported count. At that cutoff, 117 of 142 December prompts were followed by a reading with more than five spaces free, which makes a push alert hard to justify.

## Data and method

1. **Start with the original records.** The [source CSV](data/dataset.csv) contains **35,717 observations** from Birmingham, UK, collected between October and December 2016. Each row includes a car park ID, reported capacity, occupied spaces, and a timestamp.
2. **Make the readings comparable.** The [SQLite preparation queries](analysis/01_prepare_views.sql) keep 17 consistently coded series and remove duplicate or out-of-range readings. Each observation is paired with the next valid reading at the same site if it is **20–40 minutes later**, on the same day, with unchanged capacity.
3. **Test the rules.** The [analysis queries](analysis/02_analysis.sql) define near-full as **five or fewer free spaces at the next reading**. They start with more than five free spaces to measure whether a link would appear **before** the car park looked near-full. The queries compare October–November with December.
4. **Display the results.** The [export script](tools/export_results.py) runs the queries against the [SQLite database](data/parking.sqlite). The website uses plain HTML, CSS, and JavaScript to display those results and update the chart when a visitor changes a control.

The data records what was reported at each reading. It contains no trip, arrival, or booking outcomes. A live pilot would need fresh local availability data and a way to measure whether drivers found a space.

## Explore locally

Clone or download the repository and open `index.html`. To inspect the numbers directly, open `data/parking.sqlite` in a SQLite editor and run the numbered queries in `analysis/02_analysis.sql`.

## Data credit

Daniel Stolfi (2017), [*Parking Birmingham*](https://doi.org/10.24432/C51K5Z), UCI Machine Learning Repository. UCI attributes the original records to Birmingham City Council car parks operated by NCP. The included CSV is unchanged from the [UCI download](https://archive.ics.uci.edu/dataset/482/parking%2Bbirmingham), which lists [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
