{
  flake.aspects.home.homeManager =
    { config, ... }:
    {
      home.file.".hushlogin".text = "";
      xdg.configFile."readline/inputrc".source = ./inputrc;
      home.sessionVariables.INPUTRC = "${config.xdg.configHome}/readline/inputrc";
    };
}
