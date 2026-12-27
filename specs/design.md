# Design - Congress Finance Tables (v0.9)

## 1. Overview
Three PowerShell 5.1 scripts build the data; one static HTML page shows it.

  congress-legislators JSON --> [01 roster] --> data/raw/roster_118.json
  FEC OpenFEC API          --> [02 fec]    --> data/raw/fec/<candidate_id>.json (cache)
  frozen roster + FEC cache --> [03 build]  --> data/processed/members_118.json + .csv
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
- Use the FIRST term that overlaps the 118th (how the member started) for
  chamber, party, state and district.
- Party = the party_affiliations entry in effect on the member's first day in
  the 118th; if the term has no such list, the term's own party.
  CORRECTED 2026-12-20: Manchin has ONE term marked Independent; his switch
  is only recorded in party_affiliations.
- Chamber from term type (sen / rep); delegates and the resident commissioner
  are "rep" terms for territories (AS, DC, GU, MP, PR, VI) -> flagged is_delegate.
- If chamber or party changes later in the 118th, fill `note` with how
  it ended (e.g. "Moved to the Senate during the 118th"). Schiff and Kim
  show as House; Manchin shows as Democrat.
- Output: one record per person (bioguide ID = unique key).
- Frozen copy: data/snapshots/roster_118.json (554 records). Scripts 02 and 03 read
  this copy. Script 01 only writes to data/raw/. SHA256:
  B879BFE42E715AE2C2331A98B506424EE1565ED21ACBAD4E14579C0C2ECC1D92

## 4. Script 02 - FEC pull (src/02_get_fec.ps1)
- For each FEC candidate ID on a member: GET candidate totals for all cycles
  (two-year periods, not full election), save raw JSON to data/raw/fec/.
- Skip IDs already cached (re-runs are cheap); --refresh flag forces re-pull.
- Throttle: ~1 request/sec; stop and resume cleanly on HTTP 429.
- Members with no FEC IDs in the roster: search FEC by name + state + office;
  log every fallback match to data/raw/fec_matches.log for manual review.
  CORRECTED 2026-12-20: done by hand, no log file. Butler and Helmy: no match.
- Gaps in the FEC candidate totals (Ivey, Self): fetch the campaign committee's
  totals too. Listed in src/fec_committee_fixes.csv; section 5 adds them in.
- FEC IDs missing from the roster source are listed in src/fec_id_fixes.csv.
  Scripts 02 and 03 add them to the roster in memory. CORRECTED 2026-12-27:
  the source does not list every campaign (Rosendale, Carper, Case). Other
  members have not been searched yet (CG-27).

## 5. Script 03 - build (src/03_build.ps1)
- Cycle = the two-year period ending the year before the Congress starts.
  118th (starts 2023) -> cycle 2022 (Jan 2021 - Dec 2022).
- Per member, summed across all of their House and Senate FEC IDs (H and S);
  IDs starting with P (presidential) are skipped (R20):
  - cycle_receipts, cycle_individual, cycle_pac (other committees),
    cycle_self (candidate contributions + candidate loans)
  - lifetime_receipts = sum of receipts over every cycle up to and
    including the stat cycle (2022 for the 118th); later cycles ignored (R5)
- Transfers are not subtracted (L2). A member with a 2022 record under two or
  more House/Senate IDs (Welch, James) gets a line in `note`: "Total combines
  2 campaigns; money moved between them may be counted twice". The build also
  prints their cycle rank with and without the possible overlap: the smaller
  of transfers in and transfers out, which is a ceiling, not a measured amount.
- No cycle-2022 record at all -> has_cycle_data = false, ranks left blank.
- Ranks (both chambers together), standard competition ranking (1, 2, 2, 4):
  - cycle_rank by cycle_receipts
  - career_rank by lifetime_receipts
  - ties broken for display only by name A-Z
- Career tier from career_rank percentile: Elite = top 5%, All-Star = next 15%;
  everyone else has no tier. Members without lifetime data get no tier.
  Cutoffs to be revisited after the first build (CG-12).
