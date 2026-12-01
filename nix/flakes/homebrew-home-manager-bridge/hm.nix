{
  lib,
  ...
}:

let
  inherit (lib)
    literalExpression
    mkOption
    types
    ;

  entryType = types.either types.str (
    types.submodule {
      freeformType = types.attrsOf types.anything;
      options.name = mkOption {
        type = types.str;
        description = "Name of the Homebrew entry.";
      };
    }
  );
in
{
  options.homebrew.brews = mkOption {
    type = types.listOf entryType;
    default = [ ];
    example = literalExpression ''
      [
        "mas"
        {
          name = "postgresql@16";
          restart_service = "changed";
        }
      ]
    '';
    description = ''
      List of formulae (strings or nix-darwin brew attribute sets) to have
      homebrew install on behalf of home-manager.
    '';
  };

  options.homebrew.casks = mkOption {
    type = types.listOf entryType;
    default = [ ];
    example = literalExpression ''
      [
        "alfred"
        "hammerspoon"
        "keepingyouawake"
        {
          name = "spotify";
          greedy = true;
        }
      ]
    '';
    description = ''
      List of casks (strings or nix-darwin cask attribute sets) to have
      homebrew install on behalf of home-manager.
    '';
  };

  options.homebrew.taps = mkOption {
    type = types.listOf entryType;
    default = [ ];
    example = literalExpression ''
      [
        "homebrew/services"
        {
          name = "user/tap-repo";
          trusted = true;
        }
      ]
    '';
    description = ''
      List of taps (strings or nix-darwin tap attribute sets) to have
      homebrew enable on behalf of home-manager.
    '';
  };

  options.homebrew.masApps = mkOption {
    type = with types; attrsOf ints.positive;
    default = { };
    example = literalExpression ''
      {
        "1Password for Safari" = 1569813296;
      }
    '';
    description = ''
      List of Mac App Store app to have homebrew install on behalf of home-manager.
    '';
  };
}
