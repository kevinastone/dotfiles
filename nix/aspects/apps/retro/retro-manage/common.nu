export def retro-dir []: nothing -> string {
    $env.RETRO_DATA_DIR? | default "/opt/retro"
}

export def incoming-dir []: nothing -> string {
    $env.HOME | path join "retro-incoming"
}

export def sources-file []: nothing -> string {
    $env.HOME | path join ".config" "retro-manage" "sources.yaml"
}

export def discover-rom-systems []: nothing -> list<string> {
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

export def discover-gamelist-systems []: nothing -> list<string> {
    let gamelists_root = (retro-dir) | path join "gamelists"
    if not ($gamelists_root | path exists) {
        return []
    }
    ls $gamelists_root
    | where type == dir
    | each {|row| $row.name | path basename }
    | where {|sys| ($gamelists_root | path join $sys "gamelist.xml") | path exists }
    | sort
}

export def discover-filter-systems []: nothing -> list<string> {
    let from_gamelists = discover-gamelist-systems
    let from_roms = try { discover-rom-systems } catch { [] }
    $from_gamelists | append $from_roms | uniq | sort
}

export def xml-child-text [children: list<any>, tag_name: string]: nothing -> string {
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

export def run-batch [label: string, targets: list<string>, action: closure] {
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

# Show ROM counts and disk usage under /opt/retro
export def "main status" [] {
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
