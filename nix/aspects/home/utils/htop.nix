{ config, ... }:
{
  flake.aspects.home = {
    includes = [
      (config.flake.aspects.sudo-nopasswd._.executable ({ config, ... }: config.programs.htop.package))
    ];

    homeManager.programs.htop = {
      enable = true;
      settings = {
        # NixOS-friendly command display (hide /nix/store/<hash>-... clutter)
        show_program_path = false;
        highlight_base_name = true;
        show_merged_command = true;
        strip_exe_from_cmdline = true;
        find_comm_in_cmdline = true;
        update_process_names = true;

        # Readability & signal-to-noise
        highlight_megabytes = true;
        highlight_threads = true;
        hide_kernel_threads = true;
        hide_userland_threads = true;
        shadow_other_users = false;
        header_margin = true;

        # Hardware / CPU details (Linux; ignored gracefully on Darwin)
        detailed_cpu_time = true;
        show_cpu_frequency = true;
        show_cpu_temperature = true;
      };
    };
  };
}
