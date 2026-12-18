{
  flake.aspects.dev.homeManager =
    { pkgs, ... }:
    {
      home.packages = with pkgs; [
        nixfmt
        nil
        nixd
      ];
    };
}
