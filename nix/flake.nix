{
  imports = [
    # keep-sorted start
    ./cache.nix
    ./checks.nix
    ./colmena.nix
    ./devShell.nix
    ./hosts.nix
    ./installer-iso.nix
    ./lib.nix
    ./packages
    ./provision
    # keep-sorted end
  ];

  flake-file = {
    description = "My nix system flake";

    nixConfig = {
      extra-substituters = [
        "https://kevinastone.cachix.org"
        "https://nix-community.cachix.org"
      ];
      extra-trusted-public-keys = [
        "kevinastone.cachix.org-1:Rnmvd26FdCXbx1GWztxCMOKJxi5224spods1EnL/yC8="
        "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
      ];
    };

    inputs = {
      nixpkgs.url = "github:nixos/nixpkgs/nixpkgs-unstable";
      flake-parts.url = "github:hercules-ci/flake-parts";
      flake-aspects.url = "github:denful/flake-aspects";
      flake-file.url = "github:denful/flake-file";
      import-tree.url = "github:denful/import-tree";
      systems.url = "github:nix-systems/default";
      disko = {
        url = "github:nix-community/disko";
        inputs.nixpkgs.follows = "nixpkgs";
      };
      home-manager = {
        url = "github:nix-community/home-manager";
        inputs.nixpkgs.follows = "nixpkgs";
      };
      nix-darwin = {
        url = "github:nix-darwin/nix-darwin/master";
        inputs.nixpkgs.follows = "nixpkgs";
      };
    };

    outputs = ''
      inputs:
      inputs.flake-parts.lib.mkFlake { inherit inputs; } {
        imports = [
          inputs.flake-parts.flakeModules.modules
          inputs.flake-aspects.flakeModule
          inputs.flake-file.flakeModules.default
          ./nix/flake.nix
          ./treefmt.nix
          (inputs.import-tree ./nix/aspects)
          (inputs.import-tree ./nix/clusters)
          (inputs.import-tree ./nix/hosts)
        ];

        systems = import inputs.systems;
      }
    '';
  };
}
