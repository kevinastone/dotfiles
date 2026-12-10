{
  self,
  ...
}:
{
  homebrew.casks = [ "hammerspoon" ];

  home.file.".hammerspoon" = {
    source = self + "/hammerspoon";
    recursive = true;
  };
}
