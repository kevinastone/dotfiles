#!/usr/bin/env nu

# Fetch the shared SOPS age key from 1Password
def main [
  --force (-f) # Overwrite existing key file
] {
    let key_file = (
        $env.SOPS_AGE_KEY_FILE?
        | default ($env.HOME | path join ".config/sops/age/keys.txt")
    )

    if ($key_file | path exists) and (not $force) {
        print -e $"SOPS age key already exists at ($key_file) \(use --force to overwrite\)."
        return
    }

    if (which op | is-empty) {
        print -e "1Password CLI ('op') not found on PATH."
        exit 1
    }

    let key = (^op read "op://Personal/sops-age-key/notesPlain" | str trim)
    let key_dir = $key_file | path dirname
    mkdir $key_dir
    ^chmod 700 $key_dir
    ^install -m 600 /dev/null $key_file
    $"($key)\n" | save --force $key_file
    print $"Wrote SOPS age key to ($key_file)"
}
