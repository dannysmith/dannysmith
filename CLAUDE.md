# GitHub Profile README - Claude Code instructions

## README Structure
- **Banner** - Light and dark versions, chosen by the visitor's GitHub theme
- **Intro** - Brief bio with links to website/betterat.work
- **Project cards** - Two-column table: Astro Editor, Taskdn, Tauri Template and tools.danny.is. Descriptions and star counts are text, the rest is an image.
- **Smaller Things** - One-line links to other projects
- **Elsewhere** - Three-column table of links (website, socials, other)
- **Latest** - Auto-updated three-column table (releases, writing, notes) with `<!-- marker -->` comments

## Auto-Update Script
`update-readme.sh` runs daily via GitHub Action. Edit `RELEASES_FROM` and `STARS_FROM` at the top to change which projects' latest releases and star counts are shown. Content between `<!-- X starts -->` and `<!-- X ends -->` markers is replaced, as are star counts between `<!-- stars:repo -->` and `<!-- /stars -->`. If a lookup fails, the script exits without changing the README.

## Artwork
The banner and cards in `images/` are generated: don't edit them by hand. Edit `artwork/index.html` and `style.css`, then run `bun run render` in `artwork/` on a Mac and commit the results. Source screenshots, icons and fonts are in `artwork/assets/` and `artwork/fonts/`.
