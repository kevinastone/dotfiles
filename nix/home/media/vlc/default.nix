{ lib, hostPlatform, ... }:
{
  imports =
    lib.optionals hostPlatform.isDarwin [ ./darwin.nix ]
    ++ lib.optionals hostPlatform.isLinux [ ./linux.nix ];
}
