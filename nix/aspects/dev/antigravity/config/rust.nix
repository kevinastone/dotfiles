{
  flake.aspects.dev.homeManager = {
    programs.antigravity-cli.permissions.allow = [
      # keep-sorted start
      "command(cargo build)"
      "command(cargo check)"
      "command(cargo clippy)"
      "command(cargo fmt)"
      "command(cargo test)"
      "command(rustc)"
      # keep-sorted end
    ];
  };
}
