# Starter catalog review against TPWD (S02-3)

Checked by the developer on 2026-11-30 for S02-3. It answers Sprint 1's Q7
where TPWD gives an answer. Updated the same day for S02-22: catalog version
3 records the owner's Q34 decisions on the calendar practices TPWD differs
on. Check again yearly, with the same method:

- `tool/catalog/fetch_tpwd.dart` downloads the files in
  `tool/catalog/tpwd_sources.txt`, from tpwd.texas.gov only, into a folder
  outside the repository. The files are untrusted and are never committed.
- `tool/catalog/extract_tpwd.dart` turns them into text: HTML without its
  tags, and PDFs through `pdftotext`, page by page.
- `tool/catalog/check_links.dart` checks every link in `practices.json`.

## TPWD documents consulted

All retrieved on 2026-11-30.

| Document | URL |
| --- | --- |
| Agriculture Property Tax Conversion for Wildlife Management (lists the planning guidelines for each ecoregion and the forms) | https://tpwd.texas.gov/landwater/land/private/agricultural_land/ |
| Comprehensive Wildlife Management Planning Guidelines, Edwards Plateau and Cross Timbers & Prairies (complete; "EP/XT") | https://tpwd.texas.gov/publications/pwdpubs/media/pwd_bk_w7000_0788.pdf |
| Gulf Prairies and Marshes (whole document; "GPM") | https://tpwd.texas.gov/publications/pwdpubs/media/pwd_bk_w7000_0792.pdf |
| High Plains and Rolling Plains (complete; "HPRP") | https://tpwd.texas.gov/publications/pwdpubs/media/pwd_bk_w7000_0793.pdf |
| Pineywoods (complete; "PW") | https://tpwd.texas.gov/publications/pwdpubs/media/pwd_bk_w7000_0790.pdf |
| Post Oak Savannah and Blackland Prairie (complete; "POBL") | https://tpwd.texas.gov/publications/pwdpubs/media/pwd_bk_w7000_0789.pdf |
| South Texas Plains (complete; "STX") | https://tpwd.texas.gov/publications/pwdpubs/media/pwd_bk_w7000_0791.pdf |
| Trans-Pecos (complete; "TP") | https://tpwd.texas.gov/publications/pwdpubs/media/pwd_bk_w7000_0794.pdf |
| EP/XT Appendix A, one PDF per activity (Habitat Control, Erosion Control, Predator Control, Supplemental Water, Supplemental Food, Supplemental Shelter, Census) | https://tpwd.texas.gov/landwater/land/private/agricultural_land/epxt2010/ (`app_a_<activity>.pdf`) |
| EP/XT Appendices L (spotlight surveys), N (food plots), O (watering facilities), P (fire ants), Q (cowbird trapping) and S (dead and down wood) | https://tpwd.texas.gov/landwater/land/private/agricultural_land/epxt2010/ |
| Pineywoods Appendix A Habitat Control | https://tpwd.texas.gov/landwater/land/private/agricultural_land/pwood2010/Appendix%20A%20Habitat%20Control.pdf |
| Wildlife Management Plan for agricultural tax valuation (PWD-885) | https://tpwd.texas.gov/publications/pwdforms/media/pwd_885_w7000_open_space_agric_valuation_wildlife_mgmt_plan.pdf |
| Wild Pigs | https://tpwd.texas.gov/huntwild/wild/nuisance/feral_hogs/ |

Page numbers are the PDF's own pages, the ones a `#page=` link opens.

## How the check was made

- Each practice was matched to its section in the guidelines' Appendix A,
  "Specific Habitat Management Practices, By Activity". The seven ecoregion
  editions share that text, except where noted.
- A value of the 38 practices outside the requirements' seasonal calendar
  changed only when TPWD states it the same way in all seven guidelines, or
  on PWD-885, which applies statewide.
- The 11 calendar practices kept the requirements' windows until the owner
  decided (Q34). Where TPWD says otherwise, it is listed under "Differences
  from the requirements' seasonal calendar", with the owner's decision of
  2026-11-30: warm-season food plots follow TPWD (version 3), and the others
  keep their windows.
- Keys don't change, and no practice is removed. No name changed: each
  row's source gives TPWD's heading.
