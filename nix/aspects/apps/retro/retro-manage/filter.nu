use common.nu *

def load-filter-config []: nothing -> record {
    let default_cfg = {
        minRating: 0.5
        hideUnrated: true
        excludeGenres: [
            "Adult"
            "Board"
            "Card"
            "Casino"
            "Educational"
            "Game Show"
            "Mahjong"
            "Poker"
            "Quiz"
            "Tabletop"
            "Trivia"
            "Utilities"
        ]
    }
    let cfg_path = $env.RETRO_FILTER_FILE? | default ""
    if ($cfg_path | is-not-empty) and ($cfg_path | path exists) {
        open $cfg_path
    } else {
        $default_cfg
    }
}

def load-curated-list [system: string, max_set: int]: nothing -> record {
    let curated_path = $env.RETRO_CURATED_FILE? | default ""
    if ($curated_path | is-empty) or (not ($curated_path | path exists)) {
        error make {msg: "Curated game list not found (RETRO_CURATED_FILE is not set)."}
    }
    let all_systems = open $curated_path
    let entries = $all_systems | get --optional $system | default [] | where set <= $max_set
    let roms = $entries | get rom | where {|r| $r | is-not-empty } | each {|r| $r | str lowercase } | uniq
    let titles = $entries | get name | each {|n| normalize-title $n } | where {|t| $t | is-not-empty } | uniq
    {
        has_list: ($entries | is-not-empty)
        roms: $roms
        titles: $titles
    }
}

def clean-display-name [raw: string]: nothing -> string {
    $raw
    | str replace --all --regex '\s*\([^)]*\)' ''
    | str replace --all --regex '\s*\[[^\]]*\]' ''
    | str trim
}

def normalize-title [raw: string]: nothing -> string {
    $raw
    | str replace --all --regex '\([^)]*\)' ''
    | str replace --all --regex '\[[^\]]*\]' ''
    | str lowercase
    | str replace --regex '^the\s+' ''
    | str replace --regex ',\s*the\s*$' ''
    | str replace --all --regex '[^a-z0-9]+' ' '
    | str trim
}

def rom-stem [path: string]: nothing -> string {
    let base = $path | path basename
    let parsed = $base | path parse
    $parsed.stem | str lowercase
}

def dedupe-key [display_name: string, path: string]: nothing -> string {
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

def rom-priority [path: string, children: list<any>]: nothing -> int {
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
        "unl"
        "sega channel"
    ] {
        if ($lower | str contains $tag) {
            $score = $score - 50
        }
    }

    if (xml-child-text $children "rating" | is-not-empty) {
        $score = $score + 5
    }

    $score
}

def discover-filter-systems []: nothing -> list<string> {
    let gamelists_root = (retro-dir) | path join "gamelists"
    let from_gamelists = if ($gamelists_root | path exists) {
        ls $gamelists_root
        | where type == dir
        | each {|row| $row.name | path basename }
        | where {|sys| ($gamelists_root | path join $sys "gamelist.xml") | path exists }
    } else {
        []
    }
    let from_roms = try { discover-rom-systems } catch { [] }
    $from_gamelists | append $from_roms | uniq | sort
}

def list-rom-files [rom_dir: path]: nothing -> list<string> {
    if not ($rom_dir | path exists) {
        return []
    }
    ls $rom_dir
    | where type == file
    | each {|row| $row.name | path basename }
    | where {|name| $name != "gamelist.xml" and (not ($name | str starts-with ".")) }
    | sort
}

def xml-text-node [tag: string, value: string]: nothing -> record {
    {
        tag: $tag
        attributes: {}
        content: [
            {tag: null, attributes: null, content: $value}
        ]
    }
}

def xml-child-text [children: list<any>, tag_name: string]: nothing -> string {
    let found = $children | where tag == $tag_name
    if ($found | is-empty) {
        return ""
    }
    let content = $found | first | get content
    if ($content | is-empty) {
        return ""
    }
    $content | first | get content | default "" | into string | str trim
}

def hide-reason [
    children: list<any>
    min_rating: float
    exclude_genres: list<string>
    hide_unrated: bool
]: nothing -> string {
    let genre = xml-child-text $children "genre"
    if ($genre | is-not-empty) {
        let genre_lower = $genre | str lowercase
        let matched = (
            $exclude_genres
            | where {|g| $genre_lower | str contains ($g | str lowercase) }
        )
        if ($matched | is-not-empty) {
            return $"genre: ($genre)"
        }
    }

    let rating_str = xml-child-text $children "rating"
    if ($rating_str | is-empty) {
        if $hide_unrated {
            return "unrated"
        }
    } else if $min_rating > 0.0 {
        let rating = try {
            $rating_str | into float
        } catch {
            null
        }
        if $rating != null and $rating < $min_rating {
            return $"rating: ($rating_str) < ($min_rating)"
        }
    }

    ""
}

