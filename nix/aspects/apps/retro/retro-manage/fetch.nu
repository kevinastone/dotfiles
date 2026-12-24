use common.nu *
use completions.nu *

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
export def "main fetch" [
    ...sources: string@complete-fetch-sources # Alias(es) from ~/.config/retro-manage/sources.yaml, HTTP/HTTPS URLs, magnet URIs, or local .torrent paths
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
export def "main dats" [
    ...systems: string@complete-dats-systems # Optional system name(s) (downloads all configured systems if omitted)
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
        if ($entry.url | str ends-with ".zip") {
            let tmp = mktemp --suffix .zip
            let dest = $out_dir | path join $"($entry.name).xml"
            print $"Downloading ($entry.name) -> ($dest)"
            try {
                http get --raw $entry.url | save --force $tmp
                ^unzip -p $tmp "*.xml" | save --force $dest
            } catch {|err|
                rm -f $tmp
                error make $err
            }
            rm -f $tmp
        } else {
            let ext = if ($entry.url | str ends-with ".xml") { "xml" } else { "dat" }
            let dest = $out_dir | path join $"($entry.name).($ext)"
            print $"Downloading ($entry.name) -> ($dest)"
            http get --raw $entry.url | save --force $dest
        }
    }
}

# Compress .cue and .gdi disc images to single-file .chd using chdman
export def "main chd" [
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