- Appendix A mostly gives intensities (for example "10% of the area or 10
  acres annually"), not windows. Those are noted but don't change the
  defaults: the catalog has no intensity field, and LOG-13 (intensity
  checks) is Later.
- Findings are "Matches" (TPWD supports the value), "Changed: …" or "No
  TPWD default" (TPWD gives no value to compare, with the reason).

## Practices

Unit, window and frequency are the version 3 values. Findings: 12 Matches,
5 Changed, 32 No TPWD default.

| Key | Name | Unit | Window | Frequency | TPWD source | Finding |
| --- | --- | --- | --- | --- | --- | --- |
| `grazing_management` | Grazing management | acres | Jan–Dec | Ongoing | EP/XT Appendix A: Habitat Control, p. 1, "Grazing Management"; Appendix D | Matches: an ongoing practice, "reviewed annually"; no window. |
| `prescribed_burning` | Prescribed burning | acres | Dec–Mar | Once | EP/XT Appendix A: Habitat Control, p. 2, "Prescribed Burning"; Appendix E | No TPWD default: each plan gives its own burn months and years, and the burning cycle varies by ecoregion. Calendar window kept (Q34). |
| `range_reseeding` | Range reseeding | acres | Jan–Dec | Once | EP/XT Appendix A: Habitat Control, pp. 2–3, "Range Enhancement (Range Reseeding)" | No TPWD default: TPWD gives an intensity (10% of the area or 10 acres a year), not a window or frequency. |
| `brush_management` | Brush management | acres | Aug–Feb | Once | EP/XT Appendix A: Habitat Control, p. 3, "Brush Management"; Appendix E | No TPWD default: TPWD gives an intensity (10% of the area or 10 acres a year), not a window. Calendar window kept (Q34). |
| `forest_management` | Forest management | acres | Jan–Dec | Once | Pineywoods Appendix A: Habitat Control, p. 3, "Timber Management" | No TPWD default: TPWD calls it "Timber Management" (Pineywoods) and gives no window or frequency. |
| `riparian_wetland_management` | Riparian and wetland management | acres | Jan–Dec | Ongoing | EP/XT Appendix A: Habitat Control, p. 4, "Riparian Management and Enhancement" and "Wetland Enhancement" | Matches: ongoing management ("annually provide seasonal or permanent water" for wetlands); no window. |
| `species_of_concern_habitat` | Protecting habitat for species of concern | acres | Jan–Dec | Ongoing | EP/XT Appendix A: Habitat Control, p. 5, "Habitat Protection for Species of Concern" | Matches: ongoing protection; no window. |
| `exotic_invasive_control` | Controlling exotic or invasive species | acres | Jan–Dec | Once | EP/XT Appendix A: Habitat Control, p. 5, "Prescribed Control of Native, Exotic and Feral Species" | No TPWD default: TPWD gives an intensity, not a window or frequency. |
| `wildlife_restoration` | Wildlife restoration | acres | Jan–Dec | Once | EP/XT Appendix A: Habitat Control, p. 6, "Wildlife Restoration" | No TPWD default: TPWD describes the practice without a window or frequency. |
| `pond_construction` | Pond construction | each | Jan–Dec | Once | EP/XT Appendix A: Erosion Control, p. 1, "Pond Construction and Major Repair" | No TPWD default: a project, with no window or frequency. |
| `gully_shaping` | Gully shaping | acres | Jan–Dec | Once | EP/XT Appendix A: Erosion Control, p. 1, "Gully Shaping" | No TPWD default: a project, with no window or frequency. |
| `bank_revegetation` | Revegetating stream, pond or wetland banks | acres | Jan–Dec | Once | EP/XT Appendix A: Erosion Control, p. 1, "Streamside, Pond, and Wetland Revegetation" | No TPWD default: a project, with no window or frequency. |
| `critical_area_planting` | Planting critical areas | acres | Jan–Dec | Once | EP/XT Appendix A: Erosion Control, p. 2, "Plant Establishment on Critical Areas" | No TPWD default: a project, with no window or frequency. |
| `dike_levee_management` | Dike or levee management | each | Jan–Dec | Once | EP/XT Appendix A: Erosion Control, p. 2, "Dike/Levee Construction/Management" | No TPWD default: a project, with no window or frequency. |
| `water_diversion` | Water diversion | each | Jan–Dec | Once | EP/XT Appendix A: Erosion Control, p. 3, "Establish Water Diversion" | No TPWD default: a project, with no window or frequency. |
| `predator_management` | Coyote and other predator management | head | Jan–Dec | Ongoing | EP/XT Appendix A: Predator Control, p. 1, "Predator Management" | Matches: ongoing, as part of an overall plan; no window. |
| `predator_control_pre_fawning` | Predator control, pre-fawning | head | Feb–May | Ongoing | EP/XT Appendix A: Predator Control, p. 1, "Predator Management" | No TPWD default: TPWD gives no season for predator control. Calendar window kept (Q34). |
| `feral_hog_control` | Feral hog control | head | Jan–Dec | Ongoing | EP/XT Appendix A: Predator Control, p. 1, "Predator Management" (feral hogs); Habitat Control, p. 5; TPWD's "Wild Pigs" page | Matches: TPWD gives no season, so year-round stands. |
| `fire_ant_control` | Fire ant control | acres | Jan–Dec | Once | EP/XT Appendix A: Predator Control, p. 1, "Imported Red Fire Ant Control"; Appendix P | No TPWD default: no statewide window. One EP/XT species appendix says "during spring-fall" (noted). |
| `cowbird_control` | Cowbird control | head | Mar–May | Ongoing | EP/XT Appendix A: Predator Control, p. 1, "Control of Cowbirds"; Appendix Q, p. 3; every guideline's cowbird appendix | Changed: window Jan–Dec to Mar–May. All seven guidelines: traps "operated from March 1 to May 31 ONLY" (Appendix Q: "permitted to operate from March 1 to May 31"). |
| `grackle_starling_sparrow_control` | Grackle, starling and house sparrow control | head | Jan–Dec | Ongoing | EP/XT Appendix A: Predator Control, p. 1, "Grackle/Starling/House Sparrows Control" | No TPWD default: TPWD describes the practice without a window or frequency. |
| `troughs_and_drinkers` | Wildlife troughs and drinkers | each | Jan–Dec | Once | EP/XT Appendix A: Supplemental Water, p. 1, "Wildlife Watering Facilities"; Appendix O | Matches: a project ("a minimum of one project per 10 years"); no window. |
| `well_windmill_overflow` | Well or windmill overflow | each | Jan–Dec | Ongoing | EP/XT Appendix A: Supplemental Water, p. 1, "Well/Troughs/Windmill Overflow/Other" | Matches: "consistent water management for wildlife at sites qualifies", so ongoing; no window. |
| `marsh_wetland_development` | Marsh or wetland development | acres | Jan–Dec | Once | EP/XT Appendix A: Supplemental Water, p. 1, "Marsh/Wetland Restoration or Development" | Matches: a project ("one marsh/wetland restored or developed per 10 years"); no window. |
| `spring_development` | Spring development | each | Jan–Dec | Once | EP/XT Appendix A: Supplemental Water, p. 2, "Spring Development and/or Enhancement" | No TPWD default: a project, with no window or frequency. |
| `pond_tank_improvements` | Pond and tank improvements | each | Jan–Dec | Once | EP/XT Appendix A: Supplemental Water, p. 1, "Well/Troughs/Windmill Overflow/Other"; Appendix O | No TPWD default: TPWD covers ponds under watering facilities, with no window or frequency. |
| `water_source_checks` | Water source checks | each | May–Sep | Monthly | EP/XT Appendix A: Supplemental Water, pp. 1–2, "Wildlife Watering Facilities"; Appendix O | No TPWD default: TPWD asks for consistent water management but gives no checking schedule. Calendar window kept (Q34). |
| `food_plots_warm_season` | Warm-season food plots | acres | Apr–May | Once | EP/XT Appendix A: Supplemental Food, p. 1, "Food Plots"; Appendix N, p. 4 | Changed: window Mar–May to Apr–May (owner's decision, Q34). Appendix N, p. 4 (central Texas): "Most plantings should be made after April 15th". |
| `food_plots_cool_season` | Cool-season food plots | acres | Sep–Oct | Once | EP/XT Appendix A: Supplemental Food, p. 1, "Food Plots"; Appendix N, p. 4 | Matches: "Fall planting of cool season annuals should be conducted during September and October" (Appendix N, central Texas). |
| `feeders_and_minerals` | Feeders and mineral supplements | each | Jan–Dec | Weekly | EP/XT Appendix A: Supplemental Food, p. 2, "Feeders and Mineral Supplementation" | No TPWD default: feeders in use "during the recommended time period" or year round; no frequency. |
| `tame_pasture_old_fields_cropland` | Managing tame pasture, old fields and cropland | acres | Jan–Dec | Ongoing | EP/XT Appendix A: Supplemental Food, p. 3, "Managing Tame Pasture, Old Fields and Croplands" | No TPWD default: TPWD describes the practice without a window or frequency. |
| `forage_grazing_burning_reseeding` | Grazing, burning or reseeding for forage | acres | Jan–Dec | Once | EP/XT Appendix A: Supplemental Food, p. 1, "Grazing Management", "Prescribed Burning" and "Range Enhancement" | No TPWD default: TPWD refers to the same practices under Habitat Control, with no window or frequency. |
| `nest_boxes` | Nest box setup and cleaning | each | Jan–Feb | Once | EP/XT Appendix A: Supplemental Shelter, p. 1, "Nest Boxes, Bat Boxes" | No TPWD default: TPWD gives no time to put up or clean boxes. Calendar window kept (Q34). |
| `brush_piles_slash` | Brush piles and slash | each | Jan–Dec | Once | EP/XT Appendix A: Supplemental Shelter, p. 1, "Brush Piles and Slash Retention" | No TPWD default: TPWD describes the practice without a window or frequency. |
| `fence_line_management` | Fence-line management | miles | Jan–Dec | Once | EP/XT Appendix A: Supplemental Shelter, p. 1, "Fence Line Management" | No TPWD default: TPWD describes the practice without a window or frequency. |
| `hay_meadow_pasture_cover` | Managing hay meadows and pasture for cover | acres | Jan–Dec | Ongoing | EP/XT Appendix A: Supplemental Shelter, p. 2, "Hay Meadow, Pasture and Cropland Management for Wildlife" | No TPWD default: EP/XT says to postpone mowing until after July 15, a date for one task, not a window (noted). |
| `half_cutting` | Half-cutting trees or shrubs | acres | Jan–Dec | Once | EP/XT Appendix A: Supplemental Shelter, p. 2, "Half-cutting Trees or Shrubs" | No TPWD default: no statewide window. EP/XT (p. 90) and Trans-Pecos (p. 30) say early in the growing season (noted). |
| `woody_cover_planting` | Planting woody cover | acres | Jan–Dec | Once | EP/XT Appendix A: Supplemental Shelter, p. 3, "Woody Plant/Shrub Establishment" | No TPWD default: no statewide window. High Plains and Rolling Plains say plant in March–April (noted). |
| `snags` | Keeping snags | each | Jan–Dec | Ongoing | EP/XT Appendix A: Supplemental Shelter, p. 3, "Natural Cavity/Snag Development"; Appendix S | Matches: snags "retained/created annually", so ongoing; no window. |
| `spotlight_counts` | Spotlight counts | each | Aug–Oct | 3 times a year | EP/XT Appendix A: Census, p. 1, "Spotlight Counts"; Appendix L, p. 2; PWD-885, p. 9 | Matches: "a minimum of three counts" a year in all seven guidelines and "Dates (3 required)" on PWD-885; Appendix L: "August, September and early October". Ecoregion dates differ, see the differences list. |
| `incidental_observations` | Incidental observations | each | Jan–Dec | Ongoing | Edwards Plateau and Cross Timbers & Prairies guidelines, p. 34, "Standardized Incidental Observations"; PWD-885, p. 9 | No TPWD default: TPWD lists the method without a window or frequency. |
| `stand_counts` | Stand counts | each | Jan–Dec | 5 times a year | PWD-885, p. 9, "Stand counts of deer (5 one hour counts per stand required)"; EP/XT Appendix A: Census, p. 2 | Changed: frequency Once to 5 times a year. PWD-885 (statewide): "5 one hour counts per stand required". |
| `aerial_counts` | Aerial counts | each | Jan–Dec | Once | EP/XT Appendix A: Census, p. 1, "Aerial Counts" | Matches: "performed by a trained individual annually", so once a year; no window. |
| `track_scent_stations` | Track counts and scent stations | each | Jan–Dec | Once | Edwards Plateau and Cross Timbers & Prairies guidelines, p. 34, "Track Counts"; PWD-885, p. 9 | No TPWD default: TPWD lists the method without a window or frequency. |
| `daylight_herd_composition` | Daylight herd composition counts | each | Jan–Dec | 3 times a year | EP/XT Appendix A: Census, pp. 1–2, "Daylight Deer Herd/Wildlife Composition Counts/Photo Stations" | Changed: frequency Once to 3 times a year. All seven guidelines: transects "run at least 3 times"; six (all but HPRP) also allow other methods reaching "at least 100 observations". Survey dates vary by ecoregion (noted). |
| `harvest_records` | Harvest records | head | Nov–Jan | Ongoing | EP/XT Appendix A: Census, p. 2, "Harvest Data Collection/Record Keeping" | No TPWD default: data from every harvested animal; the hunting seasons set the timing. Calendar window kept (Q34). |
| `browse_surveys` | Browse surveys | each | Dec–Feb | Once | EP/XT Appendix A: Census, p. 2, "Browse Utilization Surveys"; PWD-885, p. 9 | Changed: window Jan–Dec to Dec–Feb. All seven guidelines: "Annually (normally during the winter)". Winter is taken as Dec–Feb. |
| `nongame_species_surveys` | Nongame and protected species surveys | each | Jan–Dec | Once | EP/XT Appendix A: Census, p. 2, "Census of Endangered, Threatened, or Protected Wildlife" and "Census and Monitoring of Nongame Wildlife Species" | No TPWD default: "regular, periodic counts", with no window or frequency. |
| `camera_survey` | Game-camera survey | each | Aug–Sep | Once | EP/XT Appendix A: Census, p. 1, "... Photo Stations"; PWD-885, p. 10, "Remote detection (i.e., cameras)" | No TPWD default: TPWD lists cameras without a window. Calendar window kept (Q34); see the differences list. |

## Changes in version 2

| Key | Field | Version 1 | Version 2 | TPWD |
| --- | --- | --- | --- | --- |
| `cowbird_control` | window | Jan–Dec | Mar–May | Every guideline's cowbird appendix: "It is suggested that traps be operated from March 1 to May 31 ONLY." EP/XT Appendix Q, p. 3: "Traps are permitted to operate from March 1 to May 31." |
| `browse_surveys` | window | Jan–Dec | Dec–Feb | All seven guidelines, Appendix A: Census: "Annually (normally during the winter)". Winter is taken as Dec–Feb. |
| `stand_counts` | frequency | Once | 5 times a year | PWD-885, p. 9: "Stand counts of deer (5 one hour counts per stand required)". |
| `daylight_herd_composition` | frequency | Once | 3 times a year | All seven guidelines, Appendix A: Census: transects "run at least 3 times". Six of them (all but HPRP) also allow other methods reaching "at least 100 observations". |

Every practice also gets `tpwdRef` and one to three `references`.

## Changes in version 3

| Key | Field | Version 2 | Version 3 | Source |
| --- | --- | --- | --- | --- |
| `food_plots_warm_season` | window | Mar–May | Apr–May | The owner's decision of 2026-11-30 (Q34) to follow TPWD: EP/XT Appendix N, p. 4 (central Texas), "Most plantings should be made after April 15th". |

Version 3 also adds `"format": 1` to the file, which is not a data change.

## Changes in version 4

Version 4 (2026-12-02, S03-32 AC3) changes only `source`, which About
shows as the catalog's row (S03-20): it now names TPWD's documents with
their addresses and "retrieved 2026-11-30", and nothing meant for the
team. No practice changes, `format` stays 1, and no key is added or
removed (D13).

## Changes in version 5 (checked on 2026-12-10)

Version 5 (2026-12-10, S06-16) adds the two practices the annual report
form, PWD-888, has lines for and the catalog lacked. Each was checked on
2026-12-10 with the method at the top of this file, against TPWD's
documents retrieved that day: the seven complete guidelines and PWD-885
(table above), the EP/XT Appendix A: Supplemental Food, and the
Trans-Pecos Appendix A: Habitat Control
(https://tpwd.texas.gov/landwater/land/private/agricultural_land/tp2010/Appendix%20A%20Habitat%20Control.pdf).
`tool/catalog/check_links.dart` found all 19 addresses answering 200
without a redirect.

They are added at the end of the file, with new permanent keys (D6). No
existing key or entry changes, `format` stays 1, and `source` is
unchanged. The form's file names them in its two items' `catalogKeys`
(`habitat.fence_modification`, `food.transition_management`).

| Key | Name | Unit | Window | Frequency | TPWD source | Finding |
| --- | --- | --- | --- | --- | --- | --- |
| `fence_modification` | Fence modification | miles | Jan–Dec | Once | Trans-Pecos Appendix A: Habitat Control, p. 4, "Fence Modification"; PWD-885, p. 3 | Matches: "a minimum of 20% of the designated fencing must be modified annually", so once a year; no window. PWD-885 asks for "Miles of fencing that will be modified" and "Miles replaced", so miles. |
| `tame_grass_transition` | Transition management of tame grass monocultures | acres | Jan–Dec | Once | EP/XT Appendix A: Supplemental Food, p. 3, "Transition Management of Tame Grass Monocultures"; PWD-885, p. 7 | Matches: "A minimum of 25 percent of the designated area must be treated annually to qualify", so once a year, in acres; no window. |

Noted, without changing the defaults:

- **Fence modification is described only in the Trans-Pecos edition**
  (complete PDF, pp. 42, 48 and 51): under Habitat Control, and again,
  "identical", under Supplemental Water and Supplemental Food, where it
  "can not qualify under more than one Activity". The other six editions
  name it only in Appendix C's plan overview ("HC: Fence Modification",
  "SF: Fence Modification"). PWD-885 and PWD-888 put it under Habitat
  Control, and so does the catalog.
- **Fence modification's intensity:** "a 100-yard gap installed for every
  ½ mile of net-wire fence that exists within the range of the target
  species" (pronghorn antelope and bighorn sheep), and "A fence
  modification project will qualify for 5 years". The catalog has no
  intensity field (LOG-13 is Later).
- **Tame grass transition:** the six other editions say "Annually
  overseed improved grass pastures with locally adapted legumes (e.g.,
  clovers, vetches, peas)", with the same 25 percent. High Plains and
  Rolling Plains head it "Transition of Improved Grass Monocultures"
  (complete PDF, p. 52) and add Texas Tech Management Note No. 15 for CRP
  lands. No edition gives a planting window for it, so Jan–Dec stands;
  Appendix N's September and October planting is for food plots.

## Changes in version 10 (2026-12-29)

Versions 6 to 9 (S08-9, S11-4, S12-1, S13-2) add words, help and places to
the practices and change no unit, window or frequency. Version 10 (S17-4)
adds one practice at the end of the file, with a new permanent key (D6). No
existing key or entry changes, and `source` is unchanged. PWD-888's and
PWD-885's items for nongame census (`census.nongame`) name it in their
`catalogKeys`.

| Key | Name | Unit | Window | Frequency | TPWD source | Finding |
| --- | --- | --- | --- | --- | --- | --- |
| `nest_box_checks` | Nest box checks | each | Feb–Jul | Ongoing | EP/XT Appendix A: Census, p. 2, "Census and Monitoring of Nongame Wildlife Species" | No TPWD default: "regular, periodic counts", with no window or frequency. February to July is the app's starter default. |

TPWD's text, read on 2026-12-20, doesn't name nest box checks as a census
method, and no text read says whether a district accepts them
(`docs/design/nest-boxes.md`, sections 2 and 9).

## Notes kept out of practices.json

Version 3's `source` also said the following, which isn't for the About
screen. It is kept here:

- It is a starter catalog following TPWD's seven activities, checked on
  2026-11-30 against TPWD's Comprehensive Wildlife Management Planning
  Guidelines for each ecoregion, Appendix A of the Edwards Plateau and Cross
  Timbers & Prairies edition, and form PWD-885 (the documents above).
- Each practice's `tpwdRef` and `references` give its section.
- The review is this file, `docs/catalog/practices-review.md`.
- Check again against TPWD yearly (S02-3 AC4), with the method at the top
  of this file.
- Warm-season food plots' window, Apr–May, follows TPWD's Appendix N ("Most
  plantings should be made after April 15th"), by the owner's decision of
  2026-11-30 (Q34, S02-22 AC4; "Changes in version 3").

## Differences from the requirements' seasonal calendar

The owner decided each of these on 2026-11-30 (Q34), as the last column
says.

| Practice | Requirements | TPWD | Owner's decision |
| --- | --- | --- | --- |
| Prescribed burning | Dec–Mar | No fixed window: each plan gives its burn months (Appendix A, p. 2). The guidelines describe late-summer burns as well as winter ones. EP/XT p. 11: "A winter burn used to target certain evergreen trees or shrubs … is less likely to harm deciduous trees such as oaks than a late summer fire". EP/XT p. 119: "Summer burns are more effective at woody plant control but avoid burning during June and early July". GPM p. 113: in occupied prairie-chicken habitat, burning "should be completed by late February; however, when prairie chickens are absent, summer burns may be helpful". Summer burns fall outside Dec–Mar. | Keep Dec–Mar: TPWD gives no window. |
| Warm-season food plots | Mar–May | Appendix N, p. 4 (central Texas): "Most plantings should be made after April 15th. Some varieties of peas can be planted into mid-summer". So March and early April are earlier than TPWD advises there, and planting can go past May. | Adopt TPWD's timing: Apr–May from version 3. |
| Spotlight counts | Aug–Oct | Each guideline's Appendix F gives the yearly census period: EP/XT "August 1-October 15"; GPM "beginning on August 15th and continuing until bow season"; HPRP, PW, POBL and STX "August 1-September 15"; TP "late August, September and October", with post-season counts "in January". Appendix L (central Texas): "August, September and early October". In four ecoregions TPWD's period ends on September 15. | Keep Aug–Oct: TPWD's period varies by ecoregion. |
| Game-camera survey | Aug–Sep | TPWD gives no window for cameras. Appendix F's census periods (previous row) run into October in EP/XT, GPM and TP. | Keep Aug–Sep: TPWD gives no window. |

The other calendar practices have no TPWD window to compare:

- brush management;
- pre-fawning predator control;
- feral hog control (no season, which fits Jan–Dec);
- water source checks;
- nest boxes;
- harvest records, which TPWD collects from every harvested animal: deer,
  game birds and waterfowl.

Cool-season food plots match TPWD: "Fall planting of cool season annuals
should be conducted during September and October" (Appendix N, p. 4). EP/XT,
POBL and STX Appendix F say October.

## Ecoregion variations noted

The defaults stay, since none of these applies statewide.

- **Prescribed burning cycle** (Appendix A, Habitat Control):
  - EP/XT and POBL: 15% of the acreage over 7 years;
  - GPM: 33% annually in coastal marshes, 15% in wooded uplands and 20% in
    rangeland;
  - HPRP: 20% over 5 years for big game, 25% over 4 years for upland birds;
  - PW: 15% over 5 years;
  - STX: 3% annually;
  - TP: an 8 to 15 year cycle.
- **Spotlight counts:** TP asks that "at least 10% of the total acreage
  should be observed" instead of offering the 15-mile option.
- **Stand counts:** five guidelines (EP/XT, GPM, PW, POBL, STX) say "at
  least five separate, two hour counts". PWD-885 says "5 one hour counts per
  stand", which the catalog follows.
- **Hay meadows:** EP/XT says to postpone mowing "until after the peak of
  nesting/rearing period of birds and mammals (July 15)".
- **Half-cutting:** early in the growing season (EP/XT p. 90, TP p. 30).
- **Woody cover planting:** "Plant during March-April" (HPRP pp. 117 and
  125).
- **Fire ant control:** "during spring-fall" (EP/XT p. 121, Appendix J,
  "Nongame Wildlife Management Recommendations").

## Candidates to add

Practices TPWD describes that the catalog lacks. They are not added this
sprint.

- **Supplemental food:** "Transition Management of Tame Grass Monocultures"
  (EP/XT Appendix A: Supplemental Food, p. 3). Added in version 5 as
  `tame_grass_transition` (S06-16, "Changes in version 5").
- **Supplemental shelter:** bat boxes. TPWD's heading is "Nest Boxes, Bat
  Boxes", and the catalog's `nest_boxes` names only nest boxes.
- **Supplemental water:** roof rainwater harvesting (part of
  "Well/Troughs/Windmill Overflow/Other").
- **Census, "Miscellaneous Counts"** (Appendix A: Census, p. 2):
  - time/area counts;
  - roost counts;
  - songbird transects and counts;
  - quail call and covey counts;
  - point counts;
  - drift fences and pitfall traps;
  - small mammal traps;
  - bat census.
- **Census, from PWD-885** (p. 10): Hahn (walking) lines and booming ground
  counts.

## Links

Each practice links to the Appendix A section that covers it, as a PDF page
of the EP/XT edition. Where TPWD has a more specific appendix or page, it is
linked too, for example Appendix L for spotlight counts and "Wild Pigs" for
feral hogs. Most practices also link the agricultural appraisal page, which
lists the guidelines for every ecoregion.

TPWD has no statewide edition. So the first link is the EP/XT one, and the
agricultural appraisal page leads to the property's own ecoregion. Links
chosen by the property's ecoregion would be an ecoregion-specific default,
which S02-3 leaves out.
