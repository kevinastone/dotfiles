{ config, inputs, ... }:
{
  flake-file.inputs.homebrew-dbdelve = {
    url = "github:ShayanAbbas1/homebrew-dbdelve";
    flake = false;
  };

  flake.aspects.dbdelve = {
    includes = [ config.flake.aspects.homebrew ];

    darwin = {
      nix-homebrew.taps."shayanabbas1/homebrew-dbdelve" = inputs.homebrew-dbdelve;
      homebrew.casks = [ "dbdelve" ];
    };
  };
}
