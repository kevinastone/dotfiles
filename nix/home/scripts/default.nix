{ lib, pkgs, ... }:
let
  mkShellApplication =
    {
      script,
      ...
    }@args:
    pkgs.writeShellApplication (
      {
        name = baseNameOf script;
        text = builtins.readFile script;
      }
      // (removeAttrs args [ "script" ])
    );
in
{
  home.packages = lib.optionals pkgs.stdenv.hostPlatform.isDarwin [
    (mkShellApplication {
      script = ./fix-calendar.sh;
    })
  ];
}
