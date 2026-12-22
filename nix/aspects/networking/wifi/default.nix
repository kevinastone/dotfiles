{ config, ... }:
let
  base = {
    includes = [
      config.flake.aspects.networkd._.wireless
      config.flake.aspects.sops
    ];

    nixos = {
      key = "nix/aspects/networking/wifi/default.nix#base";

      networking.wireless = {
        enable = true;
        extraConfig = ''
          country=US
        '';
      };
    };
  };

  mkProfile = name: {
    includes = [ base ];

    nixos =
      { config, ... }:
      let
        secretName = "wifi_${name}";
      in
      {
        sops.secrets.${secretName} = {
          sopsFile = ./${name}.sops.yaml;
          key = "wpa_supplicant";
          owner = "wpa_supplicant";
          group = "wpa_supplicant";
        };

        networking.wireless.extraConfigFiles = [
          config.sops.secrets.${secretName}.path
        ];
      };
  };
in
{
  flake.aspects.wifi = mkProfile "home" // {
    provides = {
      profile = mkProfile;
      profiles = names: {
        includes = map mkProfile names;
      };
    };
  };
}
