{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
  nodejs,
}:

stdenvNoCC.mkDerivation {
  pname = "tiny-best-set";
  version = "0-unstable-2025-06-16";

  src = fetchFromGitHub {
    owner = "lewdev";
    repo = "tiny-best-set-games-list";
    rev = "ff274febcfef9bedfd463582ba2ef9c177fd6ba8";
    hash = "sha256-eR1KVe89YF+uWTzmT7LbnbWa2F8nmXfC5A/2H0VAQ1g=";
  };

  nativeBuildInputs = [ nodejs ];

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/share/tiny-best-set"
    node -e '
      const fs = require("fs");
      const vm = require("vm");
      const src = fs.readFileSync(process.argv[1], "utf8");
      const ctx = {};
      vm.runInNewContext(src + "\nthis.__data = data;", ctx);

      const platformToSystems = {
        "Arcade (Mame 2003+)": ["arcade", "fbneo"],
        "SNK - Neo Geo": ["neogeo", "fbneo"],
        "Atari - 2600": ["atari2600"],
        "Nintendo - NES": ["nes"],
        "Nintendo - SNES": ["snes"],
        "Nintendo - Game Boy": ["gb"],
        "Nintendo - Game Boy Color": ["gbc"],
        "Nintendo - Game Boy Advance": ["gba"],
        "Sega - Master System": ["mastersystem"],
        "Sega - Genesis": ["genesis"],
        "Sega - Game Gear": ["gamegear"],
        "NEC - TurboGrafx-16": ["pcengine"],
        "NEC - TurboGrafx-CD": ["pcengine"],
        "Sega - Sega CD": ["segacd"],
        "Sony - PlayStation": ["psx"],
      };

      const out = {};
      for (const game of ctx.__data.games) {
        const systems = platformToSystems[game.platform] || [];
        for (const sys of systems) {
          if (!out[sys]) out[sys] = [];
          out[sys].push({
            name: game.name,
            rom: game.rom || "",
            set: game.set || 32,
          });
        }
      }
      fs.writeFileSync(process.argv[2], JSON.stringify(out));
    ' "$src/src/tiny-best-set-data2.js" "$out/share/tiny-best-set/games.json"
    runHook postInstall
  '';

  meta = {
    description = "Curated Tiny Best Set: GO! game list mapped to ES-DE systems";
    homepage = "https://github.com/lewdev/tiny-best-set-games-list";
    license = lib.licenses.mit;
    platforms = lib.platforms.all;
  };
}
