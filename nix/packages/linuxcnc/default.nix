{
  lib,
  stdenv,
  fetchFromGitHub,
  runtimeShell,
  autoconf,
  automake,
  pkg-config,
  gettext,
  intltool,
  asciidoc,
  groff,
  makeWrapper,
  wrapGAppsHook3,
  qt5,
  python313,
  boost,
  libepoxy,
  libGL,
  libGLU,
  gtk3,
  gtksourceview4,
  librsvg,
  gobject-introspection,
  libmodbus,
  libgpiod_1,
  libedit,
  libtirpc,
  libusb1,
  libx11,
  libxmu,
  libxinerama,
  tcl,
  tk,
  tclPackages,
  procps,
  psmisc,
  util-linux,
  coreutils,
  gnugrep,
  gnused,
  gawk,
  which,
  mesa-demos,
}:

let
  # LinuxCNC 2.9 C/Tcl bindings (and nixpkgs tclPackages) target Tcl/Tk 8.6;
  # Python 3.14 moved to Tcl/Tk 9.0, so pin to Python 3.13.
  python = python313;
  yapps2 = python.pkgs.callPackage ./yapps2.nix { };

  pythonEnv = python.withPackages (
    ps:
    (with ps; [
      configobj
      dbus-python
      numpy
      pillow
      psutil
      pycairo
      pygobject3
      pymodbus
      pyopengl
      pyqt5
      pyserial
      qscintilla
      tkinter
      xlib
    ])
    ++ [ yapps2 ]
  );

  tclLibs = [
    tclPackages.blt
    tclPackages.bwidget
    tclPackages.tclreadline
    tclPackages.tclx
  ];

  boostPython = boost.override {
    enablePython = true;
    inherit python;
  };
