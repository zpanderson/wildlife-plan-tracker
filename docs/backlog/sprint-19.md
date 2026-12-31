# Sprint 19: your phones keep each other up to date (v0.15.0)

Status: **outline.** Acceptance criteria are written when v0.14.0 has run on real phones, because S18-3's and S18-8's
results decide some of them. The design is `docs/design/sync.md`; it stands, with the changes below. D66 to D75 are
accepted when the owner starts this sprint.

Source: SYN-2 to SYN-6, SYN-11, SYN-12, USR-6, SCH-8, NFR-4, NFR-8.

## What has changed since the design (v0.7.0)

1. The next schema is **v12**, not v8.
2. Four more shared tables merge: `entry_details`, `feature_practices`, `nest_box_checks`, `feature_facts`. All have ids
   derived from their parts, so two phones make one row. `nest_box_checks` needs a repair rule: a live check whose box was
   taken off the entry takes that deletion.
3. A survey, a harvest record and box checks exclude each other on one entry. Two phones can break that, so each reader
   needs one stated order.
4. S1 (a file's Drive id) is done in S18-1. Signing in, the store, files and the status are done in sprint 18.
5. Still to do from before (S10): the forms for a property, a place, an entry, a plan and a reminder write everything they
   show, not only what changed. The newer forms already do this right.
6. `core/data` now has 84 single-row reads (62 then); 13 derived columns need a way to be worked out again.
7. A property folder made by v0.14.0 has no `store.json`: it is "no store yet" and is adopted, never made twice. When two
   phones adopt it at once, the `store.json` Drive made first wins. S18-1's table needs no migration, and S18-8's waiting
   list is replaced by S19-11.
8. The app keeps the database copies of v0.14.0. "Go back to an earlier copy" is the answer to a bad merge.

## Stories

| Story | Size | Design |
| --- | --- | --- |
| S19-1 Every form saves only what its user changed; a late answer never closes a newer screen | L | S10; D41, D45, D48 |
| S19-2 No screen fails when two phones made the same kind of row | M | S4 |
| S19-3 The sync tables; every write is stamped and reported whole (schema v12) | L | S2, S3; §5.5, 6.1; D67 |
| S19-4 Everything worked out can be worked out again, in one step | M | S7, S8; D72 |
| S19-5 The files' format, and the rule for which change wins | L | §5.4, 5.5; D66, D70 |
| S19-6 Applying another phone's changes; what can't be stored waits and is counted | L | S6, S11; D71 |
| S19-7 Snapshots, and a whole sync run against the fake store | L | §5.6, 5.8; D68, D73 |
| S19-8 "Who is using this phone?", and "You" on every phone | M | S5; §5.10; D75 |
| S19-9 Turning it on, adding a property from Drive, stopping, and a restore on a syncing phone | L | §5.9; S12; D74 |
| S19-10 When it runs, and what the Google Drive screen says | M | §5.6 |
| S19-11 In the background, every 15 minutes | M | S9; §5.12 |

S19-5's test is the one that matters most: random changes, in random orders, repeated, on three pretend phones with one
slow and one fast clock, must always end with the same records.

**Order:** S19-1 to S19-5 don't depend on each other much and can run two at a time; then S19-6, S19-7; then the rest.
S19-11 comes last and can follow in a later release.

## For the owner, before it starts

- Q270: ask "Who is using this phone?" once on each phone (recommended: yes).
- Q272, Q273: a new phone starts from a full copy, and one screen turns on sync for every property (recommended: yes).
- A few days with both phones in real use before release.
