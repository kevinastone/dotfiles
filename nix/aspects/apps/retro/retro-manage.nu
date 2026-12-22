#!/usr/bin/env nu

def retro-dir []: nothing -> string {
    $env.RETRO_DATA_DIR? | default "/opt/retro"
}

def incoming-dir []: nothing -> string {
    $env.HOME | path join "retro-incoming"
}

# Manage ROMs, CHD compression, and ES-DE metadata scraping on sprite
def main [] {
    print (help main)
}

# Show ROM counts and disk usage under /opt/retro
def "main status" [] {
    let base = (retro-dir)
    let roms_dir = $base | path join "roms"

    print $"Retro data root: ($base)"
    print ""

    let dirs = (["bios" "dats" "gamelists" "media" "roms" "saves" "states"]
        | each {|name|
            let p = $base | path join $name
            let size = if ($p | path exists) {
                (^du -sh $p | split row "\t" | first)
            } else {
                "-"
            }
            {directory: $name size: $size}
        })
    print ($dirs | table)

    if ($roms_dir | path exists) {
        let systems = (ls $roms_dir
            | where type == dir
            | sort-by name
            | each {|row|
                let files = try { ls $row.name | where type == file | length } catch { 0 }
                let size = (^du -sh $row.name | split row "\t" | first)
                {system: ($row.name | path basename) files: $files size: $size}
            })

        if ($systems | is-not-empty) {
            print ""
            print ($systems | table)
        }
    }
}

def sources-file []: nothing -> string {
    $env.HOME | path join ".config" "retro-manage" "sources.yaml"
}

# Download a URL, magnet link, local .torrent file, or configured alias into ~/retro-incoming using aria2c
def "main fetch" [
    source?: string # Alias from ~/.config/retro-manage/sources.yaml, HTTP/HTTPS URL, magnet URI, or local .torrent path
    --output (-o): path # Destination directory (defaults to ~/retro-incoming)
    --seed-time: int = 0 # Minutes to seed after torrent download completes (0 = exit immediately)
    --list (-l) # List configured source aliases
] {
    let cfg = (sources-file)
    let aliases = if ($cfg | path exists) { open $cfg } else { {} }

    if $list or ($source == null) {
        if ($aliases | is-empty) {
            print $"No aliases configured. Add `alias: \"url\"` entries via `sops nix/aspects/apps/retro/sources.sops.yaml`."
        } else {
            print (
                $aliases
                | transpose alias target
                | sort-by alias
                | table
            )
        }
        return
    }

    let is_alias = $source in ($aliases | columns)
    let resolved = if $is_alias {
        let target = $aliases | get $source
        print $"Resolved alias '($source)' -> ($target)"
        $target
    } else if ($source | str starts-with "http://") or ($source | str starts-with "https://") or ($source | str starts-with "magnet:") or ($source | path exists) {
        $source
    } else {
        error make {
            msg: $"Unknown source or alias '($source)'. Add it to ($cfg) or pass a valid URL, magnet URI, or file path."
        }
    }

    let out_dir = if $output != null {
        $output
    } else if $is_alias {
        (incoming-dir) | path join $source
    } else {
        (incoming-dir)
    }
    mkdir $out_dir

    let args = [
        "--continue=true" $"--dir=($out_dir)"
        $"--seed-time=($seed_time)"
        "--summary-interval=10" $resolved
    ]

    print $"Fetching into ($out_dir)..."
    ^aria2c ...$args
}

# Download official DAT files into /opt/retro/dats/
def "main dats" [
    system?: string # Optional system name (downloads all configured systems if omitted)
] {
    let dats_file = $env.RETRO_DATS_FILE? | default ""
    if ($dats_file | is-empty) or not ($dats_file | path exists) {
        error make {msg: "RETRO_DATS_FILE is not configured."}
    }

    let dats = open $dats_file
    let targets = if $system != null {
        if $system not-in ($dats | columns) {
            error make {
                msg: $"Unknown system '($system)'. Available: ($dats | columns | str join ', ')"
            }
        }
        [[name, url]; [$system, ($dats | get $system)]]
    } else {
        $dats | transpose name url
    }

    let out_dir = (retro-dir) | path join "dats"
    mkdir $out_dir

    for entry in $targets {
        let ext = if ($entry.url | str ends-with ".xml") { "xml" } else { "dat" }
        let dest = $out_dir | path join $"($entry.name).($ext)"
        print $"Downloading ($entry.name) -> ($dest)"
        http get --raw $entry.url | save --force $dest
    }
}

