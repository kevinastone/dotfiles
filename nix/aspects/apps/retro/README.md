# Retro Gaming & ROM Management (`retro-manage`)

This aspect configures **ES-DE** (running inside **Cage** on `tty1`), **RetroArch** with pinned libretro cores, and the **`retro-manage`** CLI for curating ROMs, compressing disc images, and scraping artwork/gamelists directly on the host.

## Directory Layout

All persistent game data lives under `/opt/retro` (backed up via `rclone-backup`):

| Path | Managed By | Purpose |
| --- | --- | --- |
| `/opt/retro/roms/<system>` | `es-de.nix` | Curated ROMs (matches system names in [`_systems.nix`](./_systems.nix)) |
| `/opt/retro/bios` | `retroarch.nix` | RetroArch `system_directory` (BIOS files, MAME samples) |
| `/opt/retro/saves` | `retroarch.nix` | Per-game battery/memory card saves (sorted by core) |
| `/opt/retro/states` | `retroarch.nix` | Save states (sorted by core) |
| `/opt/retro/media/<system>` | `es-de.nix` | ES-DE scraped artwork & preview videos (`MediaDirectory`) |
| `/opt/retro/gamelists/<system>` | `es-de.nix` | ES-DE `gamelist.xml` files (symlinked from `~/ES-DE/gamelists`) |
| `/opt/retro/dats` | `manage.nix` | Official DAT/XML files used by `igir` for verification |

Scratch directories live outside `/opt/retro` so `rclone-backup` doesn't upload raw archives or duplicate scraper caches:

- `~/retro-incoming` — default input folder for raw/unverified ROM downloads
- `~/.cache/skyscraper` — persistent Skyscraper cache (allows instant gamelist/media regeneration without re-scraping)

______________________________________________________________________

## `retro-manage` CLI

Run `retro-manage --help` or `retro-manage <subcommand> --help` on the host for full flag details.

### 1. Check Status

```sh
retro-manage status
```

Prints disk usage for each `/opt/retro/*` directory plus per-system ROM counts and sizes.

### 2. Fetch Archives into `~/retro-incoming` (`aria2c`)

```sh
# Download a direct URL, magnet link, or local .torrent file into ~/retro-incoming
retro-manage fetch /path/to/archive.torrent
retro-manage fetch https://example.com/homebrew-pack.zip --output ~/retro-incoming/nes

# Or define reusable aliases via sops-nix in sources.sops.yaml (linked to ~/.config/retro-manage/sources.yaml):
#   sops nix/aspects/apps/retro/sources.sops.yaml
#   fbneo: "https://..."
retro-manage fetch --list
retro-manage fetch fbneo
retro-manage fetch nes snes gba
```

### 3. Download Official DAT Files

```sh
# Download DATs for all 24 configured systems into /opt/retro/dats/
retro-manage dats

# Download DATs for one or more systems
retro-manage dats snes
retro-manage dats nes snes arcade
```

DAT URLs are defined alongside each system in [`_systems.nix`](./_systems.nix) (MAME for `arcade`, FBNeo for `neogeo`, No-Intro for cartridge consoles, Redump for disc consoles).

### 4. Compress Disc Images to `.chd` (Optional)

For disc-based systems (`psx`, `saturn`, `dreamcast`, `segacd`, `pcengine`), compress `.cue`/`.gdi` dumps into single-file `.chd` archives before curating:

```sh
# Recursively scan ~/retro-incoming (or pass a custom path)
retro-manage chd
retro-manage chd /path/to/psx-dumps
```

Existing `.chd` files are skipped automatically.

### 5. Verify & Curate ROMs (`igir`)

```sh
# Dry-run against the DAT without writing files
retro-manage curate snes --dry-run

# Copy verified 1G1R ROMs from ~/retro-incoming -> /opt/retro/roms/<system>
retro-manage curate snes
retro-manage curate nes snes gba --verify

# Move instead of copy, or specify a custom input directory / DAT
retro-manage curate psx --move
retro-manage curate arcade --input /opt/retro/roms/arcade --dry-run
retro-manage curate arcade --dat /opt/retro/dats/fbneo.dat
```

Default 1G1R filtering:

- Prefers English (`EN`) and region priority `USA,WORLD` (excluding Europe-only and non-English / Japan-only releases on console/handheld systems)
- Excludes BIOS, devices, unlicensed, demos, betas, protos, and samples
- For `arcade` and `fbneo`, excludes mahjong, quiz, casino, poker, pachinko, hanafuda, shogi, trivia, and tabletop/gambling titles
- Uses `--merge-roms fullnonmerged` for `arcade`, `fbneo`, and `neogeo` so every `.zip` is self-contained (including required BIOS/device files)
- Pass `--filter <file>` to restrict to a custom regex/title allowlist (one pattern per line), or `--no-1g1r` to disable filtering

### 6. Clean Existing ROMs In-Place (`clean`)

To audit and deduplicate an existing `/opt/retro/roms/<system>` directory (e.g. stripping clones, betas, and unverified ROMs from your current library):

```sh
# Audit existing ROMs against the DAT without modifying anything
retro-manage clean arcade --dry-run
retro-manage clean --all --dry-run

# Build clean 1G1R sets and swap them in (keeps originals at /opt/retro/roms/<system>.bak)
retro-manage clean arcade
retro-manage clean nes snes gba
```

Once you've verified everything launches in ES-DE, delete `/opt/retro/roms/<system>.bak`.

### 7. Fast Boxart & Screenshots (`libretro-thumbnails`)

