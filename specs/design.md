# Design - Congress Finance Tables (v0.1)

## 1. Overview
Three PowerShell 5.1 scripts build the data; one static HTML page shows it.

  congress-legislators JSON --> [01 roster] --> data/raw/roster_118.json
  FEC OpenFEC API          --> [02 fec]    --> data/raw/fec/<candidate_id>.json (cache)
  roster + FEC cache       --> [03 build]  --> data/processed/members_118.json + .csv
                                              --> docs/data/members_118.json
  docs/index.html (vanilla JS) loads the JSON --> GitHub Pages

## 2. Sources
- Roster: unitedstates.github.io/congress-legislators
  legislators-current.json + legislators-historical.json
  (each member: name, bioguide ID, terms, party, state, district, FEC IDs)
- Money: api.open.fec.gov/v1, key read from .env (FEC_API_KEY)

## 3. Script 01 - roster (src/01_get_roster.ps1)
- Download both legislator files to data/raw/.
- Keep a member if any term overlaps the 118th Congress:
  term.start < 2025-01-03 AND term.end > 2023-01-03.
- Chamber from term type (sen / rep); delegates and the resident commissioner
  are "rep" terms for territories (AS, DC, GU, MP, PR, VI) -> flagged is_delegate.
- Party/state/district from the term that overlaps the 118th (latest if several).
- Output: one record per person (bioguide ID = unique key).

## 4. Script 02 - FEC pull (src/02_get_fec.ps1)
- For each FEC candidate ID on a member: GET candidate totals for all cycles
  (two-year periods, not full election), save raw JSON to data/raw/fec/.
- Skip IDs already cached (re-runs are cheap); --refresh flag forces re-pull.
- Throttle: ~1 request/sec; stop and resume cleanly on HTTP 429.
- Members with no FEC IDs in the roster: search FEC by name + state + office;
  log every fallback match to data/raw/fec_matches.log for manual review.

## 5. Script 03 - build (src/03_build.ps1)
- Cycle = the two-year period ending the year before the Congress starts.
  118th (starts 2023) -> cycle 2022 (Jan 2021 - Dec 2022).
- Per member, summed across all of their FEC IDs (e.g. House then Senate):
  - cycle_receipts, cycle_individual, cycle_pac (other committees),
    cycle_self (candidate contributions + candidate loans)
  - lifetime_receipts = sum of receipts over every cycle on record
- No cycle-2022 record at all -> has_cycle_data = false, ranks left blank.
- Ranks (both chambers together), standard competition ranking (1, 2, 2, 4):
  - cycle_rank by cycle_receipts
  - career_rank by lifetime_receipts
  - ties broken for display only by name A-Z
- Career tier from career_rank percentile: Elite = top 5%, All-Star = next 15%;
  everyone else has no tier. Members without lifetime data get no tier.
- Outputs: data/processed/members_118.json and .csv; copy JSON to docs/data/.
- Metadata in the JSON: sources, pulled_at (UTC), congress, cycle.

## 6. Data record (members_118.json)
  bioguide_id, name, chamber, party, state, district, is_delegate,
  fec_ids[], has_cycle_data, cycle_receipts, cycle_individual, cycle_pac,
  cycle_self, cycle_rank, lifetime_receipts, career_rank, career_tier

## 7. Web page (docs/index.html)
- Plain HTML + vanilla JavaScript, no build step, no framework.
- Loads docs/data/members_118.json; renders a sortable table.
- Controls: search box (name), filters (chamber, party, state), click headers to sort.
- Default sort: cycle_rank ascending. No-data rows shown at the bottom with a flag.
- Footer: sources, pulled_at date, note for limitation L1.
- Chamber and party colours (carry over to the card game later).
- Dollars shown rounded ($1.2M, $850K); exact value on hover (title attribute).
  CSV keeps exact values.

## 8. Assumptions to verify (first task = spike)
- A1. Legislator JSON files carry FEC IDs under id.fec.
- A2. FEC candidate totals endpoint returns per-cycle receipts, individual
  contributions, other-committee contributions, candidate contributions and
  candidate loans - confirm exact field names.
- A3. Rate limit is ~1,000 requests/hour for an api.data.gov key.

## 9. Decisions log
- 2026-12-08: OPEN-D1 -> Elite = top 5%, All-Star = next 15% of career_rank.
- 2026-12-08: OPEN-D2 -> rounded dollars, exact on hover; exact in CSV.
