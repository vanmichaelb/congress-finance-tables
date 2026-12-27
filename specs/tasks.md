# Tasks - Congress Finance Tables

Status: [ ] todo  [~] in progress  [x] done
Each task links to the requirement (R#) or design item it serves.

## Phase 0 - Setup
- [x] T0.1 GitHub profile + repo skeleton
- [x] T0.2 requirements.md v0.2
- [x] T0.3 design.md v0.2
- [x] T0.4 FEC API key in .env (git-ignored), test call OK

## Phase 1 - Spike (verify assumptions A1-A3)
- [x] T1.1 Download legislators-current.json; confirm FEC IDs live under id.fec (A1)
      Done when: 3 members printed with name + FEC IDs.
      Result 2026-12-08: A1 confirmed. 538/539 current members have id.fec;
      members can have several IDs (House + Senate) - sum across all.
- [x] T1.2 Pull FEC totals for 1 House member + 1 senator; record exact field
      names for receipts, individual, other committees, candidate contribution,
      candidate loans (A2)
      Done when: field names written into design.md section 8.
- [x] T1.3 Check rate-limit headers on a response (A3)
      Done when: limit + remaining noted in design.md.

## Phase 2 - Roster (R1-R3)
- [x] T2.1 src/01_get_roster.ps1: download current + historical files
      Done when: both files saved in data/raw/ and bioguide counts printed.
      Result 2026-12-15: current 539 IDs (1,473,494 bytes); historical
      12,232 IDs (13,481,332 bytes).
- [x] T2.2 Filter to terms overlapping the 118th; one record per person
      Done when: roster_118.json written with no duplicate IDs; Schiff and Kim
      show as House, Manchin as Democrat, each with a note.
      Result 2026-12-20: 554 records, 554 unique IDs; Senate 103, House 451
      (incl. 6 delegates). Counted by starting chamber.
- [x] T2.3 Flag delegates / resident commissioner
      Done when: count printed by chamber; total checked against an official
      118th Congress member list (incl. departures and replacements).
      Result 2026-12-20: 6 delegates flagged. All 554 bioguide IDs match the
      Congress.gov API list for the 118th; none missing on either side.

## Phase 3 - FEC pull (R4, R5, R9, R16)
- [x] T3.1 src/02_get_fec.ps1: read key from .env; fetch totals per FEC ID
- [x] T3.2 Local cache in data/raw/fec/; skip cached IDs; -Refresh switch
- [x] T3.3 Throttle + clean resume on HTTP 429
- [x] T3.4 Name-search fallback for members without FEC IDs; log matches
      Done when: every roster member has FEC data or is listed in the log.
      Result 2026-12-20: 645 candidate IDs + 2 committees saved, 0 failed.
      No FEC record: Butler, Helmy. 541 of 554 have 2022 data; the other 13
      joined after the 2022 election. HTTP 429 retry never triggered, untested.

## Phase 4 - Build (R6-R11)
- [x] T4.1 src/03_build.ps1: cycle 2022 figures + lifetime sum across all IDs
      Result 2026-12-27: 541 of 554 have 2022 data. Totals match the known
      figures for Pelosi, Klobuchar, Ivey, Self, Welch and James. 33 members
      have gaps before 2022. Known gap: Rosendale's 2018 Senate campaign
      (S8MT00234) is not in the roster source; affects lifetime only.
      Fixed 2026-12-27: S8MT00234, H2DE00023 (Carper) and S6HI00180 (Case)
      added through src/fec_id_fixes.csv. Full name search still open (CG-27).
- [ ] T4.2 Cycle rank + career rank (competition ranking); no-data unranked
- [ ] T4.3 Career tiers (Elite top 5%, All-Star next 15%)
- [ ] T4.4 Write members_118.json + .csv with metadata; copy to docs/data/
      Done when: spot-checks in requirements section 8 pass.

## Phase 5 - Web page (R10, R12)
- [ ] T5.1 docs/index.html: load JSON, render table, rounded $ with hover
- [ ] T5.2 Sort by header click; search; chamber/party/state filters
- [ ] T5.3 Footer: sources, pulled_at, limitations L1 and L2; chamber/party colours
- [ ] T5.4 Turn on GitHub Pages (main branch, /docs folder)
      Done when: live URL works on laptop and phone.

## Phase 6 - Wrap-up (R15)
- [ ] T6.1 README: how to rebuild from scratch
- [ ] T6.2 Run every acceptance check in requirements section 8; tick them off


