{
  description = "GPUI development environment";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    rust-overlay = {
      url = "github:oxalica/rust-overlay";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    { nixpkgs, rust-overlay, ... }:
    let
      inherit (nixpkgs) lib;
      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "aarch64-darwin"
      ];
    in
    {
      devShells = lib.genAttrs systems (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
          inherit (pkgs.stdenv.hostPlatform) isLinux;
          rustBin = rust-overlay.lib.mkRustBin { } pkgs;
          toolchain = (rustBin.fromRustupToolchainFile ./rust-toolchain.toml).override (old: {
            extensions = old.extensions ++ [
              "rust-analyzer"
              "rust-src"
            ];
          });

          # The display backend and wgpu load these libraries at runtime.
          runtimeLibraries = [
            pkgs.wayland
            pkgs.vulkan-loader
            pkgs.libglvnd
          ];
        in
        {
          default = pkgs.mkShell {
            packages = [
              toolchain
            ]
            ++ lib.optionals isLinux [
              pkgs.dbus
              pkgs.pkg-config
            ];

            buildInputs = lib.optionals isLinux [
              pkgs.fontconfig
              pkgs.libxcb
              pkgs.libxkbcommon
            ];

            env = {
              RUST_SRC_PATH = "${toolchain}/lib/rustlib/src/rust/library";
            }
            // lib.optionalAttrs isLinux {
              NIX_NO_SELF_RPATH = "1";
              NIX_LDFLAGS = "-rpath ${lib.makeLibraryPath runtimeLibraries}";
            };
          };
        }
      );
    };
}
