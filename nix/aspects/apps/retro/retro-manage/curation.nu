use common.nu *

export def clean-display-name [raw: string]: nothing -> string {
    $raw
    | str replace --all --regex '\s*\([^)]*\)' ''
    | str replace --all --regex '\s*\[[^\]]*\]' ''
    | str trim
}

export def normalize-title [raw: string]: nothing -> string {
    $raw
    | str replace --all --regex '\([^)]*\)' ''
    | str replace --all --regex '\[[^\]]*\]' ''
    | str lowercase
    | str trim
    | str replace --regex '^the\s+' ''
    | str replace --regex ',\s*the(?:\s*[:\-]|$)' ' '
    | str replace --all --regex '[^a-z0-9]+' ' '
    | str trim
}

export def rom-stem [path: string]: nothing -> string {
    let base = $path | path basename
    let parsed = $base | path parse
    $parsed.stem | str lowercase
}

export def dedupe-key [display_name: string, path: string]: nothing -> string {
    let base = if ($display_name | is-not-empty) {
        normalize-title $display_name
    } else {
        normalize-title (rom-stem $path)
    }
    if ($base | is-empty) {
        return ($path | str lowercase)
    }
    let disc = $path | str lowercase | parse --regex '\(disc\s*(?P<num>\d+)\)'
    if ($disc | is-not-empty) {
        $"($base) [disc ($disc | first | get num)]"
    } else {
        $base
    }
}

export def is-non-retail-rom [filename: string]: nothing -> bool {
    let lower = $filename | str lowercase
    $lower =~ '\((?:beta|proto|demo|sample|unl|pirate|program|kiosk|promo|test program|aftermarket)\b|\[bios\]'
}

export def rom-priority [path: string, --has-rating]: nothing -> int {
    let lower = $path | str lowercase
    mut score = 0

    if ($lower | str contains "(usa)") {
        $score = $score + 300
    } else if ($lower | str contains "(usa,") {
        $score = $score + 250
    } else if ($lower | str contains "(world") {
        $score = $score + 200
    } else if ($lower | str contains "(europe") {
        $score = $score + 100
    } else if ($lower | str contains "(japan") {
        $score = $score - 100
    }

    let rev_num = $lower | parse --regex '\(rev\s*(?P<n>\d+)\)'
    if ($rev_num | is-not-empty) {
        let n = try {
            $rev_num | first | get n | into int
        } catch {
            0
        }
        $score = $score + ($n * 10)
    } else {
        let rev_alpha = $lower | parse --regex '\(rev\s*(?P<c>[a-z])\)'
        if ($rev_alpha | is-not-empty) {
            let c = $rev_alpha | first | get c
            let letters = [
                "a"
                "b"
                "c"
                "d"
                "e"
                "f"
                "g"
                "h"
                "i"
                "j"
            ]
            let idx = $letters | enumerate | where item == $c | get --optional 0.index
            if $idx != null {
                $score = $score + (($idx + 1) * 10)
            }
        }
    }

    let ver = $lower | parse --regex '\(v\d+\.(?P<minor>\d+)\)'
    if ($ver | is-not-empty) {
        let m = try {
            $ver | first | get minor | into int
        } catch {
            0
        }
        $score = $score + ($m * 10)
    }

    for tag in [
        "virtual console"
        "switch online"
        "classic"
        "mini"
        "alt"
        "beta"
        "proto"
        "demo"
        "sample"
        "unl"
        "sega channel"
    ] {
        if ($lower | str contains $tag) {
            $score = $score - 50
        }
    }

    if $has_rating {
        $score = $score + 5
    }

    $score
}

export def local-curation-file []: nothing -> string {
    (retro-dir) | path join "curation.yaml"
}

export def load-yaml-map [path: string]: nothing -> record {
    if ($path | is-empty) or (not ($path | path exists)) {
        return {}
    }
    let data = try { open $path } catch { {} }
    if $data == null { {} } else { $data }
}

export def entry-key [entry]: nothing -> string {
    if ($entry | describe | str starts-with "record") {
        $entry | to json --raw
    } else {
        let norm = normalize-title $entry
        if ($norm | is-not-empty) {
            $norm
        } else {
            $entry | str trim | str lowercase
        }
    }
}

