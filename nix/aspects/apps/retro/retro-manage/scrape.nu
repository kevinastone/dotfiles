use common.nu *
use completions.nu *

def count-skipped [path: string]: nothing -> int {
    if not ($path | path exists) {
        return 0
    }
    open --raw $path
    | lines
    | where {|l| ($l | str trim) | is-not-empty }
    | length
}

def print-scrape-summary [
    system: string
    platform: string
    source: string
    rom_dir: string
    regenerate_only: bool
] {
    let total_roms = try {
        ls $rom_dir | where type == file | length
    } catch {
        0
    }
    let sky_dir = $env.HOME | path join ".skyscraper"
    let skipped_cache_file = $sky_dir | path join $"skipped-($platform)-cache.txt"
    let skipped_source_file = $sky_dir | path join $"skipped-($platform)-($source).txt"

    let unmatched = count-skipped $skipped_cache_file
    let matched = if $total_roms > $unmatched { $total_roms - $unmatched } else { 0 }

    print ""
    print $"Scrape summary for ($system): ($matched)/($total_roms) ROMs matched in cache \(($unmatched) unmatched\)"
    if (not $regenerate_only) and ($skipped_source_file | path exists) {
        let skipped_source = count-skipped $skipped_source_file
        if $skipped_source > 0 {
            print $"  ($source) skipped ($skipped_source) ROMs -> ($skipped_source_file)"
        }
    }
    if $unmatched > 0 and ($skipped_cache_file | path exists) {
        print $"  Unmatched ROMs list -> ($skipped_cache_file)"
    }
}

def scrape-system [
    system: string
    source: string
    videos: bool
    refresh: bool
    regenerate_only: bool
    threads?: int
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

    # ArcadeDB aggressively resets connections under Skyscraper's default multi-threaded
    # concurrency, causing valid ROMs to be logged as skipped. Default to 1 thread.
    let effective_threads = if $threads != null {
        $threads
    } else if $source == "arcadedb" {
        1
    } else {
        null
    }
    let thread_args = if $effective_threads != null {
        [
            "-t" ($effective_threads | into string)
        ]
    } else {
        []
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
    let generate_flag_list = (
        ["unattend" "nobrackets"]
        | append (if $videos { ["videos"] } else { [] })
    )
    let generate_flags = [
        "--flags" ($generate_flag_list | str join ",")
    ]

    if not $regenerate_only {
        let thread_note = if $effective_threads != null { $", threads: ($effective_threads)" } else { "" }
        print $"Scraping ($system) \(platform: ($platform)($thread_note)\) from ($source)..."
        ^Skyscraper -p $platform -s $source -i $rom_dir -d $cache_dir ...$thread_args ...$gather_flags
    }

    print $"Generating ES-DE media and gamelist for ($system)..."
    ^Skyscraper -p $platform -f esde -i $rom_dir -d $cache_dir -g $gamelist_dir -o $media_dir ...$generate_flags

    print-scrape-summary $system $platform $source $rom_dir $regenerate_only
}

# Scrape metadata/media and generate ES-DE gamelist.xml using Skyscraper
export def "main scrape" [
    ...systems: string@complete-rom-systems # Target ES-DE system name(s) (e.g. arcade snes psx)
    --all (-a) # Scrape all non-empty systems under /opt/retro/roms
    --source (-s): string@complete-scrape-sources = "screenscraper" # Skyscraper scraping source (screenscraper, arcadedb, thegamesdb, mobygames)
    --threads (-t): int # Concurrent Skyscraper threads (defaults to 1 for arcadedb to avoid rate-limit resets)
    --videos # Download and include gameplay preview videos
    --refresh # Re-scrape games even if already present in local cache
    --regenerate-only # Skip online scraping and rebuild gamelist/media from local cache
] {
    if $threads != null and $threads < 1 {
        error make {msg: "--threads must be at least 1."}
    }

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
            $threads
        ) }
}
