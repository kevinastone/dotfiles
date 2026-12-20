{
  lib,
  stdenv,
  fetchFromGitHub,
  pkg-config,
  which,
  pciutils,
  libmd,
}:

stdenv.mkDerivation {
  pname = "mesaflash";
  version = "3.5.17";

  src = fetchFromGitHub {
    owner = "LinuxCNC";
    repo = "mesaflash";
    rev = "11e6f8571cc79d3acae57274aa57c4b99d26cb3f";
    hash = "sha256-/OgYwSxURLtQPazugfT1KeGr3SZlQwmYL3umT6yJylk=";
  };

  nativeBuildInputs = [
    pkg-config
    which
  ];

  buildInputs = [
    pciutils
    libmd
  ];

  # Set via env (not makeFlags) so upstream's `CFLAGS ?= ...` uses it while
  # still allowing `CFLAGS += -std=c99 ...` in the Makefile to append.
  env.CFLAGS = "-O2 -Wall -Wextra";

  makeFlags = [
    "CC=${stdenv.cc.targetPrefix}cc"
    "AR=${stdenv.cc.targetPrefix}ar"
    "RANLIB=${stdenv.cc.targetPrefix}ranlib"
    "PKG_CONFIG=${stdenv.cc.targetPrefix}pkg-config"
  ];

  installFlags = [
    "OWNERSHIP="
    "DESTDIR=${placeholder "out"}"
  ];

  enableParallelBuilding = true;

  meta = {
    description = "Configuration and diagnostic tool for Mesa Electronics FPGA boards";
    homepage = "https://github.com/LinuxCNC/mesaflash";
    license = lib.licenses.gpl2Plus;
    platforms = lib.platforms.linux;
    mainProgram = "mesaflash";
  };
}