For console and handheld systems curated with No-Intro/Redump DATs, `thumbnails` downloads matching `covers`, `screenshots`, and `titlescreens` directly from `github.com/libretro-thumbnails` into `/opt/retro/media/<system>/` in parallel (no account or rate limits, skips existing files):

```sh
# Fetch covers, screenshots, and title screens for one or more systems
retro-manage thumbnails nes snes gba

# Fetch for all supported non-empty systems under /opt/retro/roms
retro-manage thumbnails --all

# Fetch only covers and screenshots
retro-manage thumbnails --all --types covers,screenshots
```

*(For `arcade`, `fbneo`, and `neogeo`, use `retro-manage scrape <system> --source arcadedb` instead.)*

### 8. Scrape Full Metadata & Videos (`Skyscraper`)

```sh
# Scrape one or more systems from ScreenScraper and generate ES-DE media + gamelist.xml
retro-manage scrape snes
retro-manage scrape nes snes gba --videos

# Scrape all non-empty systems under /opt/retro/roms
retro-manage scrape --all --videos

# Use an alternate source (screenscraper, arcadedb, thegamesdb, mobygames)
# Note: arcadedb defaults to --threads 1 to avoid rate-limit connection resets
retro-manage scrape arcade --source arcadedb
retro-manage scrape arcade --source thegamesdb --threads 2

# Rebuild gamelist.xml and media from local cache without hitting the network
retro-manage scrape snes --regenerate-only
```

Each scrape run finishes with a matched/unmatched summary and points to Skyscraper's skipped-ROM list (`~/.skyscraper/skipped-<platform>-<source>.txt` and `skipped-<platform>-cache.txt`).

> **ScreenScraper credentials:** Managed declaratively via `sops-nix` in [`skyscraper.sops.yaml`](./skyscraper.sops.yaml) (`screenscraper_creds: "username:password"`). Edit with:
>
> ```sh
> sops nix/aspects/apps/retro/skyscraper.sops.yaml
> ```

### 9. Filter Gamelists (`filter`)

Mark unwanted games as `<hidden>true</hidden>` in `gamelist.xml` (non-destructive; all ROMs stay on disk):

```sh
# Curated allowlist mode: keep only Tiny Best Set: GO! titles (32/64/128GB tiers)
retro-manage filter --curated genesis --dry-run
retro-manage filter --curated --all
retro-manage filter --curated --set 64 --all

# Metadata mode (default: hide unrated, rating < 0.5, or Casino/Quiz/Board/Mahjong/etc.)
retro-manage filter --all --dry-run
retro-manage filter arcade --min-rating 0.6

# Unhide everything
retro-manage filter --all --reset
```

#### Custom Curation Overrides (`show` / `hide`)

Enable games outside Tiny Best Set (or hide ones you don't want) with layered overrides that persist across `retro-manage filter` runs:

- **Declarative:** [`curation.yaml`](./curation.yaml) (version-controlled in dotfiles)
- **Local host:** `/opt/retro/curation.yaml` (backed up by `rclone-backup`, managed via `show`/`hide`; takes precedence over declarative rules)

```sh
# Unhide game(s) immediately and save to /opt/retro/curation.yaml
retro-manage show snes "EarthBound" "Harvest Moon"

# Hide unwanted game(s) immediately and save to /opt/retro/curation.yaml
retro-manage hide snes "Some Unwanted Game"

# View all declarative + local overrides
retro-manage show --list
retro-manage show snes --list
```

### 10. Browse Gamelists (`gamelist`)

Inspect `gamelist.xml` entries as a Nushell table, interactive TUI browser, or CSV/JSON:

```sh
# Print visible games for a system as a formatted table (sorted by rating)
retro-manage gamelist snes --sort rating

# Open in Nushell's interactive table browser (hjkl / arrows, / to search, q to quit)
retro-manage gamelist snes --explore
retro-manage gamelist --all --explore

# Search across all systems, filter by publisher/genre, or inspect hidden games
retro-manage gamelist --all --search mario
retro-manage gamelist genesis --hidden --publisher "Electronic Arts" --search "NHL"
retro-manage gamelist genesis --hidden

# Export as CSV/JSON for external tools (qsv, jq, etc.)
retro-manage gamelist snes --format csv
```

______________________________________________________________________

## Typical End-to-End Workflow

```sh
# 1. Copy raw ROMs to ~/retro-incoming (e.g. via rsync/scp from your laptop)
# 2. Ensure DATs are downloaded
retro-manage dats snes

# 3. Compress disc dumps if applicable
retro-manage chd

# 4. Dry-run and curate
retro-manage curate snes --dry-run
retro-manage curate snes

# 5. Scrape metadata, artwork, and videos for ES-DE
retro-manage scrape snes --videos

# 6. Restart ES-DE to pick up new games (if running)
sudo systemctl restart cage-tty1

# 7. Back up /opt/retro when satisfied
rclone-backup
```

______________________________________________________________________

## Adding or Changing Systems & Cores

All systems, libretro cores, file extensions, and DAT URLs live in a single registry: [`_systems.nix`](./_systems.nix).

- [`retroarch.nix`](./retroarch.nix) automatically installs the deduplicated set of cores referenced by `_systems.nix`.
- [`es-de.nix`](./es-de.nix) automatically generates `ES-DE/custom_systems/es_systems.xml` from `_systems.nix`.
- [`manage.nix`](./manage.nix) automatically exports the DAT URL map to `retro-manage dats`.
