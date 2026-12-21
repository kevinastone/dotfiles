{ config, ... }:
{
  flake.aspects.realtime = {
    nixos =
      { pkgs, ... }:
      {
        key = "nix/aspects/system/realtime.nix#nixos";

        boot.kernelParams = [
          "preempt=full"
          "threadirqs"
        ];

        security.pam.loginLimits = [
          {
            domain = "@wheel";
            type = "-";
            item = "rtprio";
            value = "99";
          }
          {
            domain = "@wheel";
            type = "-";
            item = "memlock";
            value = "unlimited";
          }
        ];

        environment.systemPackages = [ pkgs.rt-tests ];
      };

    # Mainline Linux 6.12+ PREEMPT_RT kernel (compiles kernel from source)
    provides.kernel = {
      includes = [ config.flake.aspects.realtime ];
      nixos =
        { lib, ... }:
        {
          key = "nix/aspects/system/realtime.nix#kernel";

          boot.kernelPatches = [
            {
              name = "preempt-rt";
              patch = null;
              structuredExtraConfig = with lib.kernel; {
                EXPERT = yes;
                PREEMPT_RT = yes;
                PREEMPT = lib.mkForce no;
                PREEMPT_LAZY = lib.mkForce no;
                PREEMPT_VOLUNTARY = lib.mkForce no;
              };
            }
          ];
        };
    };
  };
}
