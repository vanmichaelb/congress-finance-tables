# Requirements - Congress Finance Tables (v0.6)

## 1. Purpose
Publish free, interactive, ranked tables of campaign-finance data for every
member of a U.S. Congress, built only from public data. The same data will
later supply card stats for the Congress battle card game.

## 2. Scope (v1)
- R1. Cover the **118th Congress** (Jan 3, 2023 - Jan 3, 2025).
- R2. Include **every member who served at any point** in that Congress:
  senators, representatives, delegates and the resident commissioner,
  including members who died, resigned or were replaced, and their replacements.
- R3. A seat that changed hands gets **one row per person**, not per seat.

## 3. Data window
- R4. Cycle stats use the **2-year cycle before the session starts**
  (for the 118th: the 2021-2022 cycle), applied the same way to the Senate and the House.
- R5. Each member also gets **lifetime total receipts**, counted from the
  **earliest FEC records available** up to and including the cycle used
  for cycle stats (R4). For the 118th: cycles through 2022. Later cycles
  are not counted.
- R20. Cycle and lifetime totals count **House and Senate campaigns only**.
  FEC IDs starting with P (presidential) are left out for every member.
- R6. Lifetime receipts place members into **career tiers**: "Elite" plus a
  second tier (thresholds to be set in design).
- R18. Each cycle is historic. A Congress's table is a fixed snapshot of
  its data window, like one season's set of baseball cards: later cycles
  never change it. The next Congress gets its own table.

## 4. Table features
- R7. Two rankings, each across **both chambers combined**:
  - **Cycle rank** - by cycle total receipts (default sort).
  - **Career rank** - by lifetime total receipts.
- R8. Columns: name, chamber, party, state/district, cycle total receipts,
  cycle rank, lifetime receipts, career rank, career tier.
- R9. Funding-type columns for the cycle:
  - Individual contributions
  - PAC / other committee contributions
  - Candidate self-funding (own contributions + loans from the candidate)
- R10. Sort by any column; filter by chamber, party and state; search by name.
- R11. Members with no FEC data in the window still appear, clearly flagged
  (not shown as $0), and are left unranked.
- R12. Each table shows its data sources and the date the data was pulled.

## 5. Constraints
- R13. Cost: **$0**. Hosted on GitHub Pages; no paid servers or services.
- R14. Home base: Windows PowerShell 5.1 on Van's laptop.
- R15. Reproducible: one documented script run rebuilds the data from the public sources.
  The 118th roster is read from the frozen copy in data/snapshots/, not
  downloaded again (R18).
- R16. API keys are never committed (kept in `.env`, which is git-ignored).
- R17. Sources: FEC OpenFEC API; the `unitedstates/congress-legislators` dataset.
- R19. These specs win over the handoff and older docs, unless a dated
  Decisions line changes them.

## 6. Known limitations
- L1. FEC records from early cycles are less complete; lifetime totals for
  long-serving members may be understated. Shown as a note on the table.
- L2. Totals add up all of a member's House and Senate campaigns as the FEC
  publishes them. Money moved between a member's own campaigns can be counted
  twice. Shown as a note on the table.

## 7. Out of scope (v1)
- The card game, NFTs, portraits/card art, the 119th Congress (next, using the same workflow).

## 8. Acceptance criteria
- [x] Member count matches the official roster for everyone who served in the 118th.
- [ ] Spot-check: 5 members' cycle totals and funding-type figures match their FEC.gov pages.
- [ ] Spot-check: 3 members' lifetime totals match the sum of their FEC cycles.
- [ ] Both ranks are correct (ties handled the same way every time).
- [ ] Table loads on GitHub Pages; sort, filter and search all work.
- [ ] No-data members are flagged and unranked, not shown as $0.
- [ ] Rebuild from scratch works by following the README.

## 9. Decisions log
- 2026-12-08: OPEN-1 -> add funding-type columns (R9).
- 2026-12-08: OPEN-2 -> lifetime from earliest FEC records (R5, L1).
- 2026-12-08: OPEN-3 -> rank by both cycle and career receipts (R7).
- 2026-12-10: Lifetime receipts stop at the cycle-stat cycle (2022 for the
  118th). Replaces "no cut-off year" in R5.
- 2026-12-10: R9 kept as written (self = own contributions + loans).
  Party-contribution column deferred (CG-06).
- 2026-12-10: Specs win over the handoff and older docs (R19).
- 2026-12-15: Each cycle is historic; tables are fixed snapshots (R18).
- 2026-12-20: Presidential campaign money is left out (R20). The source does
  not list a presidential ID for everyone who ran (e.g. Sanders).
- 2026-12-27: The 118th roster is frozen and committed to the repo (R15, R18).
- 2026-12-27: Totals are kept as the FEC publishes them; transfers are not
  subtracted (L2).
