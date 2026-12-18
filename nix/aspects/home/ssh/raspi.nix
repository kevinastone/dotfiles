{
  flake.aspects.home.homeManager =
    { lib, ... }:
    let
      sshLib = import ./_lib.nix { inherit lib; };
    in
    {
      programs.ssh.settings."raspberrypi.local" = sshLib.ignoreHostKeys;
    };
}
