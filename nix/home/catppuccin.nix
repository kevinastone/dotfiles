{
  catppuccin,
  config,
  ...
}:
{
  imports = [
    catppuccin.homeModules.catppuccin
  ];

  catppuccin = rec {
    enable = true;
    autoEnable = enable;
    flavor = "mocha";
  };

  programs.nixvim.colorschemes.catppuccin = {
    enable = true;
    settings.flavour = config.catppuccin.flavor;
  };
}