def is-curated-match [children: list<any>, curated: record]: nothing -> bool {
    let path = xml-child-text $children "path"
    let name = xml-child-text $children "name"

    if ($path | is-not-empty) {
        let stem = rom-stem $path
        if $stem in $curated.roms {
            return true
        }
        let stem_norm = normalize-title $stem
        if ($stem_norm | is-not-empty) and ($stem_norm in $curated.titles) {
            return true
        }
    }

    if ($name | is-not-empty) {
        let name_norm = normalize-title $name
        if ($name_norm | is-not-empty) and ($name_norm in $curated.titles) {
            return true
        }
    }

    false
}

export def filter-system [
    system: string
    --curated(-c)
    --set: int = 128
    --min-rating(-r): float
    --exclude-genre(-g): list<string>
    --keep-unrated
    --no-dedupe
    --reset
    --dry-run
] {
    let base = (retro-dir)
    let rom_dir = $base | path join "roms" $system
    let gamelist_dir = $base | path join "gamelists" $system
    let gamelist_path = $gamelist_dir | path join "gamelist.xml"

    let has_gamelist = $gamelist_path | path exists
    let rom_files = list-rom-files $rom_dir
    if (not $has_gamelist) and ($rom_files | is-empty) {
        error make {msg: $"No gamelist.xml or ROMs found for ($system)."}
    }

    let curated_data = if $curated and (not $reset) {
        let data = load-curated-list $system $set
        if not $data.has_list {
            print $"Skipping ($system): not covered by Tiny Best Set curated list."
            return
        }
        $data
    } else {
        null
    }

    let cfg = load-filter-config
    let eff_min_rating = if $min_rating != null { $min_rating } else { $cfg.minRating }
    let eff_genres = if $exclude_genre != null { $exclude_genre } else { $cfg.excludeGenres }
    let eff_hide_unrated = if $keep_unrated {
        false
    } else {
        $cfg.hideUnrated? | default true
    }

    let parsed = if $has_gamelist {
        open --raw $gamelist_path | from xml
    } else {
        {
            tag: "gameList"
            attributes: {}
            content: []
        }
    }
    let existing_entries = $parsed.content | default []

    # Track ROM basenames already present in gamelist.xml so we can synthesize
    # entries for unscraped ROM files on disk (otherwise ES-DE shows them unhidden).
    let existing_basenames = (
        $existing_entries
        | where tag == "game"
        | each {|e| xml-child-text ($e.content | default []) "path" | path basename }
        | where {|b| $b | is-not-empty }
    )
    let missing_rom_entries = (
        $rom_files
        | where {|f| $f not-in $existing_basenames }
        | each {|f|
            let clean_name = clean-display-name ($f | path parse | get stem)
            {
                tag: "game"
                attributes: {}
                content: [
                    (xml-text-node "path" $"./($f)")
                    (xml-text-node "name" $clean_name)
                ]
            }
        }
    )
    let entries = $existing_entries | append $missing_rom_entries

    # Pass 1: evaluate filter criteria and compute dedupe keys/scores
    let evaluated = (
        $entries
        | enumerate
        | each {|row|
            let entry = $row.item
            if $entry.tag != "game" {
                return {idx: $row.index is_game: false entry: $entry}
            }
            let children = $entry.content | default [] | where tag != "hidden"
            let title = xml-child-text $children "name"
            let path = xml-child-text $children "path"
            let display_name = if ($title | is-not-empty) { $title } else { $path }
            let reason = if $reset {
                ""
            } else if $curated {
                if (is-curated-match $children $curated_data) {
                    ""
                } else {
                    "not in Tiny Best Set"
                }
            } else {
                hide-reason $children $eff_min_rating $eff_genres $eff_hide_unrated
            }
            {
                idx: $row.index
                is_game: true
                entry: $entry
                children: $children
                display_name: $display_name
                path: $path
                key: (dedupe-key $display_name $path)
                score: (rom-priority $path $children)
                reason: $reason
            }
        }
    )

    # Pass 2: among visible games, keep only the highest-priority ROM per dedupe key
    let winners = if $reset or $no_dedupe {
        {}
    } else {
        $evaluated
        | where {|r| $r.is_game and ($r.reason | is-empty) }
        | group-by key
        | transpose key group
        | reduce --fold {} {|row, acc|
            let best = $row.group | sort-by --reverse score | first
            $acc | insert $row.key $best.idx
        }
    }

    mut hidden_rows = []
    mut visible_rows = []
    mut dedupe_count = 0
    mut new_entries = []

    for item in $evaluated {
        if not $item.is_game {
            $new_entries = ($new_entries | append $item.entry)
            continue
        }

        let final_reason = if ($item.reason | is-not-empty) {
            $item.reason
        } else if (not $reset) and (not $no_dedupe) {
            let winner_idx = $winners | get --optional $item.key
            if $winner_idx != null and $winner_idx != $item.idx {
                $dedupe_count = $dedupe_count + 1
                "duplicate revision/region"
            } else {
                ""
            }
        } else {
            ""
        }

        if ($final_reason | is-not-empty) {
            $hidden_rows = ($hidden_rows | append {
                name: $item.display_name
                path: ($item.path | path basename)
                reason: $final_reason
            })
            $new_entries = (
                $new_entries
                | append ($item.entry | update content ($item.children | append (xml-text-node "hidden" "true")))
            )
        } else {
            $visible_rows = ($visible_rows | append {
                name: $item.display_name
                path: ($item.path | path basename)
            })
            $new_entries = ($new_entries | append ($item.entry | update content $item.children))
        }
    }

    let visible_count = $visible_rows | length
    let hidden_count = $hidden_rows | length
    let total = $visible_count + $hidden_count
    let mode = if $dry_run { " [dry-run]" } else { "" }
    let dedupe_note = if $dedupe_count > 0 { $", ($dedupe_count) duplicates" } else { "" }

    if $reset {
        print $"Reset ($system)($mode): ($total) games visible \(all unhidden\)"
    } else if $curated {
        print $"Curated ($system) \(Tiny Best Set ($set)GB\)($mode): ($visible_count) visible, ($hidden_count) hidden($dedupe_note) \(of ($total) total\)"
    } else {
        print $"Filtered ($system)($mode): ($visible_count) visible, ($hidden_count) hidden($dedupe_note) \(of ($total) total\)"
    }

    if $dry_run {
        if $curated and ($visible_rows | is-not-empty) {
            print ($visible_rows | sort-by name | table)
        } else if (not $curated) and ($hidden_rows | is-not-empty) {
            print ($hidden_rows | sort-by reason name | table)
        }
    }

    if not $dry_run {
        mkdir $gamelist_dir
        let updated = $parsed | update content $new_entries
        let xml_out = $"<?xml version=\"1.0\"?>\n($updated | to xml --indent 2)\n"
        $xml_out | save --force $gamelist_path
    }
}

