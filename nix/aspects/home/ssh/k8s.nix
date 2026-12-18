{
  flake.aspects.home.homeManager =
    { lib, ... }:
    let
      sshLib = import ./_lib.nix { inherit lib; };
    in
    {
      programs.ssh.settings."192.168.120.3" = sshLib.ignoreHostKeys;
    };
}
