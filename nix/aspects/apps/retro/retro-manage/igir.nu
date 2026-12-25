use common.nu *
use completions.nu *
use curation.nu *

def resolve-dat [system: string, dat?: path]: nothing -> string {
    if $dat != null {
        return $dat
    }
    let dats_dir = (retro-dir) | path join "dats"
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

def is-headered [system: string]: nothing -> bool {
    $system in ["atari7800" "atarilynx" "nes" "snes"]
}

def is-arcade [system: string]: nothing -> bool {
    $system in ["arcade" "neogeo"]
}

def igir-write-args [system: string, action: string]: nothing -> list<string> {
    if (is-arcade $system) {
        [$action "zip" "--zip-exclude" "*.chd"]
    } else if (is-headered $system) {
        [$action "zip"]
    } else {
        [$action]
    }
}

def build-arcade-exclude-file [dat_path: path]: nothing -> string {
    let junk = "(?i)(mahjong|mah-jong|quiz|casino|poker|pachinko|hanafuda|shogi|trivia|blackjack|roulette|slot machine|fruit machine|bingo|solitaire|crossword|chess|checkers|reversi|othello|medal|adult|strip|hentai|erotic)"
    let names = (
        parse-dat-games $dat_path
        | where {|row| $row.description =~ $junk }
        | get name
        | uniq
    )
    let excluded = if ($names | is-not-empty) {
        let alts = $names | each {|n| regex-escape $n } | str join "|"
        $"^\(?:($alts)\)$"
    } else {
        ""
    }
    let tmp = mktemp --suffix .txt
    $excluded | save --force $tmp
    $tmp
}

def igir-filter-args [
    system: string
    no_1g1r: bool
    verify: bool
    filter?: path
    exclude_file?: path
]: nothing -> list<string> {
    let headered = is-headered $system
    mut args = []
    if not $verify and not $headered {
        $args = ($args | append ["--input-checksum-quick"])
    }
    if $headered {
        $args = ($args | append ["--header" "**/*"])
    }
    if $system == "snes" {
        $args = ($args | append ["--remove-headers" "smc"])
    }
    if not $no_1g1r {
        $args = ($args | append [
            "--single"
            "--prefer-language"
            "EN"
            "--prefer-region"
            "USA,WORLD"
            "--no-bios"
            "--no-device"
            "--no-unlicensed"
            "--only-retail"
        ])
        if $exclude_file != null {
            $args = ($args | append ["--filter-regex-exclude" $exclude_file])
        } else if not (is-arcade $system) {
            $args = ($args | append [
                "--filter-language"
                "EN"
                "--filter-region"
                "USA,WORLD"
            ])
        }
    }
    if $filter != null {
        $args = ($args | append ["--filter-regex" $filter])
    }
    if (is-arcade $system) {
        $args = ($args | append ["--merge-roms" "fullnonmerged"])
    }
    $args
}

def run-dry-run-report [
    system: string
    dat_path: path
    input_dir: path
    filter_args: list<string>
] {
    let report = mktemp --suffix .csv
    if (is-headered $system) {
        print $"Note: igir `report` does not inspect headers inside .zip archives; headered ($system) ROMs inside .zip files will still be matched when running without --dry-run."
    }
    let args = [
        "report"
        "--dat" $dat_path
        "--input" $input_dir
        "--report-output" $report
        ...$filter_args
    ]
    print $"Running: igir ($args | str join ' ')"
    try {
        ^igir ...$args
        if ($report | path exists) {
            let summary = (
                open $report
                | group-by Status
                | transpose status rows
                | update rows { length }
                | rename status count
                | sort-by status
            )
            print ""
            print ($summary | table)
        }
    } catch {|err|
        rm -f $report
        error make $err
    }
    rm -f $report
}

def resolve-curate-input [system: string, input?: path]: nothing -> string {
    if $input != null {
        $input
    } else {
        let sys_incoming = (incoming-dir) | path join $system
        if ($sys_incoming | path exists) { $sys_incoming } else { (incoming-dir) }
    }
}

def curate-system [
    system: string
    move: bool
    dry_run: bool
    no_1g1r: bool
    verify: bool
    all_roms: bool
    max_set: int
    dat?: path
    input?: path
    filter?: path
] {
    let base = (retro-dir)
    let input_dir = resolve-curate-input $system $input
    let output_dir = $base | path join "roms" $system
    let dat_path = resolve-dat $system $dat

    let curated_res = if ($filter == null) and (not $all_roms) {
        let res = build-curated-dat-filter $system $dat_path $max_set
        if $res.filter_file != null {
            print $"Curated filter for ($system): ($res.matched)/($res.total) DAT entries matched"
        } else {
            print $"Note: no curated list configured for ($system); using full 1G1R."
        }
        $res
    } else {
        {
            filter_file: null
            matched: 0
            total: 0
            rom_names: []
        }
    }
    let effective_filter = if $filter != null { $filter } else { $curated_res.filter_file }
    let tmp_filter = $curated_res.filter_file

    let exclude_file = if (not $no_1g1r) and ($effective_filter == null) and ($system == "arcade") {
        build-arcade-exclude-file $dat_path
    } else {
        null
    }
    let filter_args = (igir-filter-args
        $system
        $no_1g1r
        $verify
        $effective_filter
        $exclude_file
    )

    try {
        if $dry_run {
            (run-dry-run-report
                $system
                $dat_path
                $input_dir
                $filter_args
            )
        } else {
            let action = if $move { "move" } else { "copy" }
            let write_args = igir-write-args $system $action
            mkdir $output_dir
            let args = [
                ...$write_args
                "--dat" $dat_path
                "--input" $input_dir
                "--output" $output_dir
                ...$filter_args
            ]

            print $"Running: igir ($args | str join ' ')"
            ^igir ...$args
        }
    } catch {|err|
        if $exclude_file != null { rm -f $exclude_file }
        if $tmp_filter != null { rm -f $tmp_filter }
        error make $err
    }
    if $exclude_file != null { rm -f $exclude_file }
    if $tmp_filter != null { rm -f $tmp_filter }
}

# Verify, deduplicate (1G1R), and sort curated ROMs into /opt/retro/roms/<system> using igir
export def "main curate" [
    ...systems: string@complete-dats-systems # Target ES-DE system name(s) (e.g. arcade snes psx)
    --dat (-d): path # Path to DAT/XML file (defaults to /opt/retro/dats/<system>.{dat,xml}; single system only)
    --input (-i): path # Input directory with raw ROMs (defaults to ~/retro-incoming/<system> or ~/retro-incoming; single system only)
    --move # Move verified ROMs instead of copying
    --dry-run # Audit against DAT without writing output files
    --all-roms # Disable curated game list filtering and keep full 1G1R set
    --set: int@complete-curated-sets = 128 # Tiny Best Set tier to include in curated mode (32, 64, or 128)
    --no-1g1r # Disable 1G1R and arcade junk filtering (keep all regions/clones)
    --verify # Decompress archives to compute full SHA-1 checksums (slower)
    --filter (-f): path # Optional regex/title allowlist file (overrides curated list; single system only)
] {
    let targets = $systems | uniq
    if ($targets | is-empty) {
        error make {msg: "Specify at least one system name."}
    }
    if ($targets | length) > 1 and (($dat != null) or ($input != null) or ($filter != null)) {
        error make {
            msg: "--dat, --input, and --filter can only be used when curating a single system."
        }
    }

    # Pre-validate DATs and input directories before starting
    for sys in $targets {
        resolve-dat $sys $dat | ignore
        let input_dir = resolve-curate-input $sys $input
        if not ($input_dir | path exists) {
            error make {msg: $"Input directory does not exist: ($input_dir)"}
        }
    }

    run-batch "curating" $targets {|system| (curate-system
            $system
            $move
            $dry_run
            $no_1g1r
            $verify
            $all_roms
            $set
            $dat
            $input
            $filter
        ) }
}

def clean-system [
    system: string
    dry_run: bool
    no_1g1r: bool
    verify: bool
    all_roms: bool
    max_set: int
    dat?: path
    filter?: path
] {
    let roms_root = (retro-dir) | path join "roms"
    let rom_dir = $roms_root | path join $system
    let dat_path = resolve-dat $system $dat

    let curated_res = if ($filter == null) and (not $all_roms) {
        let res = build-curated-dat-filter $system $dat_path $max_set
        if $res.filter_file != null {
            print $"Curated filter for ($system): ($res.matched)/($res.total) DAT entries matched"
        } else {
            print $"Note: no curated list configured for ($system); using full 1G1R."
        }
        $res
    } else {
        {
            filter_file: null
            matched: 0
            total: 0
            rom_names: []
        }
    }
    let effective_filter = if $filter != null { $filter } else { $curated_res.filter_file }
    let tmp_filter = $curated_res.filter_file

    let exclude_file = if (not $no_1g1r) and ($effective_filter == null) and ($system == "arcade") {
        build-arcade-exclude-file $dat_path
    } else {
        null
    }
    let filter_args = (igir-filter-args
        $system
        $no_1g1r
        $verify
        $effective_filter
        $exclude_file
    )

    if $dry_run {
        try {
            (run-dry-run-report
                $system
                $dat_path
                $rom_dir
                $filter_args
            )
        } catch {|err|
            if $exclude_file != null { rm -f $exclude_file }
            if $tmp_filter != null { rm -f $tmp_filter }
            error make $err
        }
        if $exclude_file != null { rm -f $exclude_file }
        if $tmp_filter != null { rm -f $tmp_filter }
        return
    }

    let staging_dir = $roms_root | path join $"($system).clean"
    let backup_dir = $roms_root | path join $"($system).bak"

    if ($backup_dir | path exists) {
        if $exclude_file != null { rm -f $exclude_file }
        if $tmp_filter != null { rm -f $tmp_filter }
        error make {
            msg: $"Backup directory already exists: ($backup_dir). Remove or restore it before cleaning again."
        }
    }
    if ($staging_dir | path exists) {
        rm -rf $staging_dir
    }

    mkdir $staging_dir
    let write_args = igir-write-args $system "copy"
    let args = [
        ...$write_args
        "--dat" $dat_path
        "--input" $rom_dir
        "--output" $staging_dir
        ...$filter_args
    ]
    print $"Running: igir ($args | str join ' ')"
    try {
        ^igir ...$args
    } catch {|err|
        if $exclude_file != null { rm -f $exclude_file }
        if $tmp_filter != null { rm -f $tmp_filter }
        error make $err
    }
    if $exclude_file != null { rm -f $exclude_file }
    if $tmp_filter != null { rm -f $tmp_filter }

    let before_count = ls $rom_dir | where type == file | length
    let after_count = ls $staging_dir | where type == file | length
    let before_size = ^du -sh $rom_dir | split row "\t" | first
    let after_size = ^du -sh $staging_dir | split row "\t" | first

    mv $rom_dir $backup_dir
    mv $staging_dir $rom_dir

    print ""
    print $"Cleaned ($system): ($before_count) files \(($before_size)\) -> ($after_count) files \(($after_size)\)"
    print $"Previous ROMs kept at: ($backup_dir)"
    print $"Once verified in ES-DE, remove backup with: rm -rf ($backup_dir)"
}

# Audit and clean existing /opt/retro/roms/<system> directories in-place (keeps a .bak copy)
export def "main clean" [
    ...systems: string@complete-rom-systems # Target ES-DE system name(s) (e.g. arcade snes psx)
    --all (-a) # Clean all non-empty systems under /opt/retro/roms
    --dat (-d): path # Path to DAT/XML file (defaults to /opt/retro/dats/<system>.{dat,xml}; single system only)
    --dry-run # Audit existing ROMs against the DAT without modifying anything
    --all-roms # Disable curated game list filtering and keep full 1G1R set
    --set: int@complete-curated-sets = 128 # Tiny Best Set tier to include in curated mode (32, 64, or 128)
    --no-1g1r # Disable 1G1R and arcade junk filtering (keep all regions/clones)
    --verify # Decompress archives to compute full SHA-1 checksums (slower)
    --filter (-f): path # Optional regex/title allowlist file (overrides curated list; single system only)
] {
    let roms_root = (retro-dir) | path join "roms"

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
    if ($targets | length) > 1 and (($dat != null) or ($filter != null)) {
        error make {
            msg: "--dat and --filter can only be used when cleaning a single system."
        }
    }

    # Pre-validate ROM dirs, DATs, and absence of .bak dirs before starting
    for sys in $targets {
        let rom_dir = $roms_root | path join $sys
        if not ($rom_dir | path exists) {
            error make {msg: $"ROM directory does not exist: ($rom_dir)"}
        }
        resolve-dat $sys $dat | ignore
        if not $dry_run {
            let backup_dir = $roms_root | path join $"($sys).bak"
            if ($backup_dir | path exists) {
                error make {
                    msg: $"Backup directory already exists: ($backup_dir). Remove or restore it before cleaning again."
                }
            }
        }
    }

    run-batch "cleaning" $targets {|system| (clean-system
            $system
            $dry_run
            $no_1g1r
            $verify
            $all_roms
            $set
            $dat
            $filter
        ) }
}
