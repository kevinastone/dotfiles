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

def discover-rom-systems []: nothing -> list<string> {
    let roms_root = (retro-dir) | path join "roms"
    if not ($roms_root | path exists) {
        error make {msg: $"ROMs root directory does not exist: ($roms_root)"}
    }
    ls $roms_root
    | where type == dir
    | sort-by name
    | each {|row|
        let name = $row.name | path basename
        let has_roms = try { ls $row.name | is-not-empty } catch { false }
        {name: $name has_roms: $has_roms}
    }
    | where {|r|
        $r.has_roms and (not ($r.name | str ends-with ".bak")) and (not ($r.name | str ends-with ".clean"))
    }
    | get name
}

def run-batch [label: string, targets: list<string>, action: closure] {
    let total = $targets | length
    mut failed = []

    for entry in ($targets | enumerate) {
        let idx = $entry.index + 1
        let item = $entry.item
        if $total > 1 {
            print $"\n=== [($idx)/($total)] ($item) ==="
        }
        let ok = try {
            do $action $item
            true
        } catch {|err|
            if $total == 1 {
                error make $err
            }
            print -e $"Error ($label) ($item): ($err.msg)"
            false
        }
        if not $ok {
            $failed = ($failed | append $item)
        }
    }

    if $total > 1 {
        let succeeded = $total - ($failed | length)
        print $"\n($label | str capitalize) complete: ($succeeded)/($total) succeeded."
        if ($failed | is-not-empty) {
            error make {msg: $"Failed: ($failed | str join ', ')"}
        }
    }
}

def sources-file []: nothing -> string {
    $env.HOME | path join ".config" "retro-manage" "sources.yaml"
}

def resolve-fetch-source [source: string, aliases: record, cfg: string]: nothing -> record<resolved: string, is_alias: bool> {
    let is_alias = $source in ($aliases | columns)
    let resolved = if $is_alias {
        $aliases | get $source
    } else if ($source | str starts-with "http://") or ($source | str starts-with "https://") or ($source | str starts-with "magnet:") or ($source | path exists) {
        $source
    } else {
        error make {
            msg: $"Unknown source or alias '($source)'. Add it to ($cfg) or pass a valid URL, magnet URI, or file path."
        }
    }
    {resolved: $resolved, is_alias: $is_alias}
}

