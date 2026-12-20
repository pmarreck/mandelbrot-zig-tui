# Mandelbrot-TUI

Zoom into a spiral, pan along its edge, and fly back out in your terminal. Use the mouse or keyboard to explore in true-color blocks, ASCII, or kitty graphics. The native Zig kernel averaged 0.58 ms per 200×60 grid at 1× on an Apple M4 Max. Start in Seahorse Valley at 1,000×.

[![A blue spiral fringed with turquoise and gold curls into Seahorse Valley in a 150-column terminal.](assets/seahorse.png)](https://pmarreck.github.io/mandelbrot-zig-tui/README.html)

**[Explore in your browser](https://pmarreck.github.io/mandelbrot-zig-tui/README.html)** or open the same view in your terminal after [building locally](#run-locally).

```sh
./result/bin/mandelbrot --blocks --center-re -0.7435 --center-im 0.1314 --zoom 1000 --max-iter 512
```

## Run locally

With [Nix and flakes](https://nixos.org/download/) enabled, run these commands from the checkout.

```sh
nix build
./result/bin/mandelbrot
```

Scroll over the fractal to zoom in or out around the cell under your pointer. Click to center and zoom in, right-click to zoom out, or drag to pan. Use the arrow keys to pan and `+` or `-` to zoom. Press `g` to cycle graphics, `i` for view coordinates, `[` or `]` to change the iteration limit, `?` for help, and `q` to quit.

## Record a zoom

This six-second flight ends at a miniature copy of the set. Redirecting output records ANSI frames. Omit `--exit-after` in a terminal to keep exploring after the flight.

```sh
./result/bin/mandelbrot --animate --blocks --duration 6 --fps 30 \
  --center-re -1.769383179195515 --center-im 0.0042368479187367 \
  --zoom-to 1e6 --exit-after
```

[Watch a terminal recording](https://asciinema.org/a/966159) · [See the full set](assets/mandelbrot.png)

## Native performance

The [recorded run](benchmarks/results.log#L121-L130) labeled `40007ac` averaged 10 ReleaseFast runs with a 256-iteration limit. The sequential kernel took 1.21 ms per grid. The parallel figure above covers computation only. Terminal drawing and browser rendering are separate.

See the [optimization history](docs/plan_context/follow-ups.md#historical-performance-evidence). Run `./result/bin/bench-render` to measure the current kernel on your machine.

## Development

Run `./test` on Linux for Nix-built Zig, runner, CLI, PTY and browser-renderer parity tests. The local suite uses Bubblewrap. Run `nix flake check` for sandboxed checks. Build the self-contained browser guide with `nix build .#pages -o result-pages` and open `result-pages/README.html`.

[Renderer and controls](web/README.md) · [Design notes](docs/superpowers/specs) · [MIT license](LICENSE)

[![CI](https://github.com/pmarreck/mandelbrot-zig-tui/actions/workflows/ci.yml/badge.svg)](https://github.com/pmarreck/mandelbrot-zig-tui/actions/workflows/ci.yml)
[![Mechatron Prime CI](https://img.shields.io/endpoint?url=https%3A%2F%2Fthelio-nixos.tail66c90.ts.net%2Fbadges%2Fmandelbrot-zig-tui.json&style=for-the-badge)](https://thelio-nixos.tail66c90.ts.net/mechatron-prime/)
