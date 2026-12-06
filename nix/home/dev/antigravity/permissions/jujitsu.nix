{ config, lib, ... }: {
  programs.antigravity-cli.permissions.allow = lib.optionals config.programs.jujutsu.enable [
    "command(jj status)"
    "command(jj log)"
    "command(jj commit)"
    "command(jj new)"
    "command(jj bookmark)"
    "command(jj abandon)"
    "command(jj squash)"
    "command(jj rebase)"
    "command(jj edit)"
    "command(jj describe)"
    "command(jj diff)"
    "command(jj show)"
    "command(jj restore)"
    "command(jj config get)"
    "command(jj config list)"
    "command(jj op log)"
  ];
}