export def format-override-entry [entry]: nothing -> string {
    if ($entry | describe | str starts-with "record") {
        $entry | transpose k v | each {|r| $"($r.k)=($r.v)" } | str join ", "
    } else {
        $entry | into string
    }
}

def to-lookup-map [items: list<string>]: nothing -> record {
    let unique = $items | where {|x| $x | is-not-empty } | uniq
    if ($unique | is-empty) {
        return {}
    }
    $unique | each {|k| {k: $k v: true} } | transpose -r -d
}

export def build-match-set [entries: list<any>]: nothing -> record {
    let str_entries = $entries | where {|e| ($e | describe) == "string" }
    let rule_entries = $entries | where {|e| $e | describe | str starts-with "record" }
    let roms = $str_entries | each {|e| $e | str trim | str lowercase } | where {|r| $r | is-not-empty } | uniq
    let titles = $str_entries | each {|e| normalize-title $e } | where {|t| $t | is-not-empty } | uniq
    {
        roms: $roms
        titles: $titles
        rom_map: (to-lookup-map $roms)
        title_map: (to-lookup-map $titles)
        rules: $rule_entries
    }
}

export def load-curation-overrides [system: string]: nothing -> record {
    let decl_map = load-yaml-map ($env.RETRO_CURATION_FILE? | default "")
    let local_map = load-yaml-map (local-curation-file)

    let decl_sys = $decl_map | get --optional $system | default {}
    let local_sys = $local_map | get --optional $system | default {}

    let decl_inc = $decl_sys | get --optional include | default []
    let decl_exc = $decl_sys | get --optional exclude | default []
    let local_inc = $local_sys | get --optional include | default []
    let local_exc = $local_sys | get --optional exclude | default []

    let local_inc_keys = $local_inc | each {|e| entry-key $e }
    let local_exc_keys = $local_exc | each {|e| entry-key $e }

    let eff_inc = (
        ($decl_inc | where {|e| (entry-key $e) not-in $local_exc_keys })
        | append $local_inc
        | uniq
    )
    let eff_exc = (
        ($decl_exc | where {|e| (entry-key $e) not-in $local_inc_keys })
        | append $local_exc
        | uniq
    )

    {
        include: (build-match-set $eff_inc)
        exclude: (build-match-set $eff_exc)
        include_raw: $eff_inc
        exclude_raw: $eff_exc
    }
}

export def load-curated-list [system: string, max_set: int]: nothing -> record {
    let curated_path = $env.RETRO_CURATED_FILE? | default ""
    if ($curated_path | is-empty) or (not ($curated_path | path exists)) {
        error make {msg: "Curated game list not found (RETRO_CURATED_FILE is not set)."}
    }
    let all_systems = open $curated_path
    let entries = $all_systems | get --optional $system | default [] | where set <= $max_set
    let roms = $entries | get rom | where {|r| $r | is-not-empty } | each {|r| $r | str lowercase } | uniq
    # For arcade systems (MAME/FBNeo/NeoGeo), every curated list entry has an exact ROM
    # shortname; matching by title would pull in unrelated gambling/slot machines that
    # happen to share a name (e.g. IGS "Jungle King" slots alongside Taito's junglek).
    let title_entries = if (is-arcade-system $system) {
        $entries | where {|e| $e.rom | is-empty }
    } else {
        $entries
    }
    let titles = $title_entries | get name | each {|n| normalize-title $n } | where {|t| $t | is-not-empty } | uniq
    {
        has_list: ($entries | is-not-empty)
        roms: $roms
        titles: $titles
        rom_map: (to-lookup-map $roms)
        title_map: (to-lookup-map $titles)
    }
}

export def load-effective-curation [system: string, max_set: int]: nothing -> record {
    let base = load-curated-list $system $max_set
    let overrides = load-curation-overrides $system
    let has_any = $base.has_list or ($overrides.include_raw | is-not-empty)
    {
        has_list: $has_any
        base: $base
        include: $overrides.include
        exclude: $overrides.exclude
    }
}