def resolve-dat [system: string, dat?: path]: nothing -> string {
    if $dat != null {
        return $dat
    }
    let dats_dir = (retro-dir) | path join "dats"
    let candidates = [
        ($dats_dir | path join $"($system).dat")
        ($dats_dir | path join $"($system).xml")
    ]
    let found = $candidates | where {|p| $p | path exists } | get 0?
    if $found == null {
        error make {
            msg: $"No DAT file found for '($system)'. Run `retro-manage dats ($system)` or pass --dat."
        }
    }
    $found
}

def is-headered [system: string]: nothing -> bool {
    $system in ["atari7800" "atarilynx" "nes" "snes"]
}

def build-arcade-exclude-file [dat_path: path]: nothing -> string {
    let junk = "(?i)(mahjong|mah-jong|quiz|casino|poker|pachinko|hanafuda|shogi|trivia|blackjack|roulette|slot machine|fruit machine|bingo|solitaire|crossword|chess|checkers|reversi|othello|medal|adult|strip|hentai|erotic)"
    let excluded = (
        open --raw $dat_path
        | parse -r '(?s)<game name="([^"]+)"[^>]*>\s*<description>([^<]+)</description>'
        | where capture1 =~ $junk
        | each {|row| $"^($row.capture0)$" }
        | str join "\n"
    )
    let tmp = mktemp --suffix .txt
    $excluded | save --force $tmp
    $tmp
}

def igir-filter-args [
    system: string
    no_1g1r: bool
    verify: bool
    filter?: path
    exclude_file?: path
]: nothing -> list<string> {
    let headered = is-headered $system
    mut args = []
    if not $verify and not $headered {
        $args = ($args | append ["--input-checksum-quick"])
    }
    if $headered {
        $args = ($args | append ["--header" "**/*"])
    }
    if $system == "snes" {
        $args = ($args | append ["--remove-headers" "smc"])
    }
    if not $no_1g1r {
        $args = ($args | append [
            "--single"
            "--prefer-language"
            "EN"
            "--prefer-region"
            "USA,WORLD,EUR"
            "--no-bios"
            "--no-device"
            "--no-unlicensed"
            "--only-retail"
        ])
        if $exclude_file != null {
            $args = ($args | append ["--filter-regex-exclude" $exclude_file])
        } else if $system not-in ["arcade" "fbneo" "neogeo"] {
            $args = ($args | append [
                "--filter-language"
                "EN"
                "--filter-region"
                "USA,WORLD,EUR"
            ])
        }
    }
    if $filter != null {
        $args = ($args | append ["--filter-regex" $filter])
    }
    if $system in ["arcade" "fbneo" "neogeo"] {
        $args = ($args | append ["--merge-roms" "fullnonmerged"])
    }
    $args
}

def run-dry-run-report [
    system: string
    dat_path: path
    input_dir: path
    filter_args: list<string>
] {
    let report = mktemp --suffix .csv
    if (is-headered $system) {
        print $"Note: igir `report` does not inspect headers inside .zip archives; headered ($system) ROMs inside .zip files will still be matched when running without --dry-run."
    }
    let args = [
        "report"
        "--dat" $dat_path
        "--input" $input_dir
        "--report-output" $report
        ...$filter_args
    ]
    print $"Running: igir ($args | str join ' ')"
    try {
        ^igir ...$args
        if ($report | path exists) {
            let summary = (
                open $report
                | group-by Status
                | transpose status rows
                | update rows { length }
                | rename status count
                | sort-by status
            )
            print ""
            print ($summary | table)
        }
    } catch {|err|
        rm -f $report
        error make $err
    }
    rm -f $report
}

