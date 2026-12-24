use common.nu *
use completions.nu *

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
export def "main thumbnails" [
    ...systems: string@complete-thumbnail-systems # Target ES-DE system name(s) (e.g. nes snes gba)
    --all (-a) # Fetch thumbnails for all supported non-empty systems under /opt/retro/roms
    --types (-t): string@complete-thumbnail-types = "covers,screenshots,titlescreens" # Comma-separated media types (covers, screenshots, titlescreens)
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
