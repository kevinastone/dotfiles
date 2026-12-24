use common.nu *
use completions.nu *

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
    let generate_flag_list = (
        ["unattend" "nobrackets"]
        | append (if $videos { ["videos"] } else { [] })
    )
    let generate_flags = [
        "--flags" ($generate_flag_list | str join ",")
    ]

    if not $regenerate_only {
        print $"Scraping ($system) \(platform: ($platform)\) from ($source)..."
        ^Skyscraper -p $platform -s $source -i $rom_dir -d $cache_dir ...$gather_flags
    }

    print $"Generating ES-DE media and gamelist for ($system)..."
    ^Skyscraper -p $platform -f esde -i $rom_dir -d $cache_dir -g $gamelist_dir -o $media_dir ...$generate_flags
}

# Scrape metadata/media and generate ES-DE gamelist.xml using Skyscraper
export def "main scrape" [
    ...systems: string@complete-rom-systems # Target ES-DE system name(s) (e.g. arcade snes psx)
    --all (-a) # Scrape all non-empty systems under /opt/retro/roms
    --source (-s): string@complete-scrape-sources = "screenscraper" # Skyscraper scraping source (screenscraper, arcadedb, thegamesdb, mobygames)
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
