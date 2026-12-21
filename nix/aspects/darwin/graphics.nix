{ config, ... }:
{
  flake.aspects.graphics.includes = [
    (config.flake.aspects.homebrew._.mas {
      "Affinity Designer" = 824171161;
      "PDF Expert" = 1055273043;
      "Pixelmator Pro" = 1289583905;
    })
  ];
}
