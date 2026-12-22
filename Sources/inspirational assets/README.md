# The art of Heisman 27

[OpenBowl by @JohnJailbreak](../../README.md) · [Reuse and optional credit](../../README.md#reuse)

Browse the artwork behind the offline game. All images here open outside Xcode. The app uses its own resource banks and Swift data, so changing a file in this gallery has no effect on gameplay.

[![Florida State field](Fields/FBS/ACC/Florida%20State.png)](Fields/FBS/ACC/Florida%20State.png)

### Find an asset

| Collection | What's inside |
| --- | --- |
| [Home fields](Fields) | All 427 schools in [FBS](Fields/FBS), [FCS](Fields/FCS) and [Division II](Fields/D2). Use the [field index](Fields/index.tsv) for the team ID, exact dimensions and reference pixel hash. |
| [Rivalries](Fields/Rivalries) · [Neutral and postseason](Fields/Neutral%20and%20Postseason) · [Shared](Fields/Shared) | Special venues, high school and bowl art. [Rain](Fields/rain_overlay.png) and [snow](Fields/snow_overlay.png) are separate layers. |
| [Logos](Logos) | 435 source PNGs, six additional [WebP originals](Logos/WebP) with [decoded PNGs](Logos/Decoded), the [college sheet](Logos/College%20marks.png) and [end zones](Logos/End%20zones). |
| [Uniforms](Uniforms) · [Helmets](Helmets) · [Overlay assignments](Helmets/helmet.csv) | 2,986 college combinations and 54,316 high school combinations. Open the [Florida State strip](Uniforms/FBS/35-Florida-State.png) to see how the variants are arranged. |
| [Sprite frames](Sprites) · [Original sheets](Atlases) | 1,324 frames across 408 named sprites. [Frame data](Atlases/frames.json) records the original rectangles, offsets and origins. Six other atlas entries are in [Other](Atlases/Other). |
| [Interface](Interface) · [Scoreboards](Scoreboards) · [Crowd](Crowd) | Menu art, field controls, score graphics and crowd layers. |
| [Type](Type) · [Audio](Audio) | Fonts, lettering and 25 Ogg audio files. |

### Reading a uniform

The game builds uniforms by replacing colors on a shared player sprite. The [college](Uniforms/College-index.tsv) and [high school](Uniforms/High-school-index.tsv) tables pair each uniform with its PNG path and the top-left pixel of a 16 × 16 standing pose. Read the six-digit values as RGB hex. The 25 low bits of the helmet pattern map to a 5 × 5 grid, starting at the upper left. Import these columns as text to keep leading zeroes.

The strips are generated previews of that pose with one skin tone. Use the original [college](Uniforms/College.tsv) and [Division II](Uniforms/Division%20II.tsv) rows and the sprite sheets for other poses. The high school combinations come from the offline team's colors.

### Pixel checks

[The PNG inventory](pixels.tsv) lists dimensions and the SHA-256 digest of each decoded image in row-major RGBA byte order. The 484 indexed fields and overlays are checked against separate reference hashes. Sprite crops retain their source pixels and sit at the original offsets on transparent canvases. Use nearest-neighbor scaling at whole multiples to inspect them.

From the repository root, run `python3 -m pip install Pillow` and `python3 Tools/export_artwork.py` to rebuild the derived images and indexes. The tool reads the included source artwork and app data, so it needs no external game download. A round trip checks preservation of pixels, including transparent RGB. The inventory documents the renders and does not certify every frame against a recording.

### Credits and use

See the [project credits](../../README.md#credits). This folder contains reference material from RBC 27 and its contributors. Artwork, music, typefaces and school marks remain with their respective owners. See [reuse](../../README.md#reuse) for the scope of the project license.
