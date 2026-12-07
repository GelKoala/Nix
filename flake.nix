{
  description = "revachol";

  # Dependências do projeto; as revisões exatas ficam no flake.lock.
  inputs = {
    nixpkgs.url = "nixpkgs/nixos-unstable";
    "import-tree".url = "github:vic/import-tree";
    nix-gaming.url = "github:fufexan/nix-gaming";
    # Preserva o nixpkgs do mantenedor para aproveitar seus kernels testados e cache.
    nix-cachyos-kernel.url = "github:xddxdd/nix-cachyos-kernel/release";
    flake-parts = {
      url = "github:hercules-ci/flake-parts";
      inputs.nixpkgs-lib.follows = "nixpkgs";
    };
    home-manager = {
      url = "github:nix-community/home-manager/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    stylix = {
      url = "github:nix-community/stylix/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    helium = {
      url = "github:oxcl/nix-flake-helium-browser";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    luciole = {
      url = "github:noctalia-dev/luciole/v1.0.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    codex-desktop-linux = {
      url = "github:ilysenko/codex-desktop-linux";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    pi-learning = {
      url = "github:amosblomqvist/learn";
      flake = false;
    };
    pi-interactive-subagents = {
      url = "github:amosblomqvist/pi-interactive-subagents/c3e8b53c0754ae5ccc19fdab5a7481ec039bc2f7";
      flake = false;
    };
    noctalia = {
      url = "github:noctalia-dev/noctalia";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  # Descobre os módulos; cada host seleciona os recursos que entram no seu sistema.
  outputs =
    inputs@{ flake-parts, ... }:
    flake-parts.lib.mkFlake { inherit inputs; } (inputs."import-tree" ./modules);
}
