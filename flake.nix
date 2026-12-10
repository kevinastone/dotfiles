{
  description = "My nix system flake";

  nixConfig = {
    extra-substituters = [
      "https://nix-community.cachix.org"
      "https://catppuccin.cachix.org"
    ];
    extra-trusted-public-keys = [
      "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
      "catppuccin.cachix.org-1:noG/4HkbhJb+lUAdKrph6LaozJvAeEEZj4N732IysmU="
    ];
  };

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixpkgs-unstable";
    nix-darwin.url = "github:nix-darwin/nix-darwin/master";
    nix-darwin.inputs.nixpkgs.follows = "nixpkgs";
    home-manager.url = "github:nix-community/home-manager";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";
    nix-index-database.url = "github:nix-community/nix-index-database";
    nix-index-database.inputs.nixpkgs.follows = "nixpkgs";
    nixvim.url = "github:nix-community/nixvim";
    nixvim.inputs.nixpkgs.follows = "nixpkgs";
    nix-homebrew.url = "github:zhaofengli/nix-homebrew";
    homebrew-core = {
      url = "github:homebrew/homebrew-core";
      flake = false;
    };
    homebrew-cask = {
      url = "github:homebrew/homebrew-cask";
      flake = false;
    };
    homebrew-dbdelve = {
      url = "github:ShayanAbbas1/homebrew-dbdelve";
      flake = false;
    };
    onepassword-shell-plugins.url = "github:1Password/shell-plugins";
    onepassword-shell-plugins.inputs.nixpkgs.follows = "nixpkgs";
    catppuccin.url = "github:catppuccin/nix";
    systems.url = "github:nix-systems/default";
    treefmt-nix.url = "github:numtide/treefmt-nix";
    treefmt-nix.inputs.nixpkgs.follows = "nixpkgs";
    file-associations.url = "path:nix/flakes/file-associations";
    sudo-nopasswd.url = "path:nix/flakes/sudo-nopasswd";
    homebrew-home-manager-bridge.url = "path:nix/flakes/homebrew-home-manager-bridge";
  };

  outputs =
    {
      self,
      nix-darwin,
      nix-homebrew,
      homebrew-core,
      homebrew-cask,
      homebrew-dbdelve,
      onepassword-shell-plugins,
      catppuccin,
      home-manager,
      nix-index-database,
      nixvim,
      nixpkgs,
      systems,
      treefmt-nix,
      file-associations,
      sudo-nopasswd,
      homebrew-home-manager-bridge,
    }:
    let
      # Small tool to iterate over each systems
      eachSystem = f: nixpkgs.lib.genAttrs (import systems) (system: f nixpkgs.legacyPackages.${system});

      # Eval the treefmt modules from ./treefmt.nix
      treefmtEval = eachSystem (pkgs: treefmt-nix.lib.evalModule pkgs ./treefmt.nix);

      mkDarwinSystem =
        {
          system,
          username ? "kstone",
          modules ? [ ],
          home-modules ? [ ],
          ...
        }@args:
        let
          inherit (nixpkgs) lib;
          hostPlatform = lib.systems.elaborate system;
          darwinSystem =
            nix-darwin.lib.darwinSystem {
              specialArgs = {
                inherit self;
                inherit nix-homebrew;
                inherit username;
                inherit homebrew-core;
                inherit homebrew-cask;
                inherit nixpkgs;
                inherit hostPlatform;
              };
              modules =
                modules
                ++ [
                  { nixpkgs.hostPlatform = system; }
                  ./nix
                ]
                ++ [
                  sudo-nopasswd.darwinModules.sudo-nopasswd
                  homebrew-home-manager-bridge.darwinModules.default
                ]
                ++ lib.optionals (home-modules != [ ]) [
                  home-manager.darwinModules.home-manager
                  {
                    # home-manager.verbose = true;
                    home-manager.useGlobalPkgs = true;
                    home-manager.useUserPackages = true;
                    home-manager.sharedModules = [
                      file-associations.homeManagerModules.default
                      sudo-nopasswd.homeManagerModules.sudo-nopasswd
                      homebrew-home-manager-bridge.homeManagerModules.default
                      nix-index-database.homeModules.default
                      { programs.nix-index.enable = true; }
                      nixvim.homeModules.nixvim
                      {
                        programs.nixvim = {
                          nixpkgs.useGlobalPackages = true;
                          version.enableNixpkgsReleaseCheck = false;
                        };
                      }
                    ];
                    home-manager.extraSpecialArgs = {
                      inherit self;
                      inherit catppuccin;
                      inherit onepassword-shell-plugins;
                      inherit hostPlatform;
                    };
                    home-manager.users.${username} = {
                      imports = [
                        ./nix/home
                      ]
                      ++ home-modules;
                    };
                  }
                ];
            }
            // (removeAttrs args [
              "system"
              "username"
              "modules"
              "home-modules"
            ]);
        in
        darwinSystem;
    in
    {
      # for `nix fmt`
      formatter = eachSystem (pkgs: treefmtEval.${pkgs.stdenv.hostPlatform.system}.config.build.wrapper);
      # for `nix flake check`
      checks = eachSystem (pkgs: {
        formatting = treefmtEval.${pkgs.stdenv.hostPlatform.system}.config.build.check self;
      });

      darwinConfigurations."M1Max" = mkDarwinSystem {
        system = "aarch64-darwin";
        modules = [
          ./nix/darwin
          ./nix/darwin/smb
          ./nix/darwin/system
          ./nix/darwin/shell/fish.nix
          ./nix/darwin/homebrew
          ./nix/darwin/homebrew/graphics.nix
          {
            nix-homebrew.taps = {
              # Needed for dbdelve
              "shayanabbas1/homebrew-dbdelve" = homebrew-dbdelve;
            };
            # Custom homebrew casks for this machine
            homebrew.casks = [
              # keep-sorted start
              "autodesk-fusion"
              "dbdelve"
              "hyperbackupexplorer"
              # keep-sorted end
            ];
          }
        ];
        home-modules = [
          # keep-sorted start
          ./nix/home/_1password
          ./nix/home/admin
          ./nix/home/catppuccin.nix
          ./nix/home/chrome
          ./nix/home/dev
          ./nix/home/ghostty
          ./nix/home/homebrew/alfred.nix
          ./nix/home/homebrew/cap.nix
          ./nix/home/homebrew/hammerspoon.nix
          ./nix/home/homebrew/kya.nix
          ./nix/home/homebrew/tailscale.nix
          ./nix/home/icloud.nix
          ./nix/home/media
          ./nix/home/spotify.nix
          ./nix/home/sublime
          ./nix/home/x
          ./nix/home/xfce4
          ./nix/home/zed
          # keep-sorted end
        ];
      };
    };
}
