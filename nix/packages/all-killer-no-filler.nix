{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
  nodejs,
}:

stdenvNoCC.mkDerivation {
  pname = "all-killer-no-filler";
  version = "0-unstable-2023-04-14";

  src = fetchFromGitHub {
    owner = "akaita";
    repo = "nomames";
    rev = "71c724bb43bf3584120f227879f8f9859c1924ad";
    hash = "sha256-i1ika0jsaDnbVvB5mr+mENSc41Dou8WJbp1h2ePkA0I=";
  };

  nativeBuildInputs = [ nodejs ];

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/share/all-killer-no-filler"
    node -e '
      const fs = require("fs");
      const src = fs.readFileSync(process.argv[1], "utf8");
      const match = src.match(/for\s+%%r\s+in\s*\(([\s\S]*?)\)\s*do/i);
      if (!match) {
        throw new Error("Could not find ROM list in download_mame_aknf.bat");
      }
      const roms = [...new Set(
        match[1]
          .split(/\r?\n/)
          .map((line) => line.trim())
          .filter((line) => line.toLowerCase().endsWith(".zip"))
          .map((line) => line.slice(0, -4).toLowerCase())
      )].sort();

      const entries = roms.map((rom) => ({
        name: "",
        rom,
        set: 32,
      }));

      const out = {
        arcade: entries,
        fbneo: entries,
      };
      fs.writeFileSync(process.argv[2], JSON.stringify(out));
    ' "$src/download_mame_aknf.bat" "$out/share/all-killer-no-filler/games.json"
    runHook postInstall
  '';

  meta = {
    description = "Curated Arcade Controls 'All Killer, No Filler' MAME game list mapped to ES-DE arcade systems";
    homepage = "https://github.com/akaita/nomames";
    license = lib.licenses.mit;
    platforms = lib.platforms.all;
  };
}
