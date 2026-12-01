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
in
{
  options.homebrew.brews = mkOption {
    type = with types; listOf str;
    default = [ ];
    example = literalExpression ''
      [
        "mas"
      ]
    '';
    description = ''
      List of formulae to have homebrew install on behalf of home-manager.
    '';
  };

  options.homebrew.casks = mkOption {
    type = with types; listOf str;
    default = [ ];
    example = literalExpression ''
      [
        "alfred"
        "hammerspoon"
        "keepingyouawake"
        "spotify"
      ]
    '';
    description = ''
      List of casks to have homebrew install on behalf of home-manager.
    '';
  };

  options.homebrew.taps = mkOption {
    type = with types; listOf str;
    default = [ ];
    example = literalExpression ''
      [
        "homebrew/services"
      ]
    '';
    description = ''
      List of taps to have homebrew enable on behalf of home-manager.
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
