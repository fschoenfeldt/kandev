{
  description =
    "Kandev development environment (Go backend, Vite/React web, Tauri desktop)";

  inputs = { nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable"; };

  outputs = { self, nixpkgs }:
    let
      systems =
        [ "aarch64-darwin" "x86_64-darwin" "aarch64-linux" "x86_64-linux" ];
      forAllSystems = f:
        nixpkgs.lib.genAttrs systems
        (system: f nixpkgs.legacyPackages.${system});
    in {
      packages = forAllSystems (pkgs: {
        pnpm = pkgs.callPackage ./nix/pnpm.nix { nodejs = pkgs.nodejs_24; };
      });

      devShells = forAllSystems (pkgs:
        let
          inherit (pkgs) lib;
          nodejs = pkgs.nodejs_24;
          pnpm = pkgs.callPackage ./nix/pnpm.nix { inherit nodejs; };

          # Mirrors [tools] in mise.toml. nixpkgs carries a single version per
          # package, so patch versions can drift from the mise pins; the
          # major/minor versions the repo depends on are what is pinned here.
          miseTools = [
            nodejs
            pkgs.pnpm
            pkgs.go_1_26
            pkgs.jq
            pkgs.ripgrep
            pkgs.uv
            pkgs.golangci-lint
            pkgs.git-cliff
            pkgs.go-licenses
            pkgs.pre-commit
          ];

          # apps/desktop/src-tauri
          tauriTools = [
            pkgs.cargo
            pkgs.rustc
            pkgs.rustfmt
            pkgs.clippy
            pkgs.rust-analyzer
            pkgs.pkg-config
          ];

          tauriLinuxDeps = lib.optionals pkgs.stdenv.hostPlatform.isLinux [
            pkgs.at-spi2-atk
            pkgs.atkmm
            pkgs.cairo
            pkgs.gdk-pixbuf
            pkgs.glib
            pkgs.gobject-introspection
            pkgs.gtk3
            pkgs.harfbuzz
            pkgs.libayatana-appindicator
            pkgs.librsvg
            pkgs.libsoup_3
            pkgs.openssl
            pkgs.pango
            pkgs.webkitgtk_4_1
          ];
        in {
          default = pkgs.mkShell {
            name = "kandev";

            packages = miseTools ++ tauriTools ++ tauriLinuxDeps ++ [
              pkgs.git
              pkgs.gnumake
              pkgs.gopls
              pkgs.gotools
              pkgs.python3 # scripts/*.py
            ] ++ lib.optionals pkgs.stdenv.hostPlatform.isDarwin
              [ pkgs.libiconv ];

            # From [env] in mise.toml.
            NODE_OPTIONS = "--dns-result-order=ipv4first";

            shellHook = ''
              root="$(${pkgs.git}/bin/git rev-parse --show-toplevel 2>/dev/null || pwd)"
              # mise.toml: _.path = ["./apps/node_modules/.bin"]
              export PATH="$root/apps/node_modules/.bin:$PATH"

              echo "kandev dev shell: $(go version | cut -d' ' -f3), node $(node --version), pnpm $(pnpm --version)"
              echo "next: cd apps && pnpm install --frozen-lockfile"
            '';
          };
        });

      formatter = forAllSystems (pkgs: pkgs.nixfmt-tree);
    };
}
