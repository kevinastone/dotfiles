{
  catppuccin,
  config,
  ...
}:
{
  imports = [
    catppuccin.homeModules.catppuccin
  ];

  catppuccin = {
    enable = true;
    flavor = "mocha";
  };

  programs.nixvim.colorschemes.catppuccin = {
    enable = true;
    settings.flavour = config.catppuccin.flavor;
  };
}
