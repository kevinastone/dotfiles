use common.nu *

export def complete-shells []: nothing -> list<record<value: string, description: string>> {
    [
        {value: "fish", description: "Fish shell completions"}
        {value: "zsh", description: "Zsh shell completions"}
        {value: "bash", description: "Bash shell completions"}
    ]
}

export def complete-dats-systems []: nothing -> list<string> {
    let dats_file = $env.RETRO_DATS_FILE? | default ""
    if ($dats_file | is-not-empty) and ($dats_file | path exists) {
        try {
            open $dats_file | columns | sort
        } catch {
            []
        }
    } else {
        []
    }
}

export def complete-rom-systems []: nothing -> list<string> {
    let roms = try { discover-rom-systems } catch { [] }
    if ($roms | is-not-empty) {
        $roms
    } else {
        complete-dats-systems
    }
}

export def complete-filter-systems []: nothing -> list<string> {
    let systems = try { discover-filter-systems } catch { [] }
    if ($systems | is-not-empty) {
        $systems
    } else {
        complete-dats-systems
    }
}

export def complete-gamelist-systems []: nothing -> list<string> {
    let systems = try { discover-gamelist-systems } catch { [] }
    if ($systems | is-not-empty) {
        $systems
    } else {
        complete-dats-systems
    }
}

export def complete-thumbnail-systems []: nothing -> list<string> {
    let thumbs_file = $env.RETRO_THUMBNAILS_FILE? | default ""
    let supported = if ($thumbs_file | is-not-empty) and ($thumbs_file | path exists) {
        try {
            open $thumbs_file | columns | sort
        } catch {
            []
        }
    } else {
        []
    }
    let roms = try {
        discover-rom-systems | where {|s| $s in $supported }
    } catch {
        []
    }
    if ($roms | is-not-empty) {
        $roms
    } else {
        $supported
    }
}

export def complete-fetch-sources []: nothing -> list<record<value: string, description: string>> {
    let cfg = (sources-file)
    if ($cfg | path exists) {
        try {
            open $cfg
            | transpose alias val
            | sort-by alias
            | each {|row|
                if ($row.val | describe | str starts-with "record") {
                    let subkeys = $row.val | columns | sort
                    let parent = {
                        value: $row.alias
                        description: $"all: ($subkeys | str join ', ')"
                    }
                    let children = (
                        $subkeys
                        | each {|k|
                            {
                                value: $"($row.alias):($k)"
                                description: ($row.val | get $k | into string)
                            }
                        }
                    )
                    [$parent] | append $children
                } else {
                    [{value: $row.alias description: ($row.val | into string)}]
                }
            }
            | flatten
        } catch {
            []
        }
    } else {
        []
    }
}

export def complete-scrape-sources []: nothing -> list<record<value: string, description: string>> {
    [
        {
            value: "screenscraper"
            description: "ScreenScraper (default, best for consoles)"
        }
        {
            value: "arcadedb"
            description: "ArcadeDB (best for arcade/fbneo/neogeo)"
        }
        {value: "thegamesdb", description: "TheGamesDB"}
        {value: "mobygames", description: "MobyGames"}
    ]
}

export def complete-thumbnail-types []: nothing -> list<record<value: string, description: string>> {
    [
        {value: "covers", description: "Box art covers"}
        {value: "screenshots", description: "In-game screenshots"}
        {value: "titlescreens", description: "Title screens"}
        {
            value: "covers,screenshots,titlescreens"
            description: "All media types (default)"
        }
    ]
}

export def complete-curated-sets []: nothing -> list<record<value: string, description: string>> {
    [
        {value: "32", description: "Tiny Best Set 32GB base set"}
        {value: "64", description: "Tiny Best Set 64GB expansion"}
        {value: "128", description: "Tiny Best Set 128GB full set (default)"}
    ]
}

export def complete-gamelist-sort []: nothing -> list<record<value: string, description: string>> {
    [
        {value: "name", description: "Sort alphabetically by title (default)"}
        {value: "rating", description: "Sort by rating (highest first)"}
        {value: "year", description: "Sort by release year"}
        {value: "genre", description: "Sort by genre"}
        {value: "players", description: "Sort by player count"}
        {value: "publisher", description: "Sort by publisher"}
        {value: "system", description: "Sort by system name"}
    ]
}

export def complete-gamelist-format []: nothing -> list<record<value: string, description: string>> {
    [
        {value: "table", description: "Pretty Nushell table (default)"}
        {value: "csv", description: "CSV output (for piping to qsv/etc.)"}
        {value: "tsv", description: "TSV output"}
        {value: "json", description: "JSON output"}
    ]
}

