# Marching Band Ultimate

A browser-based marching band show builder and game-day simulator. [Play on GitHub Pages](https://america3.github.io/Marching-Band-Ultimate/) after the Pages deployment completes.

## What you can do

- Search the bundled directory of 138 FBS, 129 FCS, 160 Division II and 13,579 high-school programs, or enter any custom school name.
- Play on a retro pixel-art field with team-specific stadiums, school colors, mascots, abbreviations, and a live scoreboard. Switch between home and rival stadiums; high schools use shared stadium art.
- Build halftime shows: set your band size, choose and rename formations, drag pixel performers to edit drill, and play the show.
- Call generated band cues for stand tunes, kickoffs, defense, touchdowns, timeouts and halftime.
- Practice tempo, drill and game-day challenges in Band Camp.
- Autosave in your browser, save and restore a show, or export/import show files as JSON.

Web saves are separate from the native iOS project's save files. The website is static and needs no package install. Stadium artwork loads on demand from this repository's public GitHub raw files; a built-in retro field appears if the image is unavailable.

## Run locally

From the repository root, run:

```sh
python3 -m http.server 8000 --directory site
```

Then open `http://localhost:8000`.

To refresh the bundled school directory from the game data, run:

```sh
python3 Tools/export_web_school_directory.py
```

## Deploy

The [GitHub Pages workflow](.github/workflows/static.yml) publishes only `site/` when changes are pushed to `main`. Set **Settings → Pages → Build and deployment → Source** to **GitHub Actions** if it is not already set.
