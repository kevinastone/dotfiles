{
  flake.aspects.iperf3.nixos = {
    key = "nix/aspects/services/iperf3.nix#nixos";

    services.iperf3 = {
      enable = true;
      openFirewall = true;
    };

    # services.iperf3.openFirewall only opens TCP; also allow UDP for `iperf3 -u`
    networking.firewall.allowedUDPPorts = [ 5201 ];
  };
}