def normalize-candidates [items: list<any>]: nothing -> list<record<value: string, description: string>> {
    $items
    | each {|item|
        if ($item | describe | str starts-with "record") {
            {
                value: ($item.value | into string)
                description: ($item.description? | default "" | into string)
            }
        } else {
            {
                value: ($item | into string)
                description: ""
            }
        }
    }
}

def emit-candidates [name: string, format: string] {
    let raw = match $name {
        "complete-shells" => (complete-shells)
        "complete-dats-systems" => (complete-dats-systems)
        "complete-rom-systems" => (complete-rom-systems)
        "complete-filter-systems" => (complete-filter-systems)
        "complete-gamelist-systems" => (complete-gamelist-systems)
        "complete-thumbnail-systems" => (complete-thumbnail-systems)
        "complete-fetch-sources" => (complete-fetch-sources)
        "complete-scrape-sources" => (complete-scrape-sources)
        "complete-thumbnail-types" => (complete-thumbnail-types)
        "complete-curated-sets" => (complete-curated-sets)
        "complete-gamelist-sort" => (complete-gamelist-sort)
        "complete-gamelist-format" => (complete-gamelist-format)
        _ => []
    }
    let items = normalize-candidates $raw
    if ($items | is-empty) {
        return
    }
    let out = match $format {
        "fish" => (
            $items
            | each {|it|
                if ($it.description | is-not-empty) {
                    $"($it.value)\t($it.description)"
                } else {
                    $it.value
                }
            }
            | str join "\n"
        )
        "zsh" => (
            $items
            | each {|it|
                let val = $it.value | str replace --all ":" "\\:"
                if ($it.description | is-not-empty) {
                    $"($val):($it.description)"
                } else {
                    $val
                }
            }
            | str join "\n"
        )
        _ => ($items | get value | str join "\n")
    }
    print $out
}

def introspect-subcommands []: nothing -> list<record> {
    scope commands
    | where {|c| ($c.name | str starts-with "main ") and ($c.type == "custom") }
    | sort-by name
    | each {|c|
        let sub = $c.name | str replace --regex '^main ' ''
        let params = (
            $c.signatures
            | values
            | first
            | where {|p| $p.parameter_type not-in ["input" "output"] }
            | where {|p|
                not ($sub == "completions" and ($p.parameter_name in ["complete" "format"]))
            }
        )
        {
            name: $sub
            description: ($c.description? | default "" | str trim)
            params: $params
        }
    }
}

def escape-fish [s: string]: nothing -> string {
    $s | str replace --all "\\" "\\\\" | str replace --all "'" "\\'"
}

def escape-zsh-sq [s: string]: nothing -> string {
    $s | str replace --all "'" "'\\''"
}

def escape-zsh-desc [s: string]: nothing -> string {
    $s
    | str replace --all "\\" "\\\\"
    | str replace --all "[" "\\["
    | str replace --all "]" "\\]"
    | str replace --all ":" "\\:"
    | str replace --all "'" "'\\''"
}

def generate-fish [subcommands: list<record>]: nothing -> string {
    let sub_names = $subcommands | get name | str join " "
    mut lines = [
        "# Generated by `retro-manage completions fish`"
        "complete -c retro-manage -f"
        $"set -l __retro_manage_subcommands ($sub_names)"
        ""
        "# Top-level flags and subcommands"
        "complete -c retro-manage -n \"not __fish_seen_subcommand_from $__retro_manage_subcommands\" -s h -l help -d 'Display the help message'"
    ]

    for sub in $subcommands {
        let desc = escape-fish $sub.description
        $lines = (
            $lines
            | append $"complete -c retro-manage -n \"not __fish_seen_subcommand_from $__retro_manage_subcommands\" -a '($sub.name)' -d '($desc)'"
        )
    }

    for sub in $subcommands {
        $lines = ($lines | append "" $"# Subcommand: ($sub.name)")
        let cond = $"__fish_seen_subcommand_from ($sub.name)"
        $lines = (
            $lines
            | append $"complete -c retro-manage -n \"($cond)\" -s h -l help -d 'Display the help message'"
        )

        for p in $sub.params {
            let desc = escape-fish ($p.description? | default "")
            let short_part = if $p.short_flag != null { $" -s ($p.short_flag)" } else { "" }

            if $p.parameter_type == "switch" {
                $lines = (
                    $lines
                    | append $"complete -c retro-manage -n \"($cond)\"($short_part) -l ($p.parameter_name) -d '($desc)'"
                )
            } else if $p.parameter_type == "named" {
                if $p.completion != null {
                    $lines = (
                        $lines
                        | append (
                            "complete -c retro-manage -n \"" + $cond + "\"" + $short_part + " -l " + $p.parameter_name + " -x -a '(retro-manage completions --complete " + $p.completion + " --format fish 2>/dev/null)' -d '" + $desc + "'"
                        )
                    )
                } else if $p.syntax_shape == "path" {
                    $lines = (
                        $lines
                        | append $"complete -c retro-manage -n \"($cond)\"($short_part) -l ($p.parameter_name) -r -F -d '($desc)'"
                    )
                } else {
                    $lines = (
                        $lines
                        | append $"complete -c retro-manage -n \"($cond)\"($short_part) -l ($p.parameter_name) -r -d '($desc)'"
                    )
                }
            } else if $p.parameter_type in ["positional" "rest"] {
                if $p.completion != null {
                    let file_flag = if $p.completion == "complete-fetch-sources" { " -F" } else { "" }
                    $lines = (
                        $lines
                        | append (
                            "complete -c retro-manage -n \"" + $cond + "\"" + $file_flag + " -a '(retro-manage completions --complete " + $p.completion + " --format fish 2>/dev/null)'"
                        )
                    )
                } else if $p.syntax_shape == "path" {
                    $lines = (
                        $lines
                        | append $"complete -c retro-manage -n \"($cond)\" -F"
                    )
                }
            }
        }
    }

    ($lines | str join "\n") + "\n"
}

