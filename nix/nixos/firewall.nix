{ lib, ... }:
{
  # Enabled fleet-wide by default; aspects that manage their own dataplane
  # (e.g. kubernetes/Cilium) override this via lib.mkDefault false.
  networking.firewall.enable = lib.mkOptionDefault true;
}
