{ pkgs, zig, self }:
let
  frontend = import ./elm { inherit pkgs; };
  wasm = pkgs.runCommand "mandelbrot-wasm" { nativeBuildInputs = [ zig ]; } ''
    export ZIG_GLOBAL_CACHE_DIR=$TMPDIR/cache
    mkdir -p "$out"
    cd ${../src}
    zig build-exe -target wasm32-freestanding -O ReleaseSmall -fno-entry \
      --export=render --export=frame --export-memory -femit-bin="$out/renderer.wasm" \
      --dep mandelbrot --dep renderer -Mroot=${./renderer.zig} \
      --dep dd --dep cache -Mmandelbrot=core/mandelbrot.zig \
      --dep mandelbrot --dep coloring -Mrenderer=tui/renderer.zig \
      -Mdd=core/dd.zig -Mcache=core/cache.zig --dep mandelbrot -Mcoloring=core/coloring.zig
  '';
  ghostty = pkgs.fetchurl {
    url = "https://registry.npmjs.org/ghostty-web/-/ghostty-web-0.4.0.tgz";
    hash = "sha256-kL9HO2x/Q6teUu6Y2CleBPscawe5KOl5VInfHoy4gC4=";
  };
  vtLicense = pkgs.fetchurl {
    url = "https://raw.githubusercontent.com/ghostty-org/ghostty/v1.2.3/LICENSE";
    hash = "sha256-OGIRhz5begL2Y65Net+WKFmZ+RYI+PnzH+z9D0CV5vE=";
  };
  runtime = pkgs.runCommand "ghostty-web-0.4.0" {} ''
    mkdir "$out"
    tar -xzf ${ghostty} --strip-components=1 -C "$out" package/dist/ghostty-web.umd.cjs package/LICENSE
    tar -xJOf ${zig.src} --occurrence=1 --no-wildcards-match-slash --wildcards '*/LICENSE' > "$out/zig-license"
    test -s "$out/zig-license"
  '';
  revision = if self ? rev && self ? revCount then "r${toString self.revCount}-${builtins.substring 0 6 self.rev}" else "local preview";
  pages = pkgs.runCommand "mandelbrot-pages" {
    nativeBuildInputs = [ pkgs.nodejs pkgs.pandoc ];
  } ''
    mkdir "$out"
    cd ${../.}
    node web/generate.mjs "$out" ${wasm}/renderer.wasm ${runtime} ${vtLicense} '${revision}' '${self.rev or ""}' ${frontend}
  '';
in { inherit wasm pages runtime; }
