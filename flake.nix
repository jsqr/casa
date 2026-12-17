{
  description = "jsqr/casa - NixOS (melpomene, kalliope, polyhymnia) + Home Manager (thalia)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";

    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixos-hardware.url = "github:NixOS/nixos-hardware/master";

    # Prebuilt nix-index database, regenerated upstream weekly. Pinned here so
    # it refreshes with `nix flake update` instead of a manual `nix-index` run.
    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # uv2nix and its companions build python packages from a uv.lock;
    # negpy below follows them.
    pyproject-nix = {
      url = "github:pyproject-nix/pyproject.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    uv2nix = {
      url = "github:pyproject-nix/uv2nix";
      inputs.pyproject-nix.follows = "pyproject-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    pyproject-build-systems = {
      url = "github:pyproject-nix/build-system-pkgs";
      inputs.pyproject-nix.follows = "pyproject-nix";
      inputs.uv2nix.follows = "uv2nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # The groundloop.law site and the services behind it, a NixOS module
    # per host, from a private repo (docs/groundloop.md).
    groundloop = {
      url = "github:jsqr/groundloop.law";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Not in nixpkgs; Linux only.
    negpy = {
      url = "github:marcinz606/NegPy";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
      inputs.pyproject-nix.follows = "pyproject-nix";
      inputs.uv2nix.follows = "uv2nix";
      inputs.pyproject-build-systems.follows = "pyproject-build-systems";
    };
  };

  outputs = { self, nixpkgs, nixpkgs-unstable, home-manager, ... }@inputs: {
    nixosConfigurations.melpomene = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      specialArgs = { inherit inputs; };
      modules = [
        home-manager.nixosModules.home-manager
        ./hosts/melpomene/configuration.nix
      ];
    };

    nixosConfigurations.kalliope = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      specialArgs = { inherit inputs; };
      modules = [
        home-manager.nixosModules.home-manager
        inputs.disko.nixosModules.disko
        inputs.nixos-hardware.nixosModules.framework-intel-core-ultra-series3
        ./hosts/kalliope/configuration.nix
      ];
    };

    nixosConfigurations.polyhymnia = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      specialArgs = { inherit inputs; };
      modules = [
        home-manager.nixosModules.home-manager
        inputs.disko.nixosModules.disko
        ./hosts/polyhymnia/configuration.nix
      ];
    };

    homeConfigurations.thalia = home-manager.lib.homeManagerConfiguration {
      pkgs = nixpkgs.legacyPackages.aarch64-darwin;
      extraSpecialArgs = { inherit inputs; };
      modules = [ ./home/thalia.nix ];
    };
  };
}
