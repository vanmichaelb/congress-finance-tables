# Requirements - Congress Finance Tables (v0.1 draft)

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
- R4. Fundraising stats use the **2-year cycle before the session starts**
  (for the 118th: the 2021-2022 cycle), applied the same way to the Senate and the House.
- R5. Each member also gets a **lifetime total receipts** (career) figure.
- R6. Lifetime receipts place members into **career tiers**: "Elite" plus a
  second tier (thresholds to be set in design).

## 4. Table features
- R7. One combined ranking across **both chambers**.
- R8. Columns: name, chamber, party, state/district, cycle total receipts,
  lifetime receipts, career tier, overall rank.
- R9. Sort by any column; filter by chamber, party and state; search by name.
- R10. Members with no FEC data in the window still appear, clearly flagged
  (not shown as $0).
- R11. Each table shows its data sources and the date the data was pulled.

## 5. Constraints
- R12. Cost: **$0**. Hosted on GitHub Pages; no paid servers or services.
- R13. Home base: Windows PowerShell 5.1 on Van's laptop.
- R14. Reproducible: one documented script run rebuilds the data from the public sources.
- R15. API keys are never committed (kept in `.env`, which is git-ignored).
- R16. Sources: FEC OpenFEC API; the `unitedstates/congress-legislators` dataset.

## 6. Out of scope (v1)
- The card game, NFTs, portraits/card art, the 119th Congress (next, using the same workflow).

## 7. Acceptance criteria
- [ ] Member count matches the official roster for everyone who served in the 118th.
- [ ] Spot-check: 5 members' cycle totals match their FEC.gov pages.
- [ ] Table loads on GitHub Pages; sort, filter and search all work.
- [ ] No-data members are flagged, not shown as $0.
- [ ] Rebuild from scratch works by following the README.

## 8. Open questions
- OPEN-1. Extra money columns beyond total receipts? (e.g. individual
  contributions, PAC contributions, self-funding - these could feed the
  game's "funding types" later.)
- OPEN-2. Lifetime receipts: count from the earliest FEC records (1980s), or
  set a cut-off year?
- OPEN-3. Rank by cycle total receipts, or by something else?
