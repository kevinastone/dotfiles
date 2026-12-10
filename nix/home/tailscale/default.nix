{ lib, hostPlatform, ... }:
{
  imports = lib.optionals hostPlatform.isDarwin [ ./darwin.nix ];
}
