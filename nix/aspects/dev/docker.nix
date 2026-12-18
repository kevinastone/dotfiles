{
  flake.aspects.dev.homeManager =
    { pkgs, ... }:
    {
      programs.docker-cli.enable = true;

      home.packages = with pkgs; [
        docker-client
        docker-compose
        docker-buildx
      ];

      programs.nixvim.plugins.lsp.servers = {
        dockerls.enable = true;
        docker_compose_language_service.enable = true;
      };

      programs.zed-editor.extensions = [
        "dockerfile"
      ];
    };
}