def matches-set-text [
    stem: string
    title: string
    set: record
    --allow-rules
]: nothing -> bool {
    let has_roms = $set.rom_map | is-not-empty
    let has_titles = $set.title_map | is-not-empty

    let stem_lower = $stem | str trim | str lowercase
    if ($stem_lower | is-not-empty) {
        if $has_roms and ($set.rom_map | get --optional $stem_lower | default false) {
            return true
        }
        if $has_titles {
            let stem_norm = normalize-title $stem_lower
            if ($stem_norm | is-not-empty) and ($set.title_map | get --optional $stem_norm | default false) {
                return true
            }
        }
    }

    if $has_titles and ($title | is-not-empty) {
        let title_norm = normalize-title $title
        if ($title_norm | is-not-empty) and ($set.title_map | get --optional $title_norm | default false) {
            return true
        }
    }

    if $allow_rules {
        let rules = $set.rules? | default []
        if ($rules | is-not-empty) {
            let haystack = $"($stem_lower) ($title | str lowercase)"
            for rule in $rules {
                let name_pat = $rule | get --optional name
                let path_pat = $rule | get --optional path
                if ($name_pat != null) and ($haystack | str contains ($name_pat | into string | str lowercase)) {
                    return true
                }
                if ($path_pat != null) and ($haystack | str contains ($path_pat | into string | str lowercase)) {
                    return true
                }
            }
        }
    }

    false
}

export def matches-curation [stem: string, title: string, curation: record]: nothing -> bool {
    if (matches-set-text $stem $title $curation.exclude) {
        return false
    }
    if (matches-set-text $stem $title $curation.include --allow-rules) {
        return true
    }
    matches-set-text $stem $title $curation.base
}

export def regex-escape [s: string]: nothing -> string {
    $s | str replace --all --regex '([.\\+*?^$\(\)\[\]\{\}\|])' '\$1'
}

export def is-arcade-system [system: string]: nothing -> bool {
    $system in ["arcade" "neogeo"]
}

export def parse-dat-games [dat_path: path]: nothing -> table {

    # Detect ClrMamePro format (libretro-dats: No-Intro/Redump) vs XML format (MAME/FBNeo)
    let head = open --raw $dat_path | str substring 0..512 | str trim
    if ($head | str starts-with "clrmamepro") or (not ($head | str starts-with "<")) {
        return (
            open --raw $dat_path
            | parse -r '(?m)^game\s*\(\r?\n\s*name\s+"(?P<name>[^"]+)"'
            | each {|row| {attrs: "" name: $row.name description: $row.name} }
        )
    }

    # Pre-filter XML with ripgrep so 300MB+ MAME XMLs shrink to just header/description lines
    let res = (
        ^rg --no-filename --no-line-number '<(?:game|machine)\s|<description>' $dat_path
        | complete
    )
    if $res.exit_code != 0 {
        return []
    }
    $res.stdout
    | parse -r '<(?:game|machine)\s+(?P<attrs>[^>]*name="(?P<name>[^"]+)"[^>]*)>\r?\n\s*<description>(?P<description>[^<]*)</description>'
}

export def resolve-arcade-deps [matched_names: list<string>, dat_games: table]: nothing -> list<string> {
    let with_deps = (
        $dat_games
        | where {|g|
            let a = $g.attrs? | default ""
            ($a | str contains 'cloneof="') or ($a | str contains 'romof="') or ($g.cloneof? | default "" | is-not-empty) or ($g.romof? | default "" | is-not-empty)
        }
        | each {|g|
            let a = $g.attrs? | default ""
            let cloneof = if ($g.cloneof? | default "" | is-not-empty) {
                $g.cloneof | str lowercase
            } else {
                $a | parse -r 'cloneof="([^"]+)"' | get --optional 0.capture0 | default "" | str lowercase
            }
            let romof = if ($g.romof? | default "" | is-not-empty) {
                $g.romof | str lowercase
            } else {
                $a | parse -r 'romof="([^"]+)"' | get --optional 0.capture0 | default "" | str lowercase
            }
            {k: ($g.name | str lowercase) v: {cloneof: $cloneof romof: $romof}}
        }
    )

    let by_name = if ($with_deps | is-not-empty) {
        $with_deps | uniq-by k | transpose -r -d
    } else {
        {}
    }

    mut seen = $matched_names | each {|n| $n | str lowercase } | uniq
    mut seen_map = to-lookup-map $seen
    mut queue = $seen

    while ($queue | is-not-empty) {
        let cur = $queue | first
        $queue = ($queue | skip 1)
        let info = $by_name | get --optional $cur
        if $info == null {
            continue
        }
        for dep in [$info.cloneof $info.romof] {
            if ($dep | is-not-empty) and (not ($seen_map | get --optional $dep | default false)) {
                $seen = ($seen | append $dep)
                $seen_map = ($seen_map | insert $dep true)
                $queue = ($queue | append $dep)
            }
        }
    }

    $seen
}

