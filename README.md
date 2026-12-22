# Marching Band Ultimate

A browser-based marching band show builder and game-day simulator. [Play on GitHub Pages](https://america3.github.io/Marching-Band-Ultimate/) after the Pages deployment completes.

## What you can do

- Search the bundled directory of 138 FBS, 129 FCS, 160 Division II and 13,579 high-school programs, or enter any custom school name.
- Build halftime shows: set your school colors and band size, choose and rename formations, drag performers to edit drill, and play the show.
- Call generated band cues for stand tunes, kickoffs, defense, touchdowns, timeouts and halftime.
- Practice tempo, drill and game-day challenges in Band Camp.
- Autosave in your browser, save and restore a show, or export/import show files as JSON.

Web saves are separate from the native iOS project's save files. The website is static and needs no package install or external service.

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
