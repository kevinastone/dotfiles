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
  home.packages =
    with pkgs;
    [
      (mkShellApplication {
        script = ./clear-tmux-idle-shells.sh;
        runtimeInputs = [ tmux ];
      })
    ]
    ++ lib.optionals pkgs.stdenv.hostPlatform.isDarwin [
      (mkShellApplication {
        script = ./fix-calendar.sh;
      })
    ];
}
