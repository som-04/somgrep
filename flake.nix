{
  description = "rgrep — a grep clone built with Rust and clap";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    rust-overlay.url = "github:oxalica/rust-overlay";
    rust-overlay.inputs.nixpkgs.follows = "nixpkgs";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs = { self, nixpkgs, rust-overlay, flake-utils }:
    flake-utils.lib.eachDefaultSystem (system:
      let
        overlays = [ (import rust-overlay) ];
        pkgs = import nixpkgs { inherit system overlays; };

        # Pin to the toolchain described in rust-toolchain.toml, or pick one explicitly
        rustToolchain = pkgs.rust-bin.stable.latest.default.override {
          extensions = [ "rust-src" "rust-analyzer" "clippy" ];
        };

        # Build the package using Nix's built-in Rust infrastructure
        rgrep = pkgs.rustPlatform.buildRustPackage {
          pname = "rgrep";
          version = "0.1.0";
          src = ./.;
          cargoLock.lockFile = ./Cargo.lock;
        };
      in
      {
        # `nix build` → produces the rgrep binary
        packages.default = rgrep;

        # `nix run` → runs rgrep directly
        apps.default = flake-utils.lib.mkApp { drv = rgrep; };

        # `nix develop` → drops into a dev shell with Rust + tooling
        devShells.default = pkgs.mkShell {
          buildInputs = [
            rustToolchain
            pkgs.cargo-watch    # cargo watch -x test
            pkgs.cargo-nextest  # faster test runner
            pkgs.cargo-edit     # cargo add / rm / upgrade
          ];

          # Needed for rust-analyzer to find std source
          RUST_SRC_PATH = "${rustToolchain}/lib/rustlib/src/rust/library";
        };
      }
    );
}