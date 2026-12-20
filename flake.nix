{
  description = "Mandelbrot TUI Explorer";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    flake-utils.url = "github:numtide/flake-utils";
    zig-overlay = {
      url = "github:mitchellh/zig-overlay";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { self, nixpkgs, flake-utils, zig-overlay }:
    flake-utils.lib.eachDefaultSystem (system:
      let
        pkgs = nixpkgs.legacyPackages.${system};
        zig = zig-overlay.packages.${system}."0.16.0";
        pname = "mandelbrot";
        version = "0.1.0";
        browser = import ./web/site.nix { inherit pkgs zig self; };
        elmCheck = import ./web/elm/checks.nix { inherit pkgs; };
        testArtifacts = pkgs.stdenv.mkDerivation {
          pname = "${pname}-test-artifacts";
          inherit version;
          src = ./.;
          nativeBuildInputs = [ zig ];
          dontConfigure = true;
          dontFixup = true;
          buildPhase = ''
            export ZIG_GLOBAL_CACHE_DIR=$TMPDIR/zig-cache
            ${pkgs.lib.optionalString pkgs.stdenv.isDarwin "unset NIX_CFLAGS_COMPILE NIX_LDFLAGS"}
            zig_jobs=()
            if [ "''${NIX_BUILD_CORES:-0}" -gt 0 ]; then
              zig_jobs=(-j"$NIX_BUILD_CORES")
            fi
            zig build "''${zig_jobs[@]}" -Doptimize=ReleaseSafe -Dinstall-tests=true --prefix $out
          '';
          dontInstall = true;
        };
        testTools = with pkgs; [ bash coreutils gnugrep gawk tmux procps nodejs ];
        testSuite = pkgs.writeShellScriptBin "test-suite" ''
          test -f ${elmCheck} || exit 1
          export PATH=${pkgs.lib.makeBinPath testTools}
          ${if pkgs.stdenv.isLinux then ''
            exec ${pkgs.bubblewrap}/bin/bwrap --die-with-parent --unshare-all \
              --ro-bind / / --dev /dev --proc /proc --tmpfs /tmp --tmpfs /run \
              --dir /tmp/home --dir /tmp/work --chdir /tmp/work \
              --clearenv --setenv PATH "$PATH" --setenv HOME /tmp/home \
              --setenv TMPDIR /tmp --setenv TERM xterm-256color \
              ${pkgs.bash}/bin/bash ${./.}/tests/run-suites.bash ${testArtifacts} ${browser.pages}
          '' else ''
            echo 'Local test confinement is not yet qualified on this platform; use the Nix full-suite check.' >&2
            exit 1
          ''}
        '';
      in {
        packages.renderer-wasm = browser.wasm;
        packages.pages = browser.pages;
        packages.ghostty-web = browser.runtime;
        packages.test-artifacts = testArtifacts;
        packages.test-suite = testSuite;
        packages.default = pkgs.stdenv.mkDerivation {
          inherit pname version;
          src = ./.;
          nativeBuildInputs = [ zig ];
          dontConfigure = true;
          dontFixup = true;
          buildPhase = ''
            export HOME=$TMPDIR
            ${pkgs.lib.optionalString pkgs.stdenv.isDarwin "unset NIX_CFLAGS_COMPILE NIX_LDFLAGS"}
            zig build -Doptimize=ReleaseFast --prefix $out
          '';
          dontInstall = true;
        };

        checks = {
          elm = elmCheck;
          full-suite = pkgs.runCommand "${pname}-full-suite" {
            nativeBuildInputs = testTools;
          } ''
            test -f ${elmCheck}
            export HOME=$TMPDIR
            export TERM=xterm-256color
            bash ${./.}/tests/run-suites.bash ${testArtifacts} ${browser.pages}
            touch $out
          '';
          build = self.packages.${system}.default;
          test = pkgs.stdenv.mkDerivation {
            pname = "${pname}-test";
            inherit version;
            src = ./.;
            nativeBuildInputs = [ zig ];
            dontConfigure = true;
            dontFixup = true;
            buildPhase = ''
              export HOME=$TMPDIR
              ${pkgs.lib.optionalString pkgs.stdenv.isDarwin "unset NIX_CFLAGS_COMPILE NIX_LDFLAGS"}
              timeout 600 zig build test || { echo "Tests failed"; exit 1; }
            '';
            installPhase = ''
              mkdir -p $out
              echo "tests passed" > $out/result
            '';
          };
          # Bash-driven CLI smoke tests (--single-frame outputs, error-code
          # contracts for --kitty without support, etc.). Pulls bash but no
          # extra runtime deps.
          cli-test = pkgs.stdenv.mkDerivation {
            pname = "${pname}-cli-test";
            inherit version;
            src = ./.;
            nativeBuildInputs = [ zig pkgs.bash ];
            dontConfigure = true;
            dontFixup = true;
            buildPhase = ''
              export HOME=$TMPDIR
              ${pkgs.lib.optionalString pkgs.stdenv.isDarwin "unset NIX_CFLAGS_COMPILE NIX_LDFLAGS"}
              zig build -Doptimize=ReleaseFast
              bash tests/cli/test_cli.bash ./zig-out/bin/mandelbrot
            '';
            installPhase = ''
              mkdir -p $out
              echo "cli tests passed" > $out/result
            '';
          };
          # PTY-driven integration tests via tmux. Tmux is pulled in *only*
          # when running this check (not when entering the dev shell).
          # Run via: nix flake check  (or)  nix build .#checks.<system>.tmux-test
          tmux-test = pkgs.stdenv.mkDerivation {
            pname = "${pname}-tmux-test";
            inherit version;
            src = ./.;
            nativeBuildInputs = [ zig pkgs.bash pkgs.tmux pkgs.gnugrep pkgs.gawk pkgs.coreutils pkgs.procps ];
            dontConfigure = true;
            dontFixup = true;
            buildPhase = ''
              export HOME=$TMPDIR
              ${pkgs.lib.optionalString pkgs.stdenv.isDarwin "unset NIX_CFLAGS_COMPILE NIX_LDFLAGS"}
              zig build -Doptimize=ReleaseFast
              bash tests/integration/test_tmux.bash ./zig-out/bin/mandelbrot
            '';
            installPhase = ''
              mkdir -p $out
              echo "tmux tests passed" > $out/result
            '';
          };
        };

        devShells.default = pkgs.mkShell {
          buildInputs = [
            zig
            pkgs.hyperfine
          ];
        };
      });
}
