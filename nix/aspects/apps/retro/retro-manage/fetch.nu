use common.nu *
use completions.nu *
use curation.nu *

const ROM_FETCH_EXTENSIONS = [
    "32x"
    "7z"
    "a26"
    "a78"
    "bin"
    "cdi"
    "chd"
    "cso"
    "cue"
    "gb"
    "gba"
    "gbc"
    "gdi"
    "gen"
    "gg"
    "iso"
    "lnx"
    "md"
    "n64"
    "nds"
    "nes"
    "ngc"
    "ngp"
    "pbp"
    "pce"
    "rar"
    "rvz"
    "sfc"
    "smc"
    "sms"
    "v64"
    "z64"
    "zip"
]

def is-direct-source [source: string]: nothing -> bool {
    ($source | str starts-with "http://") or ($source | str starts-with "https://") or ($source | str starts-with "magnet:") or ($source | path exists)
}

def ordered-subkeys [rec: record]: nothing -> list<string> {
    let cols = $rec | columns | sort
    if "roms" in $cols {
        ["roms"] | append ($cols | where {|k| $k != "roms" })
    } else {
        $cols
    }
}

def expand-fetch-source [source: string, aliases: record, cfg: string]: nothing -> list<record<label: string, system: string, kind: string, resolved: string, is_alias: bool>> {
    if $source in ($aliases | columns) {
        let entry = $aliases | get $source
        if ($entry | describe | str starts-with "record") {
            let keys = ordered-subkeys $entry
            return (
                $keys
                | each {|k|
                    {
                        label: $"($source):($k)"
                        system: $source
                        kind: $k
                        resolved: ($entry | get $k | into string)
                        is_alias: true
                    }
                }
            )
        }
        return [
            {
                label: $source
                system: $source
                kind: "roms"
                resolved: ($entry | into string)
                is_alias: true
            }
        ]
    }

    if (not (is-direct-source $source)) and ($source | str contains ":") {
        let parts = $source | split row ":"
        if ($parts | length) == 2 and ($parts.0 in ($aliases | columns)) {
            let alias = $parts.0
            let subkey = $parts.1
            let entry = $aliases | get $alias
            if ($entry | describe | str starts-with "record") {
                if $subkey in ($entry | columns) {
                    return [
                        {
                            label: $source
                            system: $alias
                            kind: $subkey
                            resolved: ($entry | get $subkey | into string)
                            is_alias: true
                        }
                    ]
                }
                let avail = $entry | columns | sort | str join ", "
                error make {
                    msg: $"Unknown subkey '($subkey)' for alias '($alias)'. Available: ($avail)"
                }
            } else if $subkey == "roms" {
                return [
                    {
                        label: $source
                        system: $alias
                        kind: "roms"
                        resolved: ($entry | into string)
                        is_alias: true
                    }
                ]
            } else {
                error make {
                    msg: $"Alias '($alias)' has no '($subkey)' subkey \(only default 'roms'\)."
                }
            }
        }
    }

    if (is-direct-source $source) {
        [
            {
                label: $source
                system: ""
                kind: "roms"
                resolved: $source
                is_alias: false
            }
        ]
    } else {
        error make {
            msg: $"Unknown source or alias '($source)'. Add it to ($cfg) or pass a valid URL, magnet URI, or file path."
        }
    }
}

def format-aliases-table [aliases: record]: nothing -> table {
    $aliases
    | transpose alias val
    | sort-by alias
    | each {|row|
        if ($row.val | describe | str starts-with "record") {
            ordered-subkeys $row.val
            | each {|k|
                {alias: $row.alias kind: $k target: ($row.val | get $k | into string)}
            }
        } else {
            [{alias: $row.alias kind: "roms" target: ($row.val | into string)}]
        }
    }
    | flatten
}

def find-optional-dat [system: string]: nothing -> string {
    let dats_dir = (retro-dir) | path join "dats"
    let candidates = [
        ($dats_dir | path join $"($system).dat")
        ($dats_dir | path join $"($system).xml")
    ]
    $candidates | where {|p| $p | path exists } | get --optional 0 | default ""
}

def is-torrent-source [resolved: string]: nothing -> bool {
    let lower = $resolved | str lowercase
    if ($lower | str starts-with "magnet:") or ($lower | str ends-with ".torrent") {
        return true
    }
    ($resolved | path exists) and ((
        $resolved
        | path parse
        | get extension
        | str lowercase
    ) == "torrent")
}

def is-direct-archive-url [resolved: string]: nothing -> bool {
    let lower = (
        $resolved
        | split row "?"
        | first
        | str lowercase
    )
    let ext = $lower | path parse | get extension
    ($ext | is-not-empty) and ($ext in ($ROM_FETCH_EXTENSIONS | append ["gz" "tar" "xz" "bz2"]))
}