def arcade-candidate-key [row: record]: nothing -> string {
    let lower_file = $row.filename | str lowercase
    if ($lower_file | str ends-with ".chd") {
        let p = $row.path? | default ""
        if ($p | is-not-empty) {
            let parent = $p | path dirname | path basename | str lowercase
            if ($parent | is-not-empty) and ($parent != ".") {
                return $parent
            }
        }
    }
    rom-stem $row.filename
}

export def build-curated-dat-filter [system: string, dat_path: path, max_set: int]: nothing -> record {
    let curation = load-effective-curation $system $max_set
    if not $curation.has_list {
        return {
            filter_file: null
            matched: 0
            total: 0
            rom_names: []
        }
    }

    let games = parse-dat-games $dat_path
    let arcade = is-arcade-system $system

    let matched = (
        $games
        | where {|g|
            let title = if $arcade { $g.description } else { $g.name }
            matches-curation $g.name $title $curation
        }
        | get name
        | uniq
    )

    let patterns = if ($matched | is-not-empty) {
        let alts = $matched | each {|n| regex-escape $n } | str join "|"
        $"^\(?:($alts)\)$"
    } else {
        "^$"
    }
    let tmp = mktemp --suffix .txt
    $patterns | save --force $tmp

    {
        filter_file: $tmp
        matched: ($matched | length)
        total: ($games | length)
        rom_names: $matched
    }
}

export def select-curated-candidates [
    system: string
    candidates: table # rows with at least: filename: string
    max_set: int
    dat_path: string = ""
]: nothing -> table {
    let curation = load-effective-curation $system $max_set
    if not $curation.has_list {
        return $candidates
    }

    let arcade = is-arcade-system $system

    if $arcade {
        let dat_games = if ($dat_path | is-not-empty) and ($dat_path | path exists) {
            parse-dat-games $dat_path
        } else {
            print $"Note: no DAT found for ($system); run `retro-manage dats ($system)` first to also resolve parent/BIOS dependencies."
            []
        }

        let dat_desc_by_rom = if ($dat_games | is-not-empty) {
            $dat_games
            | each {|g| {k: ($g.name | str lowercase) v: $g.description} }
            | uniq-by k
            | transpose -r -d
        } else {
            {}
        }

        let keyed = $candidates | each {|row| $row | insert _arc_key (arcade-candidate-key $row) }

        let direct_stems = (
            $keyed
            | where {|row|
                let key = $row._arc_key
                let title = $dat_desc_by_rom | get --optional $key | default ""
                matches-curation $key $title $curation
            }
            | get _arc_key
            | uniq
        )

        let all_needed = if ($dat_games | is-not-empty) {
            resolve-arcade-deps $direct_stems $dat_games
        } else {
            $direct_stems
        }
        let all_needed_map = to-lookup-map $all_needed

        return (
            $keyed
            | where {|row| $all_needed_map | get --optional $row._arc_key | default false }
            | reject _arc_key
        )
    }

    let matched = (
        $candidates
        | where {|row|
            let stem = rom-stem $row.filename
            matches-curation $stem $stem $curation
        }
    )

    if ($matched | is-empty) {
        return []
    }

    # Prefer retail English/USA/World releases and pick the best single ROM per title/disc
    $matched
    | each {|row|
        let non_retail = is-non-retail-rom $row.filename
        let score = (rom-priority $row.filename) - (if $non_retail { 1000 } else { 0 })
        $row
        | insert _key (dedupe-key "" $row.filename)
        | insert _score $score
    }
    | group-by _key
    | transpose key group
    | each {|g|
        $g.group
        | sort-by --reverse _score
        | first
        | reject _key _score
    }
}