in
stdenv.mkDerivation rec {
  pname = "linuxcnc";
  version = "2.9.10";

  src = fetchFromGitHub {
    owner = "LinuxCNC";
    repo = "linuxcnc";
    tag = "v${version}";
    hash = "sha256-q/tuSBJ14bCTax2mnq3R/1gSTKgb6jBpNVbf5oPPy0E=";
  };

  sourceRoot = "${src.name}/src";

  # The build lives in src/ but writes into sibling directories (scripts/, bin/, lib/, rtlib/).
  postUnpack = ''
    chmod -R u+w "${src.name}"
  '';

  nativeBuildInputs = [
    autoconf
    automake
    pkg-config
    gettext
    intltool
    asciidoc
    groff
    makeWrapper
    wrapGAppsHook3
    qt5.wrapQtAppsHook
    gobject-introspection
    pythonEnv
    procps
    psmisc
    util-linux
  ];

  buildInputs = [
    pythonEnv
    boostPython
    libepoxy
    libGL
    libGLU
    gtk3
    gtksourceview4
    librsvg
    libmodbus
    libgpiod_1
    libedit
    libtirpc
    libusb1
    libx11
    libxmu
    libxinerama
    tcl
    tk
    qt5.qtbase
    qt5.qtsvg
  ]
  ++ tclLibs;

  patches = [ ./rtapi-app-wrapper.patch ];
  patchFlags = [ "-p2" ];

  postPatch = ''
    # Some install paths in upstream Makefile bypass prefix/sysconfdir/datadir.
    substituteInPlace Makefile \
      --replace-fail '$(DESTDIR)/lib/linuxcnc' '$(DESTDIR)$(libdir)/linuxcnc' \
      --replace-fail '$(DESTDIR)/etc/X11/app-defaults' '$(DESTDIR)$(sysconfdir)/X11/app-defaults' \
      --replace-fail '$(DESTDIR)/usr/share/applications/' '$(DESTDIR)$(datadir)/applications/'

    # nixpkgs's `wish` is a wrapper script, so /proc/<pid>/comm is `wish8.6`
    # instead of `hal-histogram`; match the full command line with `pgrep -f`.
    substituteInPlace ../scripts/hal-histogram \
      --replace-fail 'exec pgrep $::HH(prog,short)' 'exec pgrep -f $::HH(prog,short)'

    # Gremlin loads libX11 via ctypes without a library search path.
    substituteInPlace emc/usr_intf/gremlin/gremlin.py \
      --replace-fail "cdll.LoadLibrary('libX11.so')" "cdll.LoadLibrary('${libx11}/lib/libX11.so')"
  '';

  preConfigure = ''
    ./autogen.sh
  '';

  configureFlags = [
    "--with-realtime=uspace"
    "--disable-build-documentation"
    "--disable-check-runtime-deps"
    "--disable-gtk2"
    "--with-locale-dir=${placeholder "out"}/share/locale"
    "--with-tclConfig=${tcl}/lib/tclConfig.sh"
    "--with-tkConfig=${tk}/lib/tkConfig.sh"
    "--with-boost-libdir=${boostPython}/lib"
  ];

  enableParallelBuilding = true;
  buildFlags = [ "build-software" ];

  installFlags = [
    "INSTALL=install"
    "SITEPY=${placeholder "out"}/${python.sitePackages}"
  ];

  preInstall = ''
    installFlagsArray+=("SETUID=install -m 0755")
  '';

  installTargets = [ "install-software" ];

  postInstall = ''
    # Sample configs link to nc_files/, which is only installed with full docs.
    find "$out/share/doc" -xtype l -print -delete

    # Install udev rules for USB MPG pendants (Shuttle, XHC) so services.udev.packages works.
    install -Dm644 ../debian/extras/lib/udev/rules.d/*.rules -t "$out/lib/udev/rules.d"

    # Keep the unwrapped rtapi_app ELF in libexec/ for NixOS security.wrappers
    # and place an exec shim in bin/ that prefers /run/wrappers/bin/rtapi_app.
    install -Dm755 "$out/bin/rtapi_app" "$out/libexec/linuxcnc/rtapi_app"
    rm "$out/bin/rtapi_app"
    cat > "$out/bin/rtapi_app" <<EOF
    #!${runtimeShell}
    if [ -x /run/wrappers/bin/rtapi_app ]; then
      exec /run/wrappers/bin/rtapi_app "\$@"
    fi
    exec "$out/libexec/linuxcnc/rtapi_app" "\$@"
    EOF
    chmod 755 "$out/bin/rtapi_app"
  '';

  dontWrapGApps = true;
  dontWrapQtApps = true;

  postFixup = ''
    # Point Python scripts at pythonEnv so every LinuxCNC GUI/HAL import resolves.
    for f in "$out"/bin/*; do
      [ -f "$f" ] && [ "$(basename "$f")" != "rtapi_app" ] && head -c2 "$f" | grep -q '#!' || continue
      sed -i -e '1s|^#!.*/bin/python3[^ ]*|#!${pythonEnv}/bin/python3|' "$f"
    done

    # Move executables to $out/.bin-wrapped/<name> and wrap into $out/bin/<name>
    # so both their basenames (needed by hal-histogram's `pgrep`) and directory
    # depth (needed by gmoccapy's `../share/...` lookup) stay intact.
    mkdir -p "$out/.bin-wrapped"
    for f in "$out"/bin/*; do
      name="$(basename "$f")"
      [ -f "$f" ] && [ ! -L "$f" ] && [ -x "$f" ] && [ "$name" != "rtapi_app" ] || continue
      mv "$f" "$out/.bin-wrapped/$name"
      makeWrapper "$out/.bin-wrapped/$name" "$f" \
        "''${gappsWrapperArgs[@]}" \
        "''${qtWrapperArgs[@]}" \
        --set-default GDK_BACKEND x11 \
        --prefix PATH : "$out/bin:${
          lib.makeBinPath [
            pythonEnv
            tcl
            tk
            procps
            psmisc
            util-linux
            coreutils
            gnugrep
            gnused
            gawk
            which
            mesa-demos
          ]
        }" \
        --prefix PYTHONPATH : "$out/${python.sitePackages}" \
        --prefix TCLLIBPATH " " "$out/lib/tcltk ${lib.concatMapStringsSep " " (p: "${p}/lib") tclLibs}"
    done
  '';

  passthru = {
    inherit pythonEnv;
  };

  meta = {
    description = "PC-based motion controller for CNC machines (uspace build)";
    homepage = "https://linuxcnc.org/";
    license = lib.licenses.gpl2Plus;
    platforms = lib.platforms.linux;
    mainProgram = "linuxcnc";
  };
}