# Filter ES-DE gamelist.xml entries by curated list or metadata (marks unwanted games as <hidden>true</hidden>)
export def "main filter" [
    ...systems: string # Target ES-DE system name(s) (e.g. arcade genesis snes)
    --all (-a) # Filter all systems under /opt/retro/{roms,gamelists}
    --curated (-c) # Keep only games in the Tiny Best Set: GO! curated list
    --set: int = 128 # Tiny Best Set tier to include with --curated (32, 64, or 128)
    --min-rating (-r): float # Hide games with rating below this threshold (0.0-1.0; 0 to disable)
    --exclude-genre (-g): list<string> # Override excluded genre substrings (case-insensitive)
    --keep-unrated # Keep games that have no <rating> metadata instead of hiding them
    --no-dedupe # Skip deduplicating duplicate titles (revisions/regions)
    --reset # Unhide all games (remove all <hidden> tags)
    --dry-run # Preview which games would be kept/hidden without modifying gamelist.xml
] {
    let targets = if $all {
        if ($systems | is-not-empty) {
            error make {msg: "Cannot specify system names together with --all."}
        }
        discover-filter-systems
    } else {
        $systems | uniq
    }

    if ($targets | is-empty) {
        if $all {
            print $"No systems with ROMs or gamelist.xml found under (retro-dir)"
            return
        }
        error make {msg: "Specify at least one system name or pass --all."}
    }

    run-batch "filtering" $targets {|system|
        filter-system $system --curated=$curated --set $set --min-rating $min_rating --exclude-genre $exclude_genre --keep-unrated=$keep_unrated --no-dedupe=$no_dedupe --reset=$reset --dry-run=$dry_run
    }
}
