{
  flake.aspects.zed.homeManager = {
    programs.zed-editor.userSettings = {
      # agent_servers.antigravity-acp.type = "registry";
      agent = {
        dock = "right";
        button = false;
        threads_sidebar = {
          auto_open = false;
          position = "right";
        };
      };
    };
  };
}
