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

# Verify, deduplicate (1G1R), and sort ROMs into /opt/retro/roms/<system> using igir
def "main curate" [
    system: string # Target ES-DE system name (e.g. arcade, snes, psx)
    --dat (-d): path # Path to DAT/XML file (defaults to /opt/retro/dats/<system>.{dat,xml})
    --input (-i): path # Input directory with raw ROMs (defaults to ~/retro-incoming)
    --move # Move verified ROMs instead of copying
    --dry-run # Test against DAT without writing output files
    --no-1g1r # Disable 1G1R filtering (keep all regions/clones)
] {
    let base = (retro-dir)
    let input_dir = $input | default (incoming-dir)
    let output_dir = $base | path join "roms" $system

    let dat_path = if $dat != null {
        $dat
    } else {
        let dats_dir = $base | path join "dats"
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

    if not ($input_dir | path exists) {
        error make {msg: $"Input directory does not exist: ($input_dir)"}
    }

    let action = if $dry_run {
        "test"
    } else if $move {
        "move"
    } else {
        "copy"
    }

    mut args = [
        $action
        "--dat" $dat_path
        "--input" $input_dir
    ]

    if not $dry_run {
        mkdir $output_dir
        $args = ($args | append ["--output" $output_dir])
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
            "--no-demo"
            "--no-beta"
            "--no-proto"
            "--no-sample"
        ])
    }

    if $system in ["arcade" "neogeo"] {
        $args = ($args | append ["--merge-roms" "nonmerged"])
    }

    print $"Running: igir ($args | str join ' ')"
    ^igir ...$args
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
    --source (-s): string = "screenscraper" # Skyscraper scraping source (screenscraper, thegamesdb, mobygames)
    --videos # Download and include gameplay preview videos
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
        genesis => "megadrive"
        _ => $system
    }

    let video_flags = if $videos { ["--flags" "videos"] } else { [] }

    if not $regenerate_only {
        print $"Scraping ($system) \(platform: ($platform)\) from ($source)..."
        ^Skyscraper -p $platform -s $source -i $rom_dir -d $cache_dir ...$video_flags
    }

    print $"Generating ES-DE media and gamelist for ($system)..."
    ^Skyscraper -p $platform -f esde -i $rom_dir -d $cache_dir -g $gamelist_dir -o $media_dir ...$video_flags
}
