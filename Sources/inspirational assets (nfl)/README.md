# NFL Exhibition artwork

[OpenBowl by @JohnJailbreak](../../README.md) · [Reuse and optional credit](../../README.md#reuse)

[![Pittsburgh home field](Fields/NFL/AFC/North/Pittsburgh%20Steelers.png)](Fields/NFL)

Use [NFL.tsv](NFL.tsv) to look up each club's field, marks and colors. The team UID joins this gallery to [the rosters](TeamData/Players.csv). All 32 home fields are the original 1300 × 237 PNGs from the supplied December 18, 2026 display export. The export identifies RBC 27 build b90baa6457b8181f18d2307e68150a398fef1fce.

| Directory | Contents |
| --- | --- |
| [Fields](Fields) | AFC and NFC home fields, neutral championship turf, rain and snow |
| [Logos](Logos) | Team logos, end zones and league and conference marks |
| [Uniforms](Uniforms/NFL) | 32 preview strips, with one 16 × 16 pose for each of 186 [palettes](TeamData/Uniforms.csv) |
| [Scoreboards](Scoreboards) | CBS and pro ESPN layers plus [288 illustrated states](Scoreboards/NFL/Rendered) for CBS, ESPN and FOX |
| [Interface](Interface/Playoffs) | Postseason icons |
| [TeamData](TeamData) | Opening roster, team information and uniforms. Each club has 24 players. |

## How the app uses the files

The app reads NFL.json and copies the Fields, Logos, Uniforms, CBS and pro ESPN resource folders. It renders the live clock, possession, down, scores and timeouts in Swift. The rendered examples, indexes, CSVs and playoff icons stay outside the app. The [shared gallery](../inspirational%20assets) holds the common sprites, atlases, crowd and controls.

A standard field needs no repainting. For the Super Bowl the game starts with the shared NFL field. The home end zone rotates 180 degrees at (50, 33), the away end zone starts at (1151, 33) and the league mark starts at (602, 69). Stadium lighting, game overlays, players and animated sidelines are separate from the original artwork.

[Field hashes](Indexes/fields.tsv) use paths relative to Fields. [Source hashes](Indexes/sources.tsv) identify the original PNGs. [Pixel hashes](pixels.tsv) cover this folder's PNGs as row-major RGBA bytes. [Uniform offsets](Indexes/uniforms.tsv) use coordinates within each team's preview strip. The simulator checks all 32 bundled field files together in ascending UID order.

Artwork, club marks and names belong to their respective owners. This is an unofficial offline project.