def resolve-href-url [base_url: string, href: string]: nothing -> string {
    if ($href | str starts-with "http://") or ($href | str starts-with "https://") {
        return $href
    }
    if ($href | str starts-with "/") {
        let parsed = $base_url | url parse
        let port = if ($parsed.port? | default "" | is-not-empty) { $":($parsed.port)" } else { "" }
        return $"($parsed.scheme)://($parsed.host)($port)($href)"
    }
    let clean_base = if ($base_url | str ends-with "/") {
        $base_url
    } else {
        let stripped = $base_url | split row "?" | first
        $"($stripped)/"
    }
    $"($clean_base)($href)"
}

def fetch-curated-torrent [
    system: string
    resolved: string
    out_dir: path
    seed_time: int
    max_set: int
    dry_run: bool
] {
    let meta = if ($resolved | str starts-with "magnet:") {
        let dir = mktemp -d
        print $"Fetching torrent metadata for ($system)..."
        try {
            ^aria2c --bt-metadata-only=true --bt-save-metadata=true $"--dir=($dir)" $resolved
        } catch {|err|
            rm -rf $dir
            error make $err
        }
        let found = ls $dir | where {|f| ($f.name | str lowercase | str ends-with ".torrent") } | get --optional 0.name
        if $found == null {
            rm -rf $dir
            error make {msg: "Failed to save torrent metadata from magnet URI."}
        }
        {torrent_path: $found, tmp_torrent: "", tmp_dir: $dir}
    } else if ($resolved | str starts-with "http://") or ($resolved | str starts-with "https://") {
        let tmp = mktemp --suffix .torrent
        print $"Downloading torrent metadata for ($system)..."
        try {
            http get --raw $resolved | save --force $tmp
        } catch {|err|
            rm -f $tmp
            error make $err
        }
        {torrent_path: $tmp, tmp_torrent: $tmp, tmp_dir: ""}
    } else {
        {torrent_path: $resolved, tmp_torrent: "", tmp_dir: ""}
    }

    try {
        print $"Inspecting torrent file list for ($system)..."
        let show_out = ^aria2c --show-files $meta.torrent_path
        let entries = (
            $show_out
            | lines
            | parse -r '^\s*(?P<idx>\d+)\|(?P<path>.+)$'
            | each {|row|
                let p = $row.path | str trim
                {idx: $row.idx path: $p filename: ($p | path basename)}
            }
        )

        print $"Matching ($entries | length) torrent files against curated list for ($system)..."
        let dat_path = find-optional-dat $system
        let selected = select-curated-candidates $system $entries $max_set $dat_path
        let mode = if $dry_run { " [dry-run]" } else { "" }
        print $"Curated torrent filter for ($system)($mode): ($selected | length)/($entries | length) files selected"

        if $dry_run {
            if ($selected | is-not-empty) {
                print (
                    $selected
                    | select idx filename
                    | sort-by filename
                    | table
                )
            }
        } else if ($selected | is-empty) {
            print $"Warning: no curated files matched in torrent for ($system); skipping download."
        } else {
            let indices = $selected | get idx | str join ","
            mkdir $out_dir
            let args = [
                "--bt-remove-unselected-file=true"
                "--continue=true" $"--dir=($out_dir)"
                "--file-allocation=none" $"--seed-time=($seed_time)"
                $"--select-file=($indices)"
                "--summary-interval=10" $meta.torrent_path
            ]
            print $"Fetching ($selected | length) curated file\(s\) into ($out_dir)..."
            ^aria2c ...$args
        }
    } catch {|err|
        if ($meta.tmp_torrent | is-not-empty) { rm -f $meta.tmp_torrent }
        if ($meta.tmp_dir | is-not-empty) { rm -rf $meta.tmp_dir }
        error make $err
    }

    if ($meta.tmp_torrent | is-not-empty) { rm -f $meta.tmp_torrent }
    if ($meta.tmp_dir | is-not-empty) { rm -rf $meta.tmp_dir }
}

