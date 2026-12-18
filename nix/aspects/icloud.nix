{
  flake.aspects.icloud = {
    darwin.system.defaults.NSGlobalDomain.NSDocumentSaveNewDocumentsToCloud = false;

    homeManager =
      {
        lib,
        config,
        hostPlatform,
        ...
      }:
      lib.mkIf hostPlatform.isDarwin {
        # Make a friendlier symlink for the iCloud Drive folder.
        home.file."iCloud".source =
          config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/Library/Mobile Documents/com~apple~CloudDocs";
      };
  };
}
