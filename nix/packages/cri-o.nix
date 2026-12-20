{ lib, ... }:
(import ./_lib.nix { inherit lib; }).mkPinnedPackage {
  name = "cri-o";
  attr = "cri-o-unwrapped";
  version = "1.37.5";
  hash = "sha256-D+n4118YAp+8y0Sxtl35dXivKd4zO1UWmxuYDVeAwtk=";
}
