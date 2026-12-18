# Species file review against TPWD (S07-2)

Checked by the developer on 2026-12-12 for S07-2 AC7. It checks each of the
32 species in `app/assets/catalog/species.json` (version 1) against a Texas
Parks and Wildlife Department (TPWD) page, as `practices-review.md` does for
the practices. The list itself is the census design's (6.2), which the owner
accepted as proposed (O81), with the architect's answers of 2026-12-12 to
Q251 and Q253 (each word written out, a `singular` for each species and
class, "gray foxes", the sandhill crane in `gameBird`, and the groups'
`formBox`); the owner reviews it on the phone before v0.7.0 ships. Check again when the file's `version` goes up.

How the check was made: each page below was downloaded from tpwd.texas.gov
with `curl` into a scratch folder outside the repository, read as untrusted
data (its HTML tags stripped with a short Python script run with `-I`;
nothing in it run), and never committed. Each species' name was looked up
in the pages' text. Several addresses tried for TPWD's per-species pages
(white-tailed deer, turkey, quail, dove, gray fox) give "not found" or
redirect to an unrelated page, so the hunting regulations ("Outdoor Annual") are the main source, with the
wildlife fact sheets where TPWD still has one.

## TPWD pages consulted

All retrieved on 2026-12-12.

| Short name | Page | URL |
| --- | --- | --- |
| OA seasons | Outdoor Annual, Seasons by Animal & Category (lists Game Animals, Upland Game Birds, Migratory Game Birds and Other Animals) | https://tpwd.texas.gov/regulations/outdoor-annual/hunting/seasons/statewide/ |
| OA animal | Outdoor Annual, one page per animal: `white-tailed-deer`, `mule-deer`, `pronghorn`, `javelina`, `turkey` ("Wild Turkey"), `quail`, `dove`, `duck`, `goose`, `sandhill-crane`, `squirrel`, `rabbits-and-hares` | https://tpwd.texas.gov/regulations/outdoor-annual/regs/animals/ (then the name, e.g. `white-tailed-deer`) |
| OA definitions | Outdoor Annual, General Regulations, Definitions ("Upland game bird", "Waterfowl", "Buck deer") | https://tpwd.texas.gov/regulations/outdoor-annual/hunting/general-regulations/definitions |
| OA nongame | Outdoor Annual, Nongame & Other Regulations ("Exotic Animals and Fowl", "Feral Hogs and Coyotes", "Nongame Animals", "Protected Birds") | https://tpwd.texas.gov/regulations/outdoor-annual/hunting/nongame-and-other-species |
| OA furbearers | Outdoor Annual, Fur-bearing Animal Regulations, Definitions | https://tpwd.texas.gov/regulations/outdoor-annual/hunting/fur-bearing-animal-regulations/definitions |
| Fact sheets | Wildlife Fact Sheets (index; each sheet is `species/<code>/`) | https://tpwd.texas.gov/huntwild/wild/species/ |
| Turkey in Texas | TPWD Game Management, Turkey in Texas | https://tpwd.texas.gov/huntwild/wild/game_management/turkey/ |
| Wild Pigs | Wild Pigs (nuisance species) | https://tpwd.texas.gov/huntwild/wild/nuisance/feral_hogs/ |

What these say about the groups:

- **OA seasons** lists the game animals as Javelina, Mule Deer, Pronghorn,
  Squirrel and White-tailed Deer; the upland game birds as Chachalaca,
  Pheasant, Quail and Turkey; the migratory game birds as Common Snipe, Dove,
  Duck, Goose, Rails, Gallinules & Moorhens, Sandhill Cranes, Teal and
  Woodcock; and Rabbits & Hares under Other Animals.
- **OA definitions:** "Upland game bird: Wild turkey, wild grouse, wild
  prairie chickens, wild pheasants of all varieties, wild partridge, wild
  bobwhite quail, wild scaled quail, wild Mearn's quail, wild Gambel's
  quail, chachalacas." "Waterfowl: Ducks (including teal), geese,
  mergansers, and coots. Does not include Sandhill Crane."
- **OA nongame:** "An exotic animal is any animal that is not indigenous to
  Texas, including but not limited to aoudad sheep, axis deer, elk, sika
  deer, fallow deer, red deer, and blackbuck and nilgai antelope."
  "Nongame Animals: Includes, but is not limited to, the following:
  Armadillos, Bobcats, Coyotes, Flying squirrels, Frogs, Ground squirrels,
  Mountain lions, Porcupines, Prairie dogs, Rabbits and Hares, Turtles
  (freshwater)." A heading "Feral Hogs and Coyotes". "All indigenous birds
  (including, but not limited to, raptors and songbirds) are protected".
- **OA furbearers:** "Fur-bearing Animals: Badger, beaver, fox, mink,
  muskrat, nutria, opossum, otter, raccoon, ring-tailed cat, skunk and civet
  cat (spotted skunk). Coyotes and Bobcats are not classed as fur-bearing
  animals".