- Outputs: data/processed/members_118.json and .csv; copy JSON to docs/data/.
- Metadata in the JSON: sources, pulled_at (UTC), congress, cycle.
- The output is a fixed snapshot of its window (R18): no cycle after the
  stat cycle is ever used, so later data cannot change it.

## 6. Data record (members_118.json)
  bioguide_id, name, chamber, party, state, district, is_delegate,
  fec_ids[], has_cycle_data, cycle_receipts, cycle_individual, cycle_pac,
  cycle_self, cycle_rank, lifetime_receipts, career_rank, career_tier,
  note (chamber or party change, or two campaigns combined; otherwise empty)

## 7. Web page (docs/index.html)
- Plain HTML + vanilla JavaScript, no build step, no framework.
- Loads docs/data/members_118.json; renders a sortable table.
- Controls: search box (name), filters (chamber, party, state), click headers to sort.
- Default sort: cycle_rank ascending. No-data rows shown at the bottom with a flag.
- Footer: sources, pulled_at date, notes for limitations L1 and L2.
- Chamber and party colours (carry over to the card game later).
- Dollars shown rounded ($1.2M, $850K); exact value on hover (title attribute).
  CSV keeps exact values.

## 8. Verified facts (spike, 2026-12-08)
- A1 CONFIRMED. FEC IDs under id.fec; 538/539 current members have one or more.
  Members can hold several IDs (e.g. House then Senate) -> sum across all
  House and Senate IDs (R20).
- A2 CONFIRMED. Endpoint: /v1/candidate/{id}/totals/?per_page=100&full_election=false
  Fields: receipts, individual_contributions,
  other_political_committee_contributions, candidate_contribution,
  loans_made_by_candidate. One row per two-year cycle (e.g. 2022 =
  2021-01-01 to 2022-12-31).
  RULE: ignore rows where cycle is empty (Pelosi: 20 such rows alongside
  20 real cycles 1988-2026). Meaning of those rows: HYPOTHESIS, not needed.
- A3 CORRECTED. Limit is 60 requests per MINUTE (X-RateLimit-Limit: 60;
  remaining reset after 65s). Throttle at 1 req/sec -> ~700 calls in ~12 min.
- Roster CONFIRMED 2026-12-20 against the Library of Congress list (554 = 554,
  same bioguide IDs): api.congress.gov/v3/member/congress/118?currentMember=false
  The api.data.gov key in .env works there too. Party/state/district not checked.

## 9. Decisions log
- 2026-12-08: OPEN-D1 -> Elite = top 5%, All-Star = next 15% of career_rank.
- 2026-12-08: OPEN-D2 -> rounded dollars, exact on hover; exact in CSV.
- 2026-12-10: Lifetime sum stops at the stat cycle (section 5, R5).
- 2026-12-10: Members who switched show how they started, plus a `note`
  (sections 3 and 6). CORRECTED: replaces "latest if several".
- 2026-12-10: OPEN-D1 kept at 5% / 15%; revisit after the first build (CG-12).
- 2026-12-15: Heading v0.1 -> v0.3. Commit 7e4a322 called it v0.2, but the
  heading was never changed.
- 2026-12-20: Party is read from party_affiliations (section 3). CORRECTED:
  the first-term rule alone would show Manchin as Independent.
- 2026-12-20: IDs starting with P are skipped in the sums (section 5, R20).
- 2026-12-20: Committee totals fill gaps in candidate totals (section 4).
- 2026-12-27: CG-23 -> option A, commit the frozen 118th roster (section 3).
- 2026-12-27: CG-24 -> option A, FEC totals as published plus a note
  (section 5, L2). Possible 2022 overlap: Welch up to 2,116,628.57, James up
  to 217,032.28.
- 2026-12-27: CG-27 -> missing FEC IDs go in src/fec_id_fixes.csv; the frozen
  roster stays as it is (section 4).

