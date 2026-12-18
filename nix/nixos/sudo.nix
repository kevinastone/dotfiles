{ lib, ... }:
{
  security.sudo.wheelNeedsPassword = lib.mkDefault false;
}