def fetch-curated-http-index [
    system: string
    resolved: string
    out_dir: path
    max_set: int
    dry_run: bool
] {
    print $"Scanning HTTP index for ($system)..."
    let html = http get --raw $resolved | into string
    let entries = (
        $html
        | parse -r '(?i)href="([^"]+)"'
        | get capture0
        | where {|h|
            (not ($h | str starts-with "?")) and (not ($h | str starts-with "#")) and (not ($h | str ends-with "/")) and ($h != "../")
        }
        | each {|href|
            let full_url = resolve-href-url $resolved $href
            let raw_name = $full_url | split row "?" | first | split row "/" | last
            let filename = try { $raw_name | url decode } catch { $raw_name }
            let ext = $filename | path parse | get extension | str lowercase
            {url: $full_url filename: $filename ext: $ext}
        }
        | where {|row| $row.ext in $ROM_FETCH_EXTENSIONS }
        | uniq-by url
    )

    if ($entries | is-empty) {
        error make {
            msg: $"No downloadable ROM links found at ($resolved). Pass --all-roms to download directly."
        }
    }

    let dat_path = find-optional-dat $system
    let selected = select-curated-candidates $system $entries $max_set $dat_path
    let mode = if $dry_run { " [dry-run]" } else { "" }
    print $"Curated HTTP index filter for ($system)($mode): ($selected | length)/($entries | length) files selected"

    if $dry_run {
        if ($selected | is-not-empty) {
            print (
                $selected
                | select filename
                | sort-by filename
                | table
            )
        }
        return
    }

    if ($selected | is-empty) {
        print $"Warning: no curated files matched at ($resolved) for ($system); skipping download."
        return
    }

    let url_list = mktemp --suffix .txt
    $selected | get url | str join "\n" | save --force $url_list
    mkdir $out_dir
    let args = [
        "--continue=true" $"--dir=($out_dir)"
        "--max-concurrent-downloads=4"
        "--summary-interval=10"
        "--input-file" $url_list
    ]
    print $"Fetching ($selected | length) curated file\(s\) into ($out_dir)..."
    try {
        ^aria2c ...$args
    } catch {|err|
        rm -f $url_list
        error make $err
    }
    rm -f $url_list
}

# Download curated ROMs from torrents, HTTP directory indexes, URLs, or configured aliases into ~/retro-incoming using aria2c
export def "main fetch" [
    ...sources: string@complete-fetch-sources # Alias(es) from ~/.config/retro-manage/sources.yaml, HTTP/HTTPS URLs, magnet URIs, or local .torrent paths
    --system (-s): string@complete-dats-systems # Target ES-DE system for curated filtering (inferred from alias name if omitted; single source only)
    --output (-o): path # Destination directory (defaults to ~/retro-incoming/<alias> or ~/retro-incoming)
    --seed-time: int = 0 # Minutes to seed after torrent download completes (0 = exit immediately)
    --all-roms # Disable curated filtering and download the entire source
    --set: int@complete-curated-sets = 128 # Tiny Best Set tier to include in curated mode (32, 64, or 128)
    --dry-run # Preview which curated files would be downloaded without fetching them
    --list (-l) # List configured source aliases
] {
    let cfg = (sources-file)
    let aliases = if ($cfg | path exists) { open $cfg } else { {} }

    if $list or ($sources | is-empty) {
        if ($aliases | is-empty) {
            print $"No aliases configured. Add `alias: \"url\"` \(or `alias: { roms: \"...\", chd: \"...\" }`\) entries via `sops nix/aspects/apps/retro/sources.sops.yaml`."
        } else {
            print (format-aliases-table $aliases | table)
        }
        return
    }

    let targets = $sources | uniq
    if ($targets | length) > 1 and ($system != null) {
        error make {msg: "--system can only be used when fetching a single source."}
    }

    # Pre-validate and expand all sources (including alias subkeys like roms/chd) before starting
    let expanded = (
        $targets
        | each {|source| expand-fetch-source $source $aliases $cfg }
        | flatten
    )
    let labels = $expanded | get label

    run-batch "fetching" $labels {|label|
        let info = $expanded | where label == $label | first
        if $info.is_alias {
            print $"Resolved alias '($info.label)' -> ($info.resolved)"
        }

        let target_sys = if $system != null {
            $system
        } else if ($info.system | is-not-empty) {
            $info.system
        } else {
            null
        }

        let out_dir = if $output != null {
            $output
        } else if $target_sys != null {
            (incoming-dir) | path join $target_sys
        } else {
            (incoming-dir)
        }

        let use_curated = if (not $all_roms) and ($target_sys != null) {
            (load-effective-curation $target_sys $set).has_list
        } else {
            false
        }

        if $use_curated {
            if (is-torrent-source $info.resolved) {
                fetch-curated-torrent $target_sys $info.resolved $out_dir $seed_time $set $dry_run
                return
            } else if (($info.resolved | str starts-with "http://") or ($info.resolved | str starts-with "https://")) and (not (is-direct-archive-url $info.resolved)) {
                fetch-curated-http-index $target_sys $info.resolved $out_dir $set $dry_run
                return
            } else {
                print $"Note: ($info.resolved) is a single archive; downloading full archive \(curated filtering will apply during `retro-manage curate`\)."
            }
        } else if (not $all_roms) and ($target_sys != null) {
            print $"Note: no curated list configured for ($target_sys); downloading full source."
        }

        if $dry_run {
            print $"[dry-run] Would fetch ($info.resolved) -> ($out_dir)"
            return
        }

        mkdir $out_dir
        let args = [
            "--continue=true"
            $"--dir=($out_dir)"
            $"--seed-time=($seed_time)"
            "--summary-interval=10"
            $info.resolved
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
