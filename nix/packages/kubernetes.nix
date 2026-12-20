{ lib, ... }:
(import ./_lib.nix { inherit lib; }).mkPinnedPackage {
  name = "kubernetes";
  version = "1.38.0";
  hash = "sha256-6ozOr5Ml3HMrfA3YD0Qhfaxw9RvDxdB0eE2Aad3eoUo=";
}
