{ pkgs, ... }:
{
  imports = [
    ./node
  ];

  home.packages = with pkgs; [
    typescript
  ];
}
