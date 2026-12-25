{
  flake.aspects.home.homeManager.programs.bottom = {
    enable = true;
    settings = {
      flags = {
        # Show actual memory values (MB/GB) in process list
        mem_as_value = true;
        # Denser tables with scroll position indicator
        hide_table_gap = true;
        show_table_scroll_position = true;
      };

      processes = {
        # Keep short process names by default (avoids /nix/store/<hash>-... clutter; toggle with Shift+P)
        process_command = false;
        # Group identical processes together by default (toggle with Tab)
        default_grouped = true;
      };

      memory = {
        # Show cache/buffer memory separately on Linux
        cache_memory = true;
      };

      network = {
        # Display network throughput in binary bytes/s (KiB/s, MiB/s)
        use_bytes = true;
        use_binary_prefix = true;
      };

      # Declutter the disk widget on NixOS/Linux and macOS APFS system volumes
      disk.mount_filter = {
        is_list_ignored = true;
        regex = true;
        list = [
          "^/nix/store$"
          "^/boot(/.*)?$"
          "^/run/.*"
          "^/System/Volumes/(VM|Preboot|Update|xarts|iSCPreboot|Hardware|Recovery)$"
        ];
      };
    };
  };
}