# Verify, deduplicate (1G1R), and sort new ROMs into /opt/retro/roms/<system> using igir
def "main curate" [
    system: string # Target ES-DE system name (e.g. arcade, snes, psx)
    --dat (-d): path # Path to DAT/XML file (defaults to /opt/retro/dats/<system>.{dat,xml})
    --input (-i): path # Input directory with raw ROMs (defaults to ~/retro-incoming/<system> or ~/retro-incoming)
    --move # Move verified ROMs instead of copying
    --dry-run # Audit against DAT without writing output files
    --no-1g1r # Disable 1G1R and arcade junk filtering (keep all regions/clones)
    --verify # Decompress archives to compute full SHA-1 checksums (slower)
    --filter (-f): path # Optional regex/title allowlist file (one pattern per line)
] {
    let base = (retro-dir)
    let input_dir = if $input != null {
        $input
    } else {
        let sys_incoming = (incoming-dir) | path join $system
        if ($sys_incoming | path exists) { $sys_incoming } else { (incoming-dir) }
    }
    let output_dir = $base | path join "roms" $system
    let dat_path = resolve-dat $system $dat

    if not ($input_dir | path exists) {
        error make {msg: $"Input directory does not exist: ($input_dir)"}
    }

    let exclude_file = if (not $no_1g1r) and ($system in ["arcade" "fbneo"]) {
        build-arcade-exclude-file $dat_path
    } else {
        null
    }
    let filter_args = igir-filter-args $system $no_1g1r $verify $filter $exclude_file

    try {
        if $dry_run {
            (run-dry-run-report
                $system
                $dat_path
                $input_dir
                $filter_args
            )
        } else {
            let action = if $move { "move" } else { "copy" }
            let cmds = if (is-headered $system) { [$action "zip"] } else { [$action] }
            mkdir $output_dir
            let args = [
                ...$cmds
                "--dat" $dat_path
                "--input" $input_dir
                "--output" $output_dir
                ...$filter_args
            ]

            print $"Running: igir ($args | str join ' ')"
            ^igir ...$args
        }
    } catch {|err|
        if $exclude_file != null { rm -f $exclude_file }
        error make $err
    }
    if $exclude_file != null { rm -f $exclude_file }
}

# Audit and clean an existing /opt/retro/roms/<system> directory in-place (keeps a .bak copy)
def "main clean" [
    system: string # Target ES-DE system name (e.g. arcade, snes, psx)
    --dat (-d): path # Path to DAT/XML file (defaults to /opt/retro/dats/<system>.{dat,xml})
    --dry-run # Audit existing ROMs against the DAT without modifying anything
    --no-1g1r # Disable 1G1R and arcade junk filtering (keep all regions/clones)
    --verify # Decompress archives to compute full SHA-1 checksums (slower)
    --filter (-f): path # Optional regex/title allowlist file (one pattern per line)
] {
    let roms_root = (retro-dir) | path join "roms"
    let rom_dir = $roms_root | path join $system
    let dat_path = resolve-dat $system $dat

    if not ($rom_dir | path exists) {
        error make {msg: $"ROM directory does not exist: ($rom_dir)"}
    }

    let exclude_file = if (not $no_1g1r) and ($system in ["arcade" "fbneo"]) {
        build-arcade-exclude-file $dat_path
    } else {
        null
    }
    let filter_args = igir-filter-args $system $no_1g1r $verify $filter $exclude_file

    if $dry_run {
        try {
            (run-dry-run-report
                $system
                $dat_path
                $rom_dir
                $filter_args
            )
        } catch {|err|
            if $exclude_file != null { rm -f $exclude_file }
            error make $err
        }
        if $exclude_file != null { rm -f $exclude_file }
        return
    }

    let staging_dir = $roms_root | path join $"($system).clean"
    let backup_dir = $roms_root | path join $"($system).bak"

    if ($backup_dir | path exists) {
        if $exclude_file != null { rm -f $exclude_file }
        error make {
            msg: $"Backup directory already exists: ($backup_dir). Remove or restore it before cleaning again."
        }
    }
    if ($staging_dir | path exists) {
        rm -rf $staging_dir
    }

    mkdir $staging_dir
    let cmds = if (is-headered $system) { ["copy" "zip"] } else { ["copy"] }
    let args = [
        ...$cmds
        "--dat" $dat_path
        "--input" $rom_dir
        "--output" $staging_dir
        ...$filter_args
    ]
    print $"Running: igir ($args | str join ' ')"
    try {
        ^igir ...$args
    } catch {|err|
        if $exclude_file != null { rm -f $exclude_file }
        error make $err
    }
    if $exclude_file != null { rm -f $exclude_file }

    let before_count = ls $rom_dir | where type == file | length
    let after_count = ls $staging_dir | where type == file | length
    let before_size = ^du -sh $rom_dir | split row "\t" | first
    let after_size = ^du -sh $staging_dir | split row "\t" | first

    mv $rom_dir $backup_dir
    mv $staging_dir $rom_dir

    print ""
    print $"Cleaned ($system): ($before_count) files \(($before_size)\) -> ($after_count) files \(($after_size)\)"
    print $"Previous ROMs kept at: ($backup_dir)"
    print $"Once verified in ES-DE, remove backup with: rm -rf ($backup_dir)"
}