# Download URLs, magnet links, local .torrent files, or configured aliases into ~/retro-incoming using aria2c
def "main fetch" [
    ...sources: string # Alias(es) from ~/.config/retro-manage/sources.yaml, HTTP/HTTPS URLs, magnet URIs, or local .torrent paths
    --output (-o): path # Destination directory (defaults to ~/retro-incoming/<alias> or ~/retro-incoming)
    --seed-time: int = 0 # Minutes to seed after torrent download completes (0 = exit immediately)
    --list (-l) # List configured source aliases
] {
    let cfg = (sources-file)
    let aliases = if ($cfg | path exists) { open $cfg } else { {} }

    if $list or ($sources | is-empty) {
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

    let targets = $sources | uniq
    # Pre-validate all sources before starting downloads
    for source in $targets {
        resolve-fetch-source $source $aliases $cfg | ignore
    }

    run-batch "fetching" $targets {|source|
        let info = resolve-fetch-source $source $aliases $cfg
        if $info.is_alias {
            print $"Resolved alias '($source)' -> ($info.resolved)"
        }

        let out_dir = if $output != null {
            $output
        } else if $info.is_alias {
            (incoming-dir) | path join $source
        } else {
            (incoming-dir)
        }
        mkdir $out_dir

        let args = [
            "--continue=true" $"--dir=($out_dir)"
            $"--seed-time=($seed_time)"
            "--summary-interval=10" $info.resolved
        ]

        print $"Fetching into ($out_dir)..."
        ^aria2c ...$args
    }
}

# Download official DAT files into /opt/retro/dats/
def "main dats" [
    ...systems: string # Optional system name(s) (downloads all configured systems if omitted)
] {
    let dats_file = $env.RETRO_DATS_FILE? | default ""
    if ($dats_file | is-empty) or not ($dats_file | path exists) {
        error make {msg: "RETRO_DATS_FILE is not configured."}
    }

    let dats = open $dats_file
    let available = $dats | columns
    let targets = if ($systems | is-not-empty) {
        let requested = $systems | uniq
        let unknown = $requested | where {|s| $s not-in $available }
        if ($unknown | is-not-empty) {
            error make {
                msg: $"Unknown system\(s\): ($unknown | str join ', '). Available: ($available | str join ', ')"
            }
        }
        $requested | each {|s| {name: $s url: ($dats | get $s)} }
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

def resolve-curate-input [system: string, input?: path]: nothing -> string {
    if $input != null {
        $input
    } else {
        let sys_incoming = (incoming-dir) | path join $system
        if ($sys_incoming | path exists) { $sys_incoming } else { (incoming-dir) }
    }
}

def curate-system [
    system: string
    move: bool
    dry_run: bool
    no_1g1r: bool
    verify: bool
    dat?: path
    input?: path
    filter?: path
] {
    let base = (retro-dir)
    let input_dir = resolve-curate-input $system $input
    let output_dir = $base | path join "roms" $system
    let dat_path = resolve-dat $system $dat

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

# Verify, deduplicate (1G1R), and sort new ROMs into /opt/retro/roms/<system> using igir
def "main curate" [
    ...systems: string # Target ES-DE system name(s) (e.g. arcade snes psx)
    --dat (-d): path # Path to DAT/XML file (defaults to /opt/retro/dats/<system>.{dat,xml}; single system only)
    --input (-i): path # Input directory with raw ROMs (defaults to ~/retro-incoming/<system> or ~/retro-incoming; single system only)
    --move # Move verified ROMs instead of copying
    --dry-run # Audit against DAT without writing output files
    --no-1g1r # Disable 1G1R and arcade junk filtering (keep all regions/clones)
    --verify # Decompress archives to compute full SHA-1 checksums (slower)
    --filter (-f): path # Optional regex/title allowlist file (one pattern per line; single system only)
] {
    let targets = $systems | uniq
    if ($targets | is-empty) {
        error make {msg: "Specify at least one system name."}
    }
    if ($targets | length) > 1 and (($dat != null) or ($input != null) or ($filter != null)) {
        error make {
            msg: "--dat, --input, and --filter can only be used when curating a single system."
        }
    }

    # Pre-validate DATs and input directories before starting
    for sys in $targets {
        resolve-dat $sys $dat | ignore
        let input_dir = resolve-curate-input $sys $input
        if not ($input_dir | path exists) {
            error make {msg: $"Input directory does not exist: ($input_dir)"}
        }
    }

    run-batch "curating" $targets {|system| (curate-system
            $system
            $move
            $dry_run
            $no_1g1r
            $verify
            $dat
            $input
            $filter
        ) }
}

def clean-system [
    system: string
    dry_run: bool
    no_1g1r: bool
    verify: bool
    dat?: path
    filter?: path
] {
    let roms_root = (retro-dir) | path join "roms"
    let rom_dir = $roms_root | path join $system
    let dat_path = resolve-dat $system $dat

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

# Audit and clean existing /opt/retro/roms/<system> directories in-place (keeps a .bak copy)
def "main clean" [
    ...systems: string # Target ES-DE system name(s) (e.g. arcade snes psx)
    --all (-a) # Clean all non-empty systems under /opt/retro/roms
    --dat (-d): path # Path to DAT/XML file (defaults to /opt/retro/dats/<system>.{dat,xml}; single system only)
    --dry-run # Audit existing ROMs against the DAT without modifying anything
    --no-1g1r # Disable 1G1R and arcade junk filtering (keep all regions/clones)
    --verify # Decompress archives to compute full SHA-1 checksums (slower)
    --filter (-f): path # Optional regex/title allowlist file (one pattern per line; single system only)
] {
    let roms_root = (retro-dir) | path join "roms"

    let targets = if $all {
        if ($systems | is-not-empty) {
            error make {msg: "Cannot specify system names together with --all."}
        }
        discover-rom-systems
    } else {
        $systems | uniq
    }

    if ($targets | is-empty) {
        if $all {
            print $"No non-empty system directories found under ($roms_root)"
            return
        }
        error make {msg: "Specify at least one system name or pass --all."}
    }
    if ($targets | length) > 1 and (($dat != null) or ($filter != null)) {
        error make {
            msg: "--dat and --filter can only be used when cleaning a single system."
        }
    }

    # Pre-validate ROM dirs, DATs, and absence of .bak dirs before starting
    for sys in $targets {
        let rom_dir = $roms_root | path join $sys
        if not ($rom_dir | path exists) {
            error make {msg: $"ROM directory does not exist: ($rom_dir)"}
        }
        resolve-dat $sys $dat | ignore
        if not $dry_run {
            let backup_dir = $roms_root | path join $"($sys).bak"
            if ($backup_dir | path exists) {
                error make {
                    msg: $"Backup directory already exists: ($backup_dir). Remove or restore it before cleaning again."
                }
            }
        }
    }

    run-batch "cleaning" $targets {|system| (clean-system
            $system
            $dry_run
            $no_1g1r
            $verify
            $dat
            $filter
        ) }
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

def scrape-system [
    system: string
    source: string
    videos: bool
    refresh: bool
    regenerate_only: bool
] {
    let base = (retro-dir)
    let rom_dir = $base | path join "roms" $system
    let media_dir = $base | path join "media" $system
    let gamelist_dir = $base | path join "gamelists" $system
    let cache_dir = $env.HOME | path join ".cache" "skyscraper" $system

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

# Scrape metadata/media and generate ES-DE gamelist.xml using Skyscraper
def "main scrape" [
    ...systems: string # Target ES-DE system name(s) (e.g. arcade snes psx)
    --all (-a) # Scrape all non-empty systems under /opt/retro/roms
    --source (-s): string = "screenscraper" # Skyscraper scraping source (screenscraper, arcadedb, thegamesdb, mobygames)
    --videos # Download and include gameplay preview videos
    --refresh # Re-scrape games even if already present in local cache
    --regenerate-only # Skip online scraping and rebuild gamelist/media from local cache
] {
    let base = (retro-dir)
    let roms_root = $base | path join "roms"

    let targets = if $all {
        if ($systems | is-not-empty) {
            error make {msg: "Cannot specify system names together with --all."}
        }
        discover-rom-systems
    } else {
        $systems | uniq
    }

    if ($targets | is-empty) {
        if $all {
            print $"No non-empty system directories found under ($roms_root)"
            return
        }
        error make {msg: "Specify at least one system name or pass --all."}
    }

    # Pre-validate all target ROM directories before starting a potentially long run
    let missing = (
        $targets
        | where {|sys| not (($roms_root | path join $sys) | path exists) }
    )
    if ($missing | is-not-empty) {
        let paths = $missing | each {|sys| $roms_root | path join $sys } | str join ", "
        error make {msg: $"ROM directory does not exist: ($paths)"}
    }

    run-batch "scraping" $targets {|system| (scrape-system
            $system
            $source
            $videos
            $refresh
            $regenerate_only
        ) }
}

def render-progress-bar [
    label: string
    done: int
    total: int
    fetched: int
    not_found: int
] {
    let width = 20
    let filled = if $total > 0 {
        (($done * $width) / $total) | math floor
    } else {
        $width
    }
    let empty = $width - $filled
    let bar = ("" | fill -c "█" -w $filled) + ("" | fill -c "░" -w $empty)
    let pct = if $total > 0 {
        (($done * 100) / $total) | math floor
    } else {
        100
    }
    print -n $"\r  ($label | fill -a l -w 12) [($bar)] ($done)/($total) \(($pct)%\) — ($fetched) ok, ($not_found) miss"
}

def thumbnails-system [
    system: string
    remote_name: string
    selected_types: list<string>
    overwrite: bool
    jobs: int
] {
    let type_map = {
        covers: "Named_Boxarts"
        screenshots: "Named_Snaps"
        titlescreens: "Named_Titles"
    }
    let base = (retro-dir)
    let rom_dir = $base | path join "roms" $system
    let media_dir = $base | path join "media" $system

    let stems = (
        ls $rom_dir
        | where type == file
        | each {|row| $row.name | path parse | get stem }
        | uniq
        | sort
    )
    if ($stems | is-empty) {
        print $"No ROM files found in ($rom_dir)"
        return
    }

    let repo = $remote_name | str replace -a " " "_"
    let chunk_size = [
        ($jobs * 4)
        32
    ] | math max
    mut total_queued = 0
    mut total_fetched = 0

    for local_type in $selected_types {
        let remote_type = $type_map | get $local_type
        let out_dir = $media_dir | path join $local_type
        mkdir $out_dir

        mut items = []
        for stem in $stems {
            let dest = $out_dir | path join $"($stem).png"
            if (not $overwrite) and ($dest | path exists) {
                continue
            }
            let clean = $stem | str replace -a -r '[&*/:`<>?\\|"]' '_'
            let enc_name = $clean | url encode
            let url = $"https://raw.githubusercontent.com/libretro-thumbnails/($repo)/master/($remote_type)/($enc_name).png"
            $items = ($items | append {
                entry: $"($url)\n  dir=($out_dir)\n  out=($stem).png\n"
                dest: $dest
            })
        }

        let queued = $items | length
        if $queued == 0 {
            print $"  ($local_type | fill -a l -w 12) all up to date"
            continue
        }

        mut done = 0
        mut fetched = 0
        mut not_found = 0
        render-progress-bar $local_type 0 $queued 0 0

        for batch in ($items | chunks $chunk_size) {
            let input_file = mktemp --suffix .txt
            $batch | get entry | str join "" | save --force $input_file

            let res = try {
                (
                    ^aria2c
                    $"--input-file=($input_file)"
                    $"--max-concurrent-downloads=($jobs)"
                    "--max-connection-per-server=4"
                    "--allow-overwrite=true"
                    "--auto-file-renaming=false"
                    "--max-tries=2"
                    "--retry-wait=1"
                    "--quiet=true"
                    | complete
                )
            } catch {|err|
                rm -f $input_file
                print ""
                error make $err
            }
            rm -f $input_file

            # aria2c exits with 3 (resource not found) or 22 (HTTP error) when some URLs 404
            if $res.exit_code not-in [0 3 22] {
                print ""
                error make {
                    msg: $"aria2c failed \(exit ($res.exit_code)\): ($res.stderr | str trim)"
                }
            }

            let batch_fetched = $batch | get dest | where {|p| $p | path exists } | length
            let batch_len = $batch | length
            $done = $done + $batch_len
            $fetched = $fetched + $batch_fetched
            $not_found = $not_found + ($batch_len - $batch_fetched)
            (render-progress-bar
                $local_type
                $done
                $queued
                $fetched
                $not_found
            )
        }
        print ""

        $total_queued = $total_queued + $queued
        $total_fetched = $total_fetched + $fetched
    }

    if $total_queued > 0 {
        let total_not_found = $total_queued - $total_fetched
        print $"($system): downloaded ($total_fetched)/($total_queued) thumbnails \(($total_not_found) not found\)."
    }
}

# Download boxart, screenshots, and title screens from libretro-thumbnails directly into /opt/retro/media
def "main thumbnails" [
    ...systems: string # Target ES-DE system name(s) (e.g. nes snes gba)
    --all (-a) # Fetch thumbnails for all supported non-empty systems under /opt/retro/roms
    --types (-t): string = "covers,screenshots,titlescreens" # Comma-separated media types (covers, screenshots, titlescreens)
    --overwrite # Re-download thumbnails even if they already exist
    --jobs (-j): int = 16 # Max concurrent downloads for aria2c
] {
    let thumbs_file = $env.RETRO_THUMBNAILS_FILE? | default ""
    if ($thumbs_file | is-empty) or not ($thumbs_file | path exists) {
        error make {msg: "RETRO_THUMBNAILS_FILE is not configured."}
    }
    let thumbs_map = open $thumbs_file
    let supported = $thumbs_map | columns

    let valid_types = ["covers" "screenshots" "titlescreens"]
    let selected_types = $types | split row "," | each { str trim } | where { is-not-empty } | uniq
    if ($selected_types | is-empty) {
        error make {
            msg: "Specify at least one media type: covers, screenshots, titlescreens."
        }
    }
    let invalid_types = $selected_types | where {|t| $t not-in $valid_types }
    if ($invalid_types | is-not-empty) {
        error make {
            msg: $"Unknown media type\(s\): ($invalid_types | str join ', '). Valid: ($valid_types | str join ', ')"
        }
    }

    let roms_root = (retro-dir) | path join "roms"
    let targets = if $all {
        if ($systems | is-not-empty) {
            error make {msg: "Cannot specify system names together with --all."}
        }
        discover-rom-systems | where {|sys| $sys in $supported }
    } else {
        $systems | uniq
    }

    if ($targets | is-empty) {
        if $all {
            print $"No supported non-empty system directories found under ($roms_root)"
            return
        }
        error make {msg: "Specify at least one system name or pass --all."}
    }

    let unsupported = $targets | where {|sys| $sys not-in $supported }
    if ($unsupported | is-not-empty) {
        error make {
            msg: $"System\(s\) not supported by libretro-thumbnails: ($unsupported | str join ', '). For arcade/fbneo/neogeo, use `retro-manage scrape <system> --source arcadedb`."
        }
    }

    let missing = $targets | where {|sys| not (($roms_root | path join $sys) | path exists) }
    if ($missing | is-not-empty) {
        let paths = $missing | each {|sys| $roms_root | path join $sys } | str join ", "
        error make {msg: $"ROM directory does not exist: ($paths)"}
    }

    run-batch "fetching thumbnails for" $targets {|system| (thumbnails-system
            $system
            ($thumbs_map | get $system)
            $selected_types
            $overwrite
            $jobs
        ) }
}
