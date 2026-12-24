pkgs:
let
  urlEncodeSpaces = builtins.replaceStrings [ " " ] [ "%20" ];
  noIntro =
    name:
    "https://raw.githubusercontent.com/libretro/libretro-database/master/metadat/no-intro/${urlEncodeSpaces name}";
  redump =
    name:
    "https://raw.githubusercontent.com/libretro/libretro-database/master/metadat/redump/${urlEncodeSpaces name}";
  fbneoDat =
    name: "https://raw.githubusercontent.com/libretro/FBNeo/master/dats/${urlEncodeSpaces name}";
  mameVersion = builtins.replaceStrings [ "." ] [ "" ] pkgs.mame.version;
  mameDat = "https://github.com/mamedev/mame/releases/download/mame${mameVersion}/mame${mameVersion}lx.zip";

  archive = [
    ".7z"
    ".zip"
  ];

  disc = [
    ".chd"
    ".cue"
    ".m3u"
  ];

  cores = with pkgs.libretro; {
    # keep-sorted start block=yes
    beetle-lynx = {
      pkg = beetle-lynx;
      label = "Beetle Lynx";
      so = "mednafen_lynx";
    };
    beetle-ngp = {
      pkg = beetle-ngp;
      label = "Beetle NeoPop";
      so = "mednafen_ngp";
    };
    beetle-pce-fast = {
      pkg = beetle-pce-fast;
      label = "Beetle PCE Fast";
      so = "mednafen_pce_fast";
    };
    beetle-psx-hw = {
      pkg = beetle-psx-hw;
      label = "Beetle PSX HW";
      so = "mednafen_psx_hw";
    };
    beetle-saturn = {
      pkg = beetle-saturn;
      label = "Beetle Saturn";
      so = "mednafen_saturn";
    };
    bsnes = {
      pkg = bsnes;
      label = "bsnes";
      so = "bsnes";
    };
    fbneo = {
      pkg = fbneo;
      label = "FinalBurn Neo";
      so = "fbneo";
    };
    fceumm = {
      pkg = fceumm;
      label = "FCEUmm";
      so = "fceumm";
    };
    flycast = {
      pkg = flycast;
      label = "Flycast";
      so = "flycast";
    };
    gambatte = {
      pkg = gambatte;
      label = "Gambatte";
      so = "gambatte";
    };
    genesis-plus-gx = {
      pkg = genesis-plus-gx;
      label = "Genesis Plus GX";
      so = "genesis_plus_gx";
    };
    mame = {
      pkg = mame;
      label = "MAME";
      so = "mame";
    };
    melonds = {
      pkg = melonds;
      label = "melonDS";
      so = "melonds";
    };
    mesen = {
      pkg = mesen;
      label = "Mesen";
      so = "mesen";
    };
    mgba = {
      pkg = mgba;
      label = "mGBA";
      so = "mgba";
    };
    mupen64plus = {
      pkg = mupen64plus;
      label = "Mupen64Plus-Next";
      so = "mupen64plus_next";
    };
    picodrive = {
      pkg = picodrive;
      label = "PicoDrive";
      so = "picodrive";
    };
    ppsspp = {
      pkg = ppsspp;
      label = "PPSSPP";
      so = "ppsspp";
    };
    prosystem = {
      pkg = prosystem;
      label = "ProSystem";
      so = "prosystem";
    };
    sameboy = {
      pkg = sameboy;
      label = "SameBoy";
      so = "sameboy";
    };
    snes9x = {
      pkg = snes9x;
      label = "Snes9x";
      so = "snes9x";
    };
    stella = {
      pkg = stella;
      label = "Stella";
      so = "stella";
    };
    swanstation = {
      pkg = swanstation;
      label = "SwanStation";
      so = "swanstation";
    };
    # keep-sorted end
  };
