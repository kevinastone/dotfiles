{ config, ... }:
let
  inherit (config.k8sCluster) vip;
in
{
  flake.aspects.home.homeManager =
    { lib, ... }:
    let
      sshLib = import ./_lib.nix { inherit lib; };
    in
    {
      programs.ssh.settings.${vip} = sshLib.ignoreHostKeys;
    };
}