## Species

"Matches" means TPWD uses the file's name (capitals aside: TPWD capitalizes
every word of a species' name, the app capitalizes the first, as the
practices do). The group is the file's; it says how the app counts the
species (its label set, herd figures, harvest fields and the form's box), not
how the law classes it.

| Key | File's name (singular, plural) | Group | TPWD's name, and where | Finding |
| --- | --- | --- | --- | --- |
| `white_tailed_deer` | White-tailed deer (white-tailed deer, white-tailed deer) | `deer`, listed | "White-tailed Deer" (OA seasons, OA animal `white-tailed-deer`) | Matches |
| `mule_deer` | Mule deer (mule deer, mule deer) | `deer` | "Mule Deer" (OA seasons, OA animal `mule-deer`) | Matches |
| `axis_deer` | Axis deer (axis deer, axis deer) | `deer` | "axis deer", an exotic animal (OA nongame) | Matches. Note 1 |
| `fallow_deer` | Fallow deer (fallow deer, fallow deer) | `deer` | "fallow deer", an exotic animal (OA nongame) | Matches. Note 1 |
| `sika_deer` | Sika deer (sika deer, sika deer) | `deer` | "sika deer", an exotic animal (OA nongame) | Matches. Note 1 |
| `pronghorn` | Pronghorn (pronghorn, pronghorn) | `hoofed` | "Pronghorn" (OA seasons, OA animal `pronghorn`; fact sheet `prong/`) | Matches |
| `javelina` | Javelina (javelina, javelinas) | `hoofed` | "Javelina" (OA seasons, OA animal `javelina`) | Matches |
| `aoudad` | Aoudad (aoudad, aoudad) | `hoofed` | "aoudad sheep", an exotic animal (OA nongame) | Matches; TPWD adds "sheep", the file keeps the design's shorter name |
| `blackbuck` | Blackbuck (blackbuck, blackbuck) | `hoofed` | "blackbuck ... antelope", an exotic animal (OA nongame) | Matches |
| `nilgai` | Nilgai (nilgai, nilgai) | `hoofed` | "nilgai antelope", an exotic animal (OA nongame) | Matches |
| `feral_hog` | Feral hog (feral hog, feral hogs), listed | `hog` | "Feral Hogs" (OA nongame's heading "Feral Hogs and Coyotes"); "Wild Pigs", with "Coping with Feral Hogs" (Wild Pigs) | Matches |
| `rio_grande_turkey` | Rio Grande turkey (Rio Grande turkey, Rio Grande turkeys), listed | `turkey` | "Rio Grande wild turkeys" (Turkey in Texas); "Wild Turkey" (OA animal `turkey`) | Matches; TPWD adds "wild". Note 2 |
| `eastern_turkey` | Eastern turkey (eastern turkey, eastern turkeys) | `turkey` | "Eastern Wild Turkey", "eastern turkeys" (Turkey in Texas) | Matches; the plural is lower case as TPWD writes "eastern turkeys" in a sentence. Note 2 |
| `bobwhite_quail` | Bobwhite quail (bobwhite quail, bobwhite quail), listed | `gameBird` | "Bobwhite quail" (OA animal `quail`); "wild bobwhite quail", an upland game bird (OA definitions) | Matches |
| `scaled_quail` | Scaled quail (scaled quail, scaled quail) | `gameBird` | "Scaled quail (blue quail)" (OA animal `quail`); "wild scaled quail" (OA definitions) | Matches |
| `mourning_dove` | Mourning dove (mourning dove, mourning doves), listed | `gameBird` | "Mourning Dove" (OA animal `dove`) | Matches |
| `white_winged_dove` | White-winged dove (white-winged dove, white-winged doves) | `gameBird` | "White-winged Dove" (OA animal `dove`) | Matches |
| `ducks` | Ducks (duck, ducks) | `waterfowl` | "Duck" (OA seasons, OA animal `duck`); "Waterfowl: Ducks (including teal) ..." (OA definitions) | Matches; one entry for every duck, as the design has it |
| `geese` | Geese (goose, geese) | `waterfowl` | "Goose" (OA seasons, OA animal `goose`); "geese" (OA definitions) | Matches; one entry for every goose |
| `sandhill_crane` | Sandhill crane (sandhill crane, sandhill cranes) | `gameBird` | "Sandhill Crane" (OA animal `sandhill-crane`); a migratory game bird, and "Waterfowl ... Does not include Sandhill Crane" (OA definitions) | Matches. The design had it in `waterfowl`; the file follows TPWD (note 3) |
| `coyote` | Coyote (coyote, coyotes), listed | `predator` | "Coyotes", a nongame animal (OA nongame); fact sheet "Coyote" (`coyote/`) | Matches |
| `bobcat` | Bobcat (bobcat, bobcats) | `predator` | "Bobcats", a nongame animal (OA nongame); fact sheet "Bobcat" (`bobcat/`) | Matches |
| `gray_fox` | Gray fox (gray fox, gray foxes) | `predator` | "fox", a fur-bearing animal (OA furbearers). No TPWD gray fox fact sheet was found (the addresses tried redirect); the fact sheets' index lists "Swift Fox" only | Name not found on a current TPWD page; kept as the design's (the common name in Texas). Note 4 |
| `raccoon` | Raccoon (raccoon, raccoons) | `predator` | Fact sheet "Common Raccoon" (`raccoon/`); "raccoon", a fur-bearing animal (OA furbearers) | Matches; TPWD's sheet adds "Common" |
| `striped_skunk` | Striped skunk (striped skunk, striped skunks) | `predator` | Fact sheet "Striped Skunk" (`skunk/`); "skunk", a fur-bearing animal (OA furbearers) | Matches |
| `mountain_lion` | Mountain lion (mountain lion, mountain lions) | `predator` | Fact sheet "Mountain Lion" (`mlion/`); "Mountain lions", a nongame animal (OA nongame) | Matches |
| `cottontail_rabbit` | Cottontail rabbit (cottontail rabbit, cottontail rabbits) | `smallGame` | Fact sheet "Desert Cottontail" (`cotton/`); "Rabbits & Hares" (OA seasons, OA animal `rabbits-and-hares`) | Matches as a common name for Texas's cottontails; TPWD's sheet is for the desert cottontail. Note 5 |
| `black_tailed_jackrabbit` | Black-tailed jackrabbit (black-tailed jackrabbit, black-tailed jackrabbits) | `smallGame` | Fact sheet "Black-tailed Jackrabbit" (`rabbit/`) | Matches. Note 5 |
| `fox_squirrel` | Fox squirrel (fox squirrel, fox squirrels) | `smallGame` | Fact sheet "Eastern Fox Squirrel" (`easternfoxsquirrel/`); "Squirrel", a game animal (OA seasons, OA animal `squirrel`) | Matches; TPWD's sheet adds "Eastern" |
| `nine_banded_armadillo` | Nine-banded armadillo (nine-banded armadillo, nine-banded armadillos) | `nongame` | Fact sheet "Nine-banded Armadillo" (`dillo/`); "Armadillos", a nongame animal (OA nongame) | Matches |
| `virginia_opossum` | Virginia opossum (Virginia opossum, Virginia opossums) | `nongame` | Fact sheet "Virginia Opossum" (`oposum/`); "opossum", a fur-bearing animal (OA furbearers) | Matches. Note 6 |
| `songbirds` | Songbirds (songbird, songbirds) | `nongame` | "songbirds", among the protected indigenous birds (OA nongame) | Not a species: a group for counting songbirds together, as the design has it. TPWD uses the word |

## Notes

1. **Exotic deer in the `deer` group.** TPWD classes axis, fallow and sika
   deer as exotic animals, not game animals. The file puts them in `deer` as
   the design does, so they take a buck, doe and fawn count, antler measures
   and lactation, and the herd figures are worked out for each deer species
   counted (design 6.3), never mixed with white-tailed deer. TPWD's spotlight
   method (Appendix L) is written for white-tailed deer; the figures for the
   exotic deer use the same arithmetic. Nothing changes in the file.
2. **Turkeys and the "Game birds" box (Q253).** TPWD's definitions list
   "Wild turkey" first among the upland game birds. The architect answered
   Q253 the same way (2026-12-12): the `turkey` group's `formBox` is
   `gameBirds`, as are `gameBird`'s and `waterfowl`'s; `deer`'s is `deer`;
   the other six groups have none.
3. **Sandhill crane in `gameBird`.** Design 6.2 put it in `waterfowl`.
   TPWD's definition of waterfowl leaves it out ("Does not include Sandhill
   Crane"); it is a migratory game bird with its own season. The architect
   moved it to `gameBird` (Q251, 2026-12-12) and the file has it there.
   Both groups count with `count` and check the "Game birds" box, so no
   figure, form item or CSV value differs.
4. **Gray fox.** No current TPWD page consulted names the gray fox: the
   fact sheet addresses tried redirect, and the furbearer rules say "fox". The name is the
   species' common name and is kept.
5. **Rabbits and hares.** TPWD's regulations class rabbits and hares as
   nongame animals (OA nongame), not game. The file's `smallGame` group
   follows the design; it says how the app counts them (`count`), not their
   legal status.
6. **Furbearers in `predator` and `nongame`.** TPWD classes the raccoon, the
   foxes, the skunks and the opossum as fur-bearing animals. The file's
   groups follow the design; none changes a figure or a form item.

No species was added, removed or renamed, and every key is the design's.
One species changed group (the sandhill crane, note 3).