def generate-zsh [subcommands: list<record>]: nothing -> string {
    mut lines = [
        "#compdef retro-manage"
        "# Generated by `retro-manage completions zsh`"
        ""
        "_retro_manage_complete() {"
        "  local -a items"
        "  items=(${(f)\"$(retro-manage completions --complete \"$1\" --format zsh 2>/dev/null)\"})"
        "  _describe -t values \"$1\" items"
        "}"
        ""
        "_retro_manage_complete_with_files() {"
        "  _retro_manage_complete \"$1\""
        "  _files"
        "}"
        ""
        "_retro-manage() {"
        "  local context state state_descr line"
        "  typeset -A opt_args"
        ""
        "  _arguments -C \\"
        "    '(-h --help)'{-h,--help}'[Display the help message]' \\"
        "    '1:subcommand:->subcmd' \\"
        "    '*::arg:->args'"
        ""
        "  case $state in"
        "    subcmd)"
        "      local -a commands=("
    ]

    for sub in $subcommands {
        let desc = escape-zsh-sq $sub.description
        $lines = ($lines | append $"        '($sub.name):($desc)'")
    }

    $lines = ($lines | append [
        "      )"
        "      _describe -t commands 'retro-manage command' commands"
        "      ;;"
        "    args)"
        "      case $line[1] in"
    ])

    for sub in $subcommands {
        $lines = ($lines | append ("        " + $sub.name + ")"))
        mut specs = ["'(-h --help)'{-h,--help}'[Display the help message]'"]

        mut pos_idx = 1
        for p in $sub.params {
            let desc = escape-zsh-desc ($p.description? | default "")
            let long = $p.parameter_name
            let short = $p.short_flag

            if $p.parameter_type == "switch" {
                let spec = if $short != null {
                    "'(-" + $short + " --" + $long + ")'{-" + $short + ",--" + $long + "}'[" + $desc + "]'"
                } else {
                    "'--" + $long + "[" + $desc + "]'"
                }
                $specs = ($specs | append $spec)
            } else if $p.parameter_type == "named" {
                let action = if $p.completion != null {
                    ":_retro_manage_complete " + $p.completion
                } else if $p.syntax_shape == "path" {
                    ":_files"
                } else {
                    ":"
                }
                let spec = if $short != null {
                    "'(-" + $short + " --" + $long + ")'{-" + $short + ",--" + $long + "}'[" + $desc + "]:" + $long + $action + "'"
                } else {
                    "'--" + $long + "[" + $desc + "]:" + $long + $action + "'"
                }
                $specs = ($specs | append $spec)
            } else if $p.parameter_type in ["positional" "rest"] {
                let action = if $p.completion == "complete-fetch-sources" {
                    $":_retro_manage_complete_with_files ($p.completion)"
                } else if $p.completion != null {
                    $":_retro_manage_complete ($p.completion)"
                } else if $p.syntax_shape == "path" {
                    ":_files"
                } else {
                    ":"
                }
                let prefix = if $p.parameter_type == "rest" { "*" } else { $"($pos_idx)" }
                if $p.parameter_type == "positional" {
                    $pos_idx = $pos_idx + 1
                }
                $specs = ($specs | append $"'($prefix):($long)($action)'")
            }
        }

        $lines = ($lines | append "          _arguments -s -S \\")
        let last_idx = ($specs | length) - 1
        for entry in ($specs | enumerate) {
            let suffix = if $entry.index == $last_idx { "" } else { " \\" }
            $lines = ($lines | append $"            ($entry.item)($suffix)")
        }
        $lines = ($lines | append "          ;;")
    }

    $lines = ($lines | append [
        "      esac"
        "      ;;"
        "  esac"
        "}"
        ""
        "compdef _retro-manage retro-manage"
    ])

    ($lines | str join "\n") + "\n"
}

