# Neon Rift: the public website

The site for the tower defense game Neon Rift (iPhone), published with GitHub Pages at
<https://ftronnbe.github.io/neon-rift-public-web/>. The privacy policy the App Store and AdMob point to is
<https://ftronnbe.github.io/neon-rift-public-web/privacy.html>.

A plain static site: no build step, no framework, no cookies, no analytics. What is in the repository is what is served.

| File | What it is |
|---|---|
| `index.html` | The start page: the film, the situation beside the game in a phone, six screenshots, the badge |
| `privacy.html`, `terms.html`, `support.html` | The text pages. `privacy.html` must say what the game really does: change it with the game |
| `404.html` | GitHub Pages serves it for any unknown address (its links are absolute for that reason) |
| `styles.css`, `main.js` | One stylesheet, one script. The page reads without the script (stills instead of films) |
| `assets/` | Fonts (the game's own, WOFF2), pictures (WebP at 1x and 2x), films (HEVC and H.264) |
| `tools/` | How the assets are made from the game (below) |
| `.nojekyll` | Tells GitHub Pages to serve the files as they are |

The design follows the Purrmageddon site (purrmageddon.com): one long page in four parts, things floating on their own depth
as you scroll, the films paused when off screen, a still instead for reduced motion and data saver. All links are relative,
because the site lives in a folder (`/neon-rift-public-web/`), not at the root of a domain.

## GitHub Pages

Settings > Pages > Build and deployment: **Deploy from a branch**, branch **main**, folder **/ (root)**. A push to `main`
is live a minute later.

## Launch day

1. `main.js`: put the App Store address in `LINKS.ios` and set `LIVE.ios` to `true`. The badges then link, and "Coming soon
   to iPhone" becomes "Free on iPhone".
2. Add `<meta name="apple-itunes-app" content="app-id=...">` to every page's head, for Safari's banner.
3. `index.html`: the description still says "Coming soon".

## Rebuilding the assets

Everything comes out of the game's repository (`../TowerDefense`, Godot 4.7), so the site shows the game as it is.

```bash
tools/capture.sh        # records the films and takes the screenshots from the game into raw/ (not tracked; several GB)
```

```bash
tools/media.sh          # raw/*.avi -> assets/video (the film in two shapes, the gameplay in the phone)
```

```bash
python3 tools/build.py  # fonts, icon, towers, screenshots and the link preview -> assets/
```

Needs `godot`, `ffmpeg` (with libx264 and libx265), `cwebp`, and Python with Pillow and fontTools (with brotli).
`tools/capture.sh` opens game windows on the screen while it records, and puts a temporary `override.cfg` in the game's
folder for the size of the recording (it removes it again).

## Text

The studio is Flipware (Sweden) and the contact address on every page is the studio's. The fonts are Oxanium and Saira
Condensed, both under the SIL Open Font License. The App Store badge is Apple's own artwork.
