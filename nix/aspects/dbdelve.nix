{ config, inputs, ... }:
{
  flake-file.inputs.homebrew-dbdelve = {
    url = "github:ShayanAbbas1/homebrew-dbdelve";
    flake = false;
  };

  flake.aspects.dbdelve.includes = with config.flake.aspects.homebrew._; [
    (tap "shayanabbas1/homebrew-dbdelve" inputs.homebrew-dbdelve)
    (cask "dbdelve")
  ];
}
