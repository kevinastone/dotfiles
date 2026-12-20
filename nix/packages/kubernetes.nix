{ lib, ... }:
(import ./_lib.nix { inherit lib; }).mkPinnedPackage {
  name = "kubernetes";
  version = "1.37.4";
  hash = "sha256-0LvsFFb4hvgD55Z5LtUmYbas56nEl+LZeSMORn06lvs=";
}