in
with cores;
[
  {
    name = "arcade";
    fullname = "Arcade";
    dat = mameDat;
    extensions = archive ++ [
      ".cmd"
      ".neo"
    ];
    cores = [
      mame
      fbneo
    ];
  }
  {
    name = "atari2600";
    fullname = "Atari 2600";
    dat = noIntro "Atari - 2600.dat";
    thumbnails = "Atari - 2600";
    extensions = archive ++ [
      ".a26"
      ".bin"
      ".rom"
    ];
    cores = [ stella ];
  }
  {
    name = "atari7800";
    fullname = "Atari 7800";
    dat = noIntro "Atari - 7800.dat";
    thumbnails = "Atari - 7800";
    extensions = archive ++ [
      ".a78"
      ".bin"
    ];
    cores = [ prosystem ];
  }
  {
    name = "atarilynx";
    fullname = "Atari Lynx";
    dat = noIntro "Atari - Lynx.dat";
    thumbnails = "Atari - Lynx";
    extensions = archive ++ [
      ".lnx"
      ".o"
    ];
    cores = [ beetle-lynx ];
  }
  {
    name = "dreamcast";
    fullname = "Sega Dreamcast";
    dat = redump "Sega - Dreamcast.dat";
    thumbnails = "Sega - Dreamcast";
    extensions = disc ++ [
      ".cdi"
      ".gdi"
    ];
    cores = [ flycast ];
  }
  {
    name = "fbneo";
    fullname = "FinalBurn Neo";
    platform = "arcade";
    dat = fbneoDat "FinalBurn Neo (ClrMame Pro XML, Arcade only).dat";
    extensions = archive ++ [
      ".cmd"
      ".neo"
    ];
    cores = [ fbneo ];
  }
  {
    name = "gamegear";
    fullname = "Sega Game Gear";
    dat = noIntro "Sega - Game Gear.dat";
    thumbnails = "Sega - Game Gear";
    extensions = archive ++ [
      ".bin"
      ".gg"
    ];
    cores = [ genesis-plus-gx ];
  }
  {
    name = "gb";
    fullname = "Nintendo Game Boy";
    dat = noIntro "Nintendo - Game Boy.dat";
    thumbnails = "Nintendo - Game Boy";
    extensions = archive ++ [ ".gb" ];
    cores = [
      gambatte
      sameboy
    ];
  }
  {
    name = "gba";
    fullname = "Nintendo Game Boy Advance";
    dat = noIntro "Nintendo - Game Boy Advance.dat";
    thumbnails = "Nintendo - Game Boy Advance";
    extensions = archive ++ [ ".gba" ];
    cores = [ mgba ];
  }
  {
    name = "gbc";
    fullname = "Nintendo Game Boy Color";
    dat = noIntro "Nintendo - Game Boy Color.dat";
    thumbnails = "Nintendo - Game Boy Color";
    extensions = archive ++ [ ".gbc" ];
    cores = [
      gambatte
      sameboy
    ];
  }
  {
    name = "genesis";
    fullname = "Sega Genesis";
    platform = "megadrive";
    dat = noIntro "Sega - Mega Drive - Genesis.dat";
    thumbnails = "Sega - Mega Drive - Genesis";
    extensions = archive ++ [
      ".bin"
      ".gen"
      ".md"
      ".smd"
    ];
    cores = [
      genesis-plus-gx
      picodrive
    ];
  }
  {
    name = "mastersystem";
    fullname = "Sega Master System";
    dat = noIntro "Sega - Master System - Mark III.dat";
    thumbnails = "Sega - Master System - Mark III";
    extensions = archive ++ [
      ".bin"
      ".sms"
    ];
    cores = [ genesis-plus-gx ];
  }
  {
    name = "n64";
    fullname = "Nintendo 64";
    dat = noIntro "Nintendo - Nintendo 64.dat";
    thumbnails = "Nintendo - Nintendo 64";
    extensions = archive ++ [
      ".n64"
      ".v64"
      ".z64"
    ];
    cores = [ mupen64plus ];
  }
  {
    name = "nds";
    fullname = "Nintendo DS";
    dat = noIntro "Nintendo - Nintendo DS.dat";
    thumbnails = "Nintendo - Nintendo DS";
    extensions = archive ++ [ ".nds" ];
    cores = [ melonds ];
  }
  {
    name = "neogeo";
    fullname = "SNK Neo Geo";
    platform = "arcade";
    dat = fbneoDat "FinalBurn Neo (ClrMame Pro XML, Neogeo only).dat";
    extensions = archive ++ [ ".neo" ];
    cores = [ fbneo ];
  }
  {
    name = "nes";
    fullname = "Nintendo Entertainment System";
    dat = noIntro "Nintendo - Nintendo Entertainment System.dat";
    thumbnails = "Nintendo - Nintendo Entertainment System";
    extensions = archive ++ [
      ".fds"
      ".nes"
      ".unf"
      ".unif"
    ];
    cores = [
      mesen
      fceumm
    ];
  }
  {
    name = "ngp";
    fullname = "SNK Neo Geo Pocket";
    dat = noIntro "SNK - Neo Geo Pocket.dat";
    thumbnails = "SNK - Neo Geo Pocket";
    extensions = archive ++ [ ".ngp" ];
    cores = [ beetle-ngp ];
  }
  {
    name = "ngpc";
    fullname = "SNK Neo Geo Pocket Color";
    dat = noIntro "SNK - Neo Geo Pocket Color.dat";
    thumbnails = "SNK - Neo Geo Pocket Color";
    extensions = archive ++ [
      ".ngc"
      ".ngpc"
    ];
    cores = [ beetle-ngp ];
  }
  {
    name = "pcengine";
    fullname = "NEC PC Engine";
    dat = noIntro "NEC - PC Engine - TurboGrafx 16.dat";
    thumbnails = "NEC - PC Engine - TurboGrafx 16";
    extensions = archive ++ [
      ".ccd"
      ".chd"
      ".cue"
      ".pce"
    ];
    cores = [ beetle-pce-fast ];
  }
  {
    name = "psp";
    fullname = "Sony PlayStation Portable";
    dat = redump "Sony - PlayStation Portable.dat";
    thumbnails = "Sony - PlayStation Portable";
    extensions = [
      ".chd"
      ".cso"
      ".iso"
      ".pbp"
    ];
    cores = [ ppsspp ];
  }
  {
    name = "psx";
    fullname = "Sony PlayStation";
    dat = redump "Sony - PlayStation.dat";
    thumbnails = "Sony - PlayStation";
    extensions = disc ++ [ ".pbp" ];
    cores = [
      swanstation
      beetle-psx-hw
    ];
  }
  {
    name = "saturn";
    fullname = "Sega Saturn";
    dat = redump "Sega - Saturn.dat";
    thumbnails = "Sega - Saturn";
    extensions = disc;
    cores = [ beetle-saturn ];
  }
  {
    name = "sega32x";
    fullname = "Sega 32X";
    dat = noIntro "Sega - 32X.dat";
    thumbnails = "Sega - 32X";
    extensions = archive ++ [
      ".32x"
      ".bin"
      ".md"
      ".smd"
    ];
    cores = [ picodrive ];
  }
  {
    name = "segacd";
    fullname = "Sega CD";
    dat = redump "Sega - Mega-CD - Sega CD.dat";
    thumbnails = "Sega - Mega-CD - Sega CD";
    extensions = disc;
    cores = [
      genesis-plus-gx
      picodrive
    ];
  }
  {
    name = "snes";
    fullname = "Super Nintendo Entertainment System";
    dat = noIntro "Nintendo - Super Nintendo Entertainment System.dat";
    thumbnails = "Nintendo - Super Nintendo Entertainment System";
    extensions = archive ++ [
      ".sfc"
      ".smc"
    ];
    cores = [
      snes9x
      bsnes
    ];
  }
]