# Compress .cue and .gdi disc images to single-file .chd using chdman
def "main chd" [
    dir?: path # Directory to scan recursively (defaults to ~/retro-incoming)
] {
    let target = $dir | default (incoming-dir)
    if not ($target | path exists) {
        error make {msg: $"Directory does not exist: ($target)"}
    }

    let images = glob $"($target)/**/*.{cue,CUE,gdi,GDI}" | sort
    if ($images | is-empty) {
        print $"No .cue or .gdi files found under ($target)"
        return
    }

    for img in $images {
        let parsed = $img | path parse
        let out_chd = $parsed.parent | path join $"($parsed.stem).chd"

        if ($out_chd | path exists) {
            print $"Skipping \(already exists\): ($out_chd)"
            continue
        }

        print $"Compressing: ($img) -> ($out_chd)"
        ^chdman createcd -i $img -o $out_chd
    }
}

# Scrape metadata/media and generate ES-DE gamelist.xml using Skyscraper
def "main scrape" [
    system: string # Target ES-DE system name (e.g. arcade, snes, psx)
    --source (-s): string = "screenscraper" # Skyscraper scraping source (screenscraper, arcadedb, thegamesdb, mobygames)
    --videos # Download and include gameplay preview videos
    --refresh # Re-scrape games even if already present in local cache
    --regenerate-only # Skip online scraping and rebuild gamelist/media from local cache
] {
    let base = (retro-dir)
    let rom_dir = $base | path join "roms" $system
    let media_dir = $base | path join "media" $system
    let gamelist_dir = $base | path join "gamelists" $system
    let cache_dir = $env.HOME | path join ".cache" "skyscraper" $system

    if not ($rom_dir | path exists) {
        error make {msg: $"ROM directory does not exist: ($rom_dir)"}
    }

    mkdir $media_dir $gamelist_dir $cache_dir

    # Map ES-DE system names where Skyscraper expects a different platform identifier
    let platform = match $system {
        fbneo => "arcade"
        genesis => "megadrive"
        _ => $system
    }

    let unpack = $source == "screenscraper" and ($system not-in [
        "arcade"
        "dreamcast"
        "fbneo"
        "neogeo"
        "psp"
        "psx"
        "saturn"
        "segacd"
    ])
    let gather_flag_list = (
        []
        | append (if not $refresh { ["onlymissing"] } else { [] })
        | append (if $unpack { ["unpack"] } else { [] })
        | append (if $videos { ["videos"] } else { [] })
    )
    let gather_flags = if ($gather_flag_list | is-not-empty) {
        [
            "--flags" ($gather_flag_list | str join ",")
        ]
    } else {
        []
    }
    let generate_flags = if $videos { ["--flags" "videos"] } else { [] }

    if not $regenerate_only {
        print $"Scraping ($system) \(platform: ($platform)\) from ($source)..."
        ^Skyscraper -p $platform -s $source -i $rom_dir -d $cache_dir ...$gather_flags
    }

    print $"Generating ES-DE media and gamelist for ($system)..."
    ^Skyscraper -p $platform -f esde -i $rom_dir -d $cache_dir -g $gamelist_dir -o $media_dir ...$generate_flags
}
