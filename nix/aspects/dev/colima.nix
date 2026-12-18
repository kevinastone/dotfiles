{
  flake.aspects.dev.homeManager =
    {
      config,
      lib,
      pkgs,
      hostPlatform,
      ...
    }:
    lib.mkIf hostPlatform.isDarwin {
      services.colima = {
        enable = true;
        dockerPackage = pkgs.docker-client;
        limaHomeDir = "${config.xdg.dataHome}/lima";
        profiles.default = {
          isActive = true;
          setDockerHost = true;
          # Set to true to auto-start Colima at login via launchd
          isService = false;
          mutableSettings = true;
          settings = {
            vmType = "vz";
            rosetta = true;
            mountType = "virtiofs";
          };
        };
      };

      home.packages = with pkgs; [
        lima
      ];

      programs.ssh.includes = [
        "~/${config.services.colima.colimaHomeDir}/ssh_config"
        "~/${config.services.colima.limaHomeDir}/*/ssh.config"
      ];
    };
}