def generate-bash [subcommands: list<record>]: nothing -> string {
    let sub_names = $subcommands | get name | str join " "
    mut lines = [
        "# Generated by `retro-manage completions bash`"
        "_retro_manage_completions() {"
        "  local cur prev subcmd"
        "  cur=\"${COMP_WORDS[COMP_CWORD]}\""
        "  prev=\"${COMP_WORDS[COMP_CWORD-1]}\""
        ""
        "  if [[ $COMP_CWORD -eq 1 ]]; then"
        (
            '    COMPREPLY=( $(compgen -W "' + $sub_names + ' -h --help" -- "$cur") )'
        )
        "    return 0"
        "  fi"
        ""
        "  subcmd=\"${COMP_WORDS[1]}\""
        "  case \"$subcmd\" in"
    ]

    for sub in $subcommands {
        $lines = ($lines | append ("    " + $sub.name + ")"))
        let named_params = $sub.params | where parameter_type == "named"
        if ($named_params | is-not-empty) {
            $lines = ($lines | append "      case \"$prev\" in")
            for p in $named_params {
                let pat = if $p.short_flag != null {
                    "-" + $p.short_flag + "|--" + $p.parameter_name
                } else {
                    "--" + $p.parameter_name
                }
                if $p.completion != null {
                    $lines = ($lines | append [
                        ("        " + $pat + ")")
                        ('          COMPREPLY=( $(compgen -W "$(retro-manage completions --complete ' + $p.completion + ' --format plain 2>/dev/null)" -- "$cur") )')
                        "          return 0"
                        "          ;;"
                    ])
                } else if $p.syntax_shape == "path" {
                    $lines = ($lines | append [
                        ("        " + $pat + ")")
                        "          COMPREPLY=( $(compgen -f -- \"$cur\") )"
                        "          return 0"
                        "          ;;"
                    ])
                }
            }
            $lines = ($lines | append "      esac")
        }

        let flag_words = (
            $sub.params
            | where {|p| $p.parameter_type in ["switch" "named"] }
            | each {|p|
                if $p.short_flag != null {
                    [$"-($p.short_flag)" $"--($p.parameter_name)"]
                } else {
                    [$"--($p.parameter_name)"]
                }
            }
            | flatten
            | append ["-h" "--help"]
            | str join " "
        )

        $lines = ($lines | append [
            "      if [[ \"$cur\" == -* ]]; then"
            ('        COMPREPLY=( $(compgen -W "' + $flag_words + '" -- "$cur") )')
            "        return 0"
            "      fi"
        ])

        let pos = $sub.params | where {|p| $p.parameter_type in ["positional" "rest"] } | get 0?
        if $pos != null {
            if $pos.completion == "complete-fetch-sources" {
                $lines = ($lines | append [
                    "      local aliases"
                    "      aliases=\"$(retro-manage completions --complete complete-fetch-sources --format plain 2>/dev/null)\""
                    "      COMPREPLY=( $(compgen -W \"$aliases\" -- \"$cur\") $(compgen -f -- \"$cur\") )"
                ])
            } else if $pos.completion != null {
                $lines = (
                    $lines
                    | append (
                        '      COMPREPLY=( $(compgen -W "$(retro-manage completions --complete ' + $pos.completion + ' --format plain 2>/dev/null)" -- "$cur") )'
                    )
                )
            } else if $pos.syntax_shape == "path" {
                $lines = ($lines | append "      COMPREPLY=( $(compgen -f -- \"$cur\") )")
            }
        }

        $lines = ($lines | append "      ;;")
    }

    $lines = ($lines | append [
        "  esac"
        "}"
        ""
        "complete -F _retro_manage_completions retro-manage"
    ])

    ($lines | str join "\n") + "\n"
}

# Generate shell completion scripts (fish, zsh, bash)
export def "main completions" [
    shell?: string@complete-shells # Target shell (fish, zsh, bash)
    --complete: string # Internal: emit completion candidates for a named completer
    --format: string = "plain" # Output format for --complete (plain, fish, zsh)
] {
    if $complete != null {
        emit-candidates $complete $format
        return
    }

    if $shell == null {
        error make {msg: "Specify a target shell: fish, zsh, or bash."}
    }

    let subcommands = introspect-subcommands
    match $shell {
        "fish" => (print -n (generate-fish $subcommands))
        "zsh" => (print -n (generate-zsh $subcommands))
        "bash" => (print -n (generate-bash $subcommands))
        _ => {
            error make {msg: $"Unsupported shell '($shell)'. Supported: fish, zsh, bash."}
        }
    }
}
