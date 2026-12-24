use common.nu *
use completions.nu *

def parse-gamelist [system: string]: nothing -> list<record> {
    let gamelist_path = (retro-dir) | path join "gamelists" $system "gamelist.xml"
    if not ($gamelist_path | path exists) {
        error make {msg: $"No gamelist.xml found for '($system)' at ($gamelist_path)"}
    }

    let parsed = open --raw $gamelist_path | from xml
    $parsed.content
    | default []
    | where tag == "game"
    | each {|entry|
        let children = $entry.content | default []
        let raw_rating = xml-child-text $children "rating"
        let rating = if ($raw_rating | is-not-empty) {
            try { ($raw_rating | into float | math round --precision 2) } catch { null }
        } else {
            null
        }
        let released = xml-child-text $children "releasedate"
        let year = if ($released | str length) >= 4 {
            $released | str substring 0..3
        } else {
            ""
        }
        let hidden_val = xml-child-text $children "hidden" | str lowercase
        let is_hidden = $hidden_val == "true"
        let path_val = xml-child-text $children "path"
        let name_val = xml-child-text $children "name"

        {
            system: $system
            name: (if ($name_val | is-not-empty) { $name_val } else { $path_val | path basename })
            rating: $rating
            genre: (xml-child-text $children "genre")
            year: $year
            players: (xml-child-text $children "players")
            hidden: $is_hidden
            developer: (xml-child-text $children "developer")
            publisher: (xml-child-text $children "publisher")
            path: ($path_val | path basename)
            desc: (xml-child-text $children "desc" | str replace --all --regex '\s+' ' ')
        }
    }
}

# Browse and inspect ES-DE gamelist.xml entries as a table or interactive TUI
export def "main gamelist" [
    ...systems: string@complete-gamelist-systems # Target ES-DE system name(s) (e.g. snes genesis arcade)
    --all (-a) # Show games across all systems with a gamelist.xml
    --explore (-e) # Open in Nushell's interactive table browser (vim keys, / search, q quit)
    --hidden # Show only hidden games (<hidden>true</hidden>)
    --include-hidden (-H) # Include hidden games alongside visible games
    --search (-q): string # Filter by case-insensitive substring match on name, path, genre, publisher, or developer
    --genre (-g): string # Filter by case-insensitive substring match on genre
    --publisher (-p): string # Filter by case-insensitive substring match on publisher
    --developer (-d): string # Filter by case-insensitive substring match on developer
    --sort (-s): string@complete-gamelist-sort = "name" # Sort column (name, rating, year, genre, players, publisher, system)
    --reverse (-r) # Reverse sort order
    --full (-f) # Include extra columns (developer, publisher, path, desc)
    --format: string@complete-gamelist-format = "table" # Output format (table, csv, tsv, json)
] {
    let valid_sorts = [
        "name"
        "rating"
        "year"
        "genre"
        "players"
        "publisher"
        "system"
    ]
    if $sort not-in $valid_sorts {
        error make {
            msg: $"Invalid --sort '($sort)'. Valid: ($valid_sorts | str join ', ')"
        }
    }
    let valid_formats = ["table" "csv" "tsv" "json"]
    if $format not-in $valid_formats {
        error make {
            msg: $"Invalid --format '($format)'. Valid: ($valid_formats | str join ', ')"
        }
    }

    let targets = if $all {
        if ($systems | is-not-empty) {
            error make {msg: "Cannot specify system names together with --all."}
        }
        discover-gamelist-systems
    } else {
        $systems | uniq
    }

    if ($targets | is-empty) {
        if $all {
            print $"No gamelist.xml files found under ((retro-dir) | path join 'gamelists')"
            return
        }
        error make {msg: "Specify at least one system name or pass --all."}
    }

    let all_rows = $targets | each {|sys| parse-gamelist $sys } | flatten
    let total_visible = $all_rows | where {|r| not $r.hidden } | length
    let total_hidden = $all_rows | where {|r| $r.hidden } | length

    mut rows = if $hidden {
        $all_rows | where {|r| $r.hidden }
    } else if $include_hidden {
        $all_rows
    } else {
        $all_rows | where {|r| not $r.hidden }
    }

    if $search != null {
        let q = $search | str lowercase
        $rows = (
            $rows
            | where {|r|
                (($r.name | str lowercase) | str contains $q) or (($r.path | str lowercase) | str contains $q) or (($r.genre | str lowercase) | str contains $q) or (($r.publisher | str lowercase) | str contains $q) or (($r.developer | str lowercase) | str contains $q)
            }
        )
    }

    if $genre != null {
        let g = $genre | str lowercase
        $rows = ($rows | where {|r| ($r.genre | str lowercase) | str contains $g })
    }

    if $publisher != null {
        let p = $publisher | str lowercase
        $rows = ($rows | where {|r| ($r.publisher | str lowercase) | str contains $p })
    }

    if $developer != null {
        let d = $developer | str lowercase
        $rows = ($rows | where {|r| ($r.developer | str lowercase) | str contains $d })
    }

    let sort_col = [$sort] | into cell-path
    $rows = if $sort == "rating" {
        if $reverse {
            $rows | sort-by {|r| $r.rating | default (-1.0) }
        } else {
            $rows | sort-by --reverse {|r| $r.rating | default (-1.0) }
        }
    } else if $reverse {
        $rows | sort-by --ignore-case --reverse $sort_col
    } else {
        $rows | sort-by --ignore-case $sort_col
    }

    let show_system = ($targets | length) > 1 or $all
    let show_hidden_col = $include_hidden or $hidden

    mut cols = []
    if $show_system {
        $cols = ($cols | append "system")
    }
    $cols = ($cols | append ["name" "rating" "genre" "year" "players"])
    if $show_hidden_col {
        $cols = ($cols | append "hidden")
    }
    if $full {
        $cols = ($cols | append ["developer" "publisher" "path" "desc"])
    } else {
        if $publisher != null or $sort == "publisher" {
            $cols = ($cols | append "publisher")
        }
        if $developer != null {
            $cols = ($cols | append "developer")
        }
    }

    let view = $rows | select ...$cols

    if $explore {
        $view | explore --index
        return
    }

    match $format {
        "csv" => (print -n ($view | to csv))
        "tsv" => (print -n ($view | to tsv))
        "json" => (print ($view | to json))
        _ => {
            if ($view | is-empty) {
                print $"No matching games \(($total_visible) visible, ($total_hidden) hidden total\)."
            } else {
                print ($view | table --expand)
                print $"Showing ($view | length) games \(($total_visible) visible, ($total_hidden) hidden total\)"
            }
        }
    }
}
