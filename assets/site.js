// The browser displays exported SQLite results. It never re-estimates the study.
const study = window.parkingResults;
const number = new Intl.NumberFormat("en");
const periodNames = { "Oct-Nov": "October–November 2016", Dec: "December 2016" };
const chart = document.querySelector("#threshold-chart");

function setText(selector, value) {
  document.querySelector(selector).textContent = value;
}

function makeBayGrid(selector, freeSpaces, totalSquares) {
  const grid = document.querySelector(selector);
  const squares = [];
  for (let index = 0; index < totalSquares; index += 1) {
    const square = document.createElement("span");
    square.className = index < freeSpaces ? "bay is-free" : "bay";
    squares.push(square);
  }
  grid.replaceChildren(...squares);
}

function showSourceExample() {
  const [first, next] = study.example;
  setText("#example-park", first.park_id);
  setText("#example-first-time", first.observed_at.slice(11, 16));
  setText("#example-next-time", next.observed_at.slice(11, 16));
  setText("#example-first-spaces", first.free_spaces);
  setText("#example-next-spaces", next.free_spaces);
  const squares = Math.max(first.free_spaces, next.free_spaces);
  makeBayGrid("#bays-first", first.free_spaces, squares);
  makeBayGrid("#bays-next", next.free_spaces, squares);
}

function showQueryDetails() {
  document.querySelectorAll("[data-audit]").forEach((element) => {
    element.textContent = number.format(study.audit[element.dataset.audit]);
  });
  document.querySelectorAll("[data-query]").forEach((element) => {
    element.textContent = study.queries[Number(element.dataset.query)];
  });
  const december = study.baseline.find((row) => row.period === "Dec");
  setText("#baseline-figure", number.format(december.near_full_events)
    + " of " + number.format(december.eligible_readings));
}

function makeChartRow(row, choice) {
  const item = document.createElement("tr");
  const threshold = document.createElement("th");
  const coverage = document.createElement("td");
  const scale = document.createElement("div");
  const track = document.createElement("span");
  const fill = document.createElement("span");
  const percent = document.createElement("span");
  const prompts = document.createElement("td");

  item.classList.toggle("is-selected", row.prompt_at_free_spaces === choice);
  threshold.setAttribute("scope", "row");
  threshold.textContent = row.prompt_at_free_spaces + " spaces";
  scale.className = "coverage-cell";
  track.className = "bar-track";
  track.setAttribute("aria-hidden", "true");
  fill.className = "bar-fill";
  fill.style.width = row.coverage_pct + "%";
  percent.className = "chart-value";
  percent.textContent = row.coverage_pct.toFixed(1) + "%";
  prompts.className = "prompt-count";
  prompts.textContent = number.format(row.prompts);

  track.append(fill);
  scale.append(track, percent);
  coverage.append(scale);
  item.append(threshold, coverage, prompts);
  return item;
}

function showSelectedRule() {
  const period = document.querySelector('input[name="period"]:checked').value;
  const threshold = Number(document.querySelector('input[name="threshold"]:checked').value);
  const rules = study.thresholds.filter((row) => row.period === period);
  const selected = rules.find((row) => row.prompt_at_free_spaces === threshold);

  chart.replaceChildren(...rules.map((row) => makeChartRow(row, threshold)));
  setText("#selected-title", threshold + "-space rule");
  setText("#selected-period", periodNames[period]);
  setText("#metric-coverage", number.format(selected.hits) + " of " + number.format(selected.events));
  setText("#metric-precision", number.format(selected.hits) + " of " + number.format(selected.prompts));
  setText("#selected-note", number.format(selected.unconfirmed_prompts)
    + " prompts were followed by a reading with more than five free spaces.");
}

showSourceExample();
showQueryDetails();
showSelectedRule();
document.querySelector(".filters").addEventListener("change", showSelectedRule);
