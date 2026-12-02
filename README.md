[![Garnix](https://img.shields.io/endpoint.svg?url=https%3A%2F%2Fgarnix.io%2Fapi%2Fbadges%2Fpmarreck%2Fmandelbrot-zig-tui%3Fbranch%3Dyolo)](https://garnix.io/repo/pmarreck/mandelbrot-zig-tui)
[![CI](https://github.com/pmarreck/mandelbrot-zig-tui/actions/workflows/ci.yml/badge.svg)](https://github.com/pmarreck/mandelbrot-zig-tui/actions/workflows/ci.yml)

# mandelbrot-zig-tui

An interactive terminal-based Mandelbrot set explorer written in pure Zig, capable of rendering 30+ frames per second with true-color 24-bit rendering, a multi-resolution background pre-computation cache, and sub-character-resolution Unicode glyph rendering.

![Mandelbrot TUI Screenshot](assets/mandelbrot.png)

[![asciicast](https://asciinema.org/a/966159.svg)](https://asciinema.org/a/966159)

## Features

### Rendering
- **True-color 24-bit rendering** — ANSI `\x1b[38;2;R;G;B` escapes with the Bernstein polynomial palette from the Wikipedia Mandelbrot article; smooth iteration count via `n + 1 - log2(log2(|z|))` eliminates color banding
- **Three glyph modes, toggleable at runtime**:
  - **Density** (default): ASCII density characters `.:-=+*#%@` provide luminance texture alongside color
  - **Blocks**: Unicode quadrant characters (`▖▗▘▙▚▛▜▝▞▟▀▄▌▐█`) render each terminal cell as a 2×2 sub-pixel grid with two-color FG+BG via median-split clustering — 4× spatial resolution for the Mandelbrot set's intricate boundary
  - **Kitty**: true per-pixel rendering via the [kitty graphics protocol](https://sw.kovidgoyal.net/kitty/graphics-protocol/) (kitty, Ghostty, WezTerm, recent Konsole). Frame is rasterized at native cell-pixel resolution and sent as chunked base64 RGB. Auto-detected via active `a=q` probe with env-var fallback; `--force-kitty` overrides for SSH sessions where env vars are stripped. Image is placed at `z=-1` so the help modal and info bar overlay correctly.
- **Adaptive iterations** — max iterations auto-scale with zoom depth via `base + 50 * log2(zoom)`
- **SIGWINCH-responsive** — re-renders on terminal resize without state loss

### Precision & Performance
- **Hardware f64 hot loop with double-double fallback** — f64 by default (fast on Apple Silicon / x86_64), automatically falls back to double-double (DD) arithmetic when zoom exceeds 10^13. DD represents high-precision numbers as two f64 values (`hi + lo`) using QD-style algorithms (TwoSum, TwoProd via `@mulAdd`), giving ~30 digits of precision using hardware f64 throughout — 3-10x faster than soft-float f128 emulation. f128 stays as test-only ground truth for verifying DD correctness.
- **Multi-threaded rendering** — auto-detects CPU count (cap 12), stride-based row assignment for balanced load across threads. 30-70x end-to-end speedup over the naive baseline on Apple M4 Max.
- **Progressive multi-resolution cache + zoom-in prefetch** — 3-level pyramid (1×, 2×, 4×) with 3-offset parallel doubling in the background. After each frame, idle threads progressively fill Level 1 (2× density) and Level 2 (4× density). When the user zooms in 2× at any cursor position, the new viewport's grid step is bit-exactly Level 1's step, so a covering sub-grid is extracted from Level 1 in O(W·H) memory bandwidth instead of running the full escape-time loop. Cap at Level 2 keeps memory bounded across all glyph modes (kitty graphics renders at native cell-pixel resolution and would otherwise blow up at deeper levels).
- **Race-free cache invalidation** — generation counter + thread-join barrier; no mutexes, no use-after-free.

### Interaction
- **Mouse navigation** — left-click to zoom in, right-click to zoom out, drag to pan (live re-render), scroll wheel zoom at cursor
- **Keyboard navigation** — `+`/`-` zoom at center, arrow keys pan, `[`/`]` adjust max iterations, `i` toggle info bar, `g` cycle glyph mode, `?`/`h` help modal overlay (any key closes), `q` quit
- **Bookmarkable views** — info bar shows a reproducible command (env vars) to restore the exact view from any terminal size
- **Benchmark mode** — `--bench-zoom-sequence N` renders N progressive zoom frames with per-frame timing, perfect for `hyperfine` or scripted perf testing

## Screenshot

The screenshot above shows the Mandelbrot set at the default view: centered at (-0.5, 0.0) with the full set visible, rendered in density mode with the Bernstein polynomial color palette.

## Building

Requires [Nix](https://nixos.org/download.html) with flakes enabled.

```bash
# Build (ReleaseFast, via nix sandbox — reproducible)
./build

# Build debug (zig directly, faster iteration)
./build debug

# Run directly
nix develop -c zig build run

# Run the full local suite (unit, runner, CLI, and PTY integration tests)
./test

# Run benchmarks (ReleaseFast, three scenarios with regression detection)
./bm

# Run every check declared in flake.nix (build + unit + CLI + tmux PTY tests).
# Pulls tmux only into the tmux-test derivation — does NOT pollute `nix develop`.
nix flake check
```

The binary lands at `zig-out/bin/mandelbrot`.

## Usage

```
mandelbrot [OPTIONS]

Options:
  -h, --help                 Show this help
  --about                    Show version and platform info
  --single-frame             Render one frame to stdout and exit
  --bench-zoom-sequence N    Render N zoom-in frames for perf testing, print timing, exit
  --bench-quiet              With --bench-zoom-sequence: suppress per-frame output
  --glyph=MODE               Initial glyph mode: density (default), blocks, or kitty
  --blocks                   Shortcut for --glyph=blocks (== MANDELBROT_SUBBLOCK=1)
  --kitty                    Shortcut for --glyph=kitty (true per-pixel rendering)
  --force-kitty              Treat the terminal as kitty-graphics capable even if
                             auto-detection fails (e.g. SSH where env vars are stripped)

Controls:
  Left-click     Zoom in 2x at click point
  Right-click    Zoom out 2x at click point
  Drag           Pan (live re-render)
  Scroll wheel   Zoom in/out at cursor
  +/=            Zoom in 2x at center
  -              Zoom out 2x at center
  Arrow keys     Pan
  [/]            Decrease/increase max iterations
  i              Toggle info bar
  g              Cycle glyph mode (density, blocks, kitty if available)
  ? / h          Show keyboard + mouse help modal (any key to close)
  q / Ctrl-C     Quit

Environment variables (view injection / bookmarking):
  MANDELBROT_CENTER_RE     Center real coordinate
  MANDELBROT_CENTER_IM     Center imaginary coordinate
  MANDELBROT_ZOOM          Zoom level
  MANDELBROT_MAX_ITER      Max iteration count
  MANDELBROT_COLS          Override terminal width
  MANDELBROT_ROWS          Override terminal height
  MANDELBROT_SUBBLOCK      Set to true/1/yes/on to start in blocks mode
  MANDELBROT_FRAME_MARKER  Test instrumentation: emit an APC sync marker after each
                           frame flush (silent on real terminals; captured by tmux
                           pipe-pane in the integration test harness)
```

### Animation mode

Render a scriptable zoom animation (in or out) between the default view and a focal point. Ideal for producing demo GIFs with `asciinema` or `vhs`.

```bash
# Zoom INTO a mini-mandelbrot (self-similar copy of the whole set) over 6s at 30fps,
# pause 3s on final frame, then exit.
./mandelbrot \
    --animate \
    --center-re -1.7693831791955150 \
    --center-im  0.0042368479187367 \
    --zoom-to 1e6 \
    --duration 6 \
    --fps 30 \
    --glyph=blocks \
    --exit-after \
    --hold-ms 3000
```

Other interesting zoom targets to try:

| Name             | `--center-re`    | `--center-im`   | Suggested `--zoom-to` |
|------------------|------------------|-----------------|------------------------|
| Mini-mandelbrot  | `-1.7693831791955150` | `0.0042368479187367` | `1e6` |
| Misiurewicz      | `-0.77568377`    | `0.13646737`    | `1e5` |
| Seahorse valley  | `-0.74877`       | `0.06513`       | `1e5` |
| Elephant valley  | `0.275`          | `0.006`         | `1e5` |
| Triple spiral    | `-0.088`         | `0.654`         | `1e4` |
| West bulb        | `-1.25066`       | `0.02012`       | `1e4` |

- By default the camera stays locked on the focal point for the entire animation (matches standard fractal-zoom video style). Use `--start-center-re/im` and `--end-center-re/im` to opt into a moving camera that pans across the plane.
- Zoom interpolation is logarithmic (geometric) so each frame multiplies zoom by a constant ratio, producing perceptually uniform motion. Center interpolation is linear (and a no-op in the default fixed-center case).
- Animation detects non-tty stdout and skips terminal setup, making it pipeable to recording tools or files
- Frame timing stats print to stderr at the end
- Without `--exit-after`, the animation drops into interactive mode at the final state so you can continue exploring

## Testing

`./test` prepares ReleaseSafe executables with `nix build .#test-suite`, then
executes every suite on each invocation, even when the build is cached. It passes
the prepared executable explicitly to the CLI and PTY suites, so an older
`zig-out/bin/mandelbrot` cannot affect the result. Local execution currently
requires Linux and runs with a read-only host filesystem and private process,
network, and scratch namespaces through Bubblewrap. Other hosts can run the
sandboxed `checks.<system>.full-suite` Nix check; local confinement there remains
unqualified.

The runner contract additionally checks preparation failure, suite exit status,
paths containing spaces, and explicit CLI artifact selection. The existing
test layers remain wired into `nix flake check`:

| Layer | Runner | What it verifies |
|-------|--------|------------------|
| Unit tests | `zig build test` (or `checks.test`) | Pure-function semantics: viewport math, DD arithmetic, escape-time correctness, color palette, cache pyramid, animation interpolation, input parsing, renderer output shape |
| CLI tests | `tests/cli/test_cli.bash` (or `checks.cli-test`) | Command-line surface: `--help` output, exit codes, `--single-frame` byte patterns, `--kitty` env gating, `--force-kitty` bypass, `--animate` validation |
| **PTY integration** | `tests/integration/test_tmux.bash` (or `checks.tmux-test`) | End-to-end interactive behavior in a real PTY: initial render, key handling (`g`, `?`, `h`, `Esc`, `i`, `q`), help modal open/close, SIGWINCH redraw, `--force-kitty` startup |

The integration tests are **event-driven, not poll-and-sleep** — there are no `sleep` calls in the test code. The mechanism:

1. The app, when `MANDELBROT_FRAME_MARKER=1` is set, emits an APC sync marker (`ESC _ = F R A M E = ESC \`) after every frame flush. APC is silently consumed by terminals (invisible), but tmux's `pipe-pane` captures it raw.
2. Each test attaches `pipe-pane` to a FIFO, runs `stdbuf -o0 tr ESC \n | grep --line-buffered =FRAME=` to surface markers as lines on file descriptor 4, and uses `read -t 5 -u 4` to block until the next marker arrives.
3. `stdbuf -o0` disables `tr`'s 4 KB block buffering — without it, early markers sit in `tr`'s stdout buffer and miss the per-test timeout.

Result: the full integration suite runs in ~2.7 seconds on a release build, and there's no flake-by-design from arbitrary sleep durations on slow CI.

```bash
./test                                     # complete local run against current Nix artifacts
bash tests/cli/test_cli.bash /path/to/mandelbrot  # focused CLI check, explicit prepared binary
nix flake check                            # sandboxed checks, potentially cached
```

## Architecture

```
src/
  core/                    Pure computation (no I/O, no side effects)
    mandelbrot.zig         f64/DD/f128 escape-time + parallel region fill + 3-offset doubling
    dd.zig                 Double-double arithmetic (two f64 → ~30-digit precision)
    viewport.zig           Screen↔complex mapping, zoom, pan, adaptive iter
    coloring.zig           Bernstein palette + density chars + quadrant glyphs
    cache.zig              5-level resolution pyramid (CacheLevel + CacheStack)
    animation.zig          Pure frame interpolation (linear center + log zoom)
  tui/                     I/O adapter layer
    terminal.zig           Raw mode, mouse (SGR 1002/1006), SIGWINCH, cursor, tty detection,
                           cell pixel size (TIOCGWINSZ), kitty graphics probe (a=q + 200ms poll)
    input.zig              Byte stream → Event parser (pure)
    renderer.zig           Pure: RenderState + iter_buf → ANSI/kitty bytes (density + blocks +
                           kitty modes; help modal overlay)
    pool.zig               Long-lived coordinator thread for background pre-computation
    app.zig                Event loop + state machine + cache lifecycle + runAnimation +
                           help modal capture + kitty image cleanup on transitions
  main.zig                 CLI args, env vars, entry point

tests/
  unit/                    Zig unit tests (per module)
  cli/test_cli.bash        Black-box CLI tests (--help, --single-frame, --kitty gating, etc.)
  integration/             PTY-driven tmux integration tests with frame-marker sync
  benchmark/bench_render.zig
```

The `core/` layer is 100% pure functions — no I/O, no allocations beyond caller-provided buffers, no side effects. This is the natural seam for a future C FFI.

## Technical Highlights

Building this ended up touching a surprisingly deep stack of production-grade techniques:

### 1. Hexagonal architecture (ports and adapters)
The `core/` modules (`mandelbrot`, `viewport`, `coloring`, `cache`) are pure computation and data structures. They have no knowledge of terminals, threads, allocators beyond what the caller provides, or stdin/stdout. The `tui/` modules form the adapter layer that handles all I/O. This meant the f64 optimization below could be done entirely in the core with zero TUI changes, and conversely the block quadrant renderer only touched the adapter layer.

### 2. Smooth iteration count for color continuity
The classic escape-time algorithm produces integer iteration counts that cause visible color banding. The "smooth coloring" formula `n + 1 - log2(log2(|z_n|))` produces a continuous real number that interpolates cleanly across the color palette. This requires raising the bailout radius from 2 to 256 so the log-log term converges cleanly.

### 3. f64 hot loop with double-double fallback (30-70x speedup + deep-zoom precision)
Apple Silicon (and most ARM64/x86_64) has no hardware `f128`; soft-float emulation is 30-50x slower than hardware `f64`. The inner iteration loop uses a comptime-generic implementation (`computeIterationsT`) that dispatches on the float type. Above the f64 precision threshold (~zoom 10^13), it switches to **double-double (DD)** arithmetic instead of f128.

DD represents a high-precision number as two f64 values: `value = hi + lo`, where `|hi| >= |lo|` and `lo` carries the roundoff error. Arithmetic operations use QD-style algorithms (Dekker/Knuth TwoSum for addition, TwoProd via `@mulAdd` for multiplication). All ops run on hardware f64 — no soft-float — giving ~106 bits of mantissa (~30 decimal digits), enough for zoom levels up to ~10^30. Testing verifies DD matches f128 (kept as test-only ground truth) within tight epsilon across zoom depths.

Critical detail: `DD.fromF128(x)` converts an f128 to DD while preserving precision (splitting into `hi + lo`). Using `DD.fromF64(@floatCast(x))` instead would truncate to 52 bits before iteration starts, causing adjacent pixels at zoom > 1e15 to quantize to identical DD values regardless of DD's iteration precision.

This alone gave roughly 34x sequential speedup (41 ms → 1.2 ms per 200x60 frame) at shallow zoom, plus deep-zoom capability that's 3-10x faster than the old f128 fallback (~9 ms/frame at zoom 1e16).

### 4. Progressive multi-resolution cache with zoom-in prefetch
A 3-level resolution pyramid keeps Level 0 at display resolution, Level 1 at 2× density, Level 2 at 4× density. Each level covers the same complex-plane bounding box with doubled point density. Background threads fill Levels 1–2 progressively after every render.

When the user changes viewport, `findCoveringLevel` scans the deeper levels for one whose grid step matches the new viewport's step bit-exactly AND whose bounding box contains the new viewport. On a hit, `extractInto` copies the right W×H sub-grid into the iteration buffer in O(W·H) memory bandwidth — no escape-time computation. The math: a 2× zoom-in at *any* cursor position produces a new origin that lands exactly on Level 1's grid (the cursor maps to a Level 0 sample, which is also a Level 1 sample), so as long as Level 1's bbox contains the new bbox (always true when the cursor is inside the central half of the screen on each axis), the frame comes back instantly.

The doubling step uses a clean 3-way parallel decomposition. Going from W×H to 2W×2H, the original W×H points are inherited at even indices; the 3W×H new points fall naturally into three patterns (odd-col/even-row, even-col/odd-row, odd-col/odd-row) that can be computed by 3 independent threads with zero synchronization between them. Each thread does exactly the same amount of work.

The 3-level cap (vs an earlier 5-level design) keeps memory bounded across all glyph modes — kitty graphics renders at native cell-pixel resolution where Level 4 alone would be hundreds of megabytes. Level 1 satisfies the most common zoom interaction (`+`, click, scroll); Level 2 covers 4× zooms (which the UI doesn't expose as a single action but the math is symmetric).

### 5. Race-free cache invalidation without mutexes
A long-lived coordinator thread drives the background pre-computation. When the user changes the viewport, the main thread calls `scheduler.stop()` which bumps an atomic generation counter (workers check it per-row and bail) AND joins the coordinator — a full barrier before the cache is invalidated. Subsequent render calls `requestWork()` which respawns a fresh coordinator. No mutexes on the data buffers; generation counter is the sole synchronization primitive.

### 6. Stride-based parallel row assignment
The Mandelbrot set's interior concentrates near the center of the default view, producing severe load imbalance with contiguous row bands (the middle band hits max_iter on every pixel while edges escape quickly). Stride assignment — thread `i` of N processes rows `i, i+N, i+2N, ...` — gives every thread a statistically similar mix of interior and exterior pixels. Improved speedup from 1.55x to 7x on Shallow scenarios with 12 threads.

### 7. Two-color block quadrant rendering (median-split clustering)
In blocks mode, each terminal cell reads a 2×2 grid of sub-pixels and emits a Unicode block quadrant character with two colors (FG + BG). For the 16 possible sub-pixel "on/off" patterns, a lookup table gives the corresponding glyph. Colors are chosen by median-split clustering on the 4 sub-pixel iteration values: sub-pixels above the median go into the FG group, below into BG. Interior (in-set) sub-pixels always go to BG (black). The result: 4× spatial resolution at the boundary, where the Mandelbrot's filigree actually lives.

### 8. SGR mouse protocol with drag tracking
Beyond click-to-zoom: mouse-down records a drag origin, motion events during button-held pan the viewport with per-event re-renders (live drag), and mouse-up only triggers zoom if no drag occurred. Mode 1002 (button-event tracking) reports motion-while-held; mode 1006 (SGR format) supports column/row values above 223 so the protocol works at arbitrary terminal sizes.

### 9. Hypervisor-friendly benchmark harness
The `--bench-zoom-sequence N --bench-quiet` flags make the binary a pure measurement target for `hyperfine`. The `./bm` script tracks speedup ratios across commits and flags regressions >10% in a persistent log. Combined with the Zig unit-test benchmark (`./bm` runs three scenarios: shallow, deep, small), this gives both micro and end-to-end performance telemetry.

## Development Process

This project was built using a structured TDD-first workflow via the [`superpowers` skill suite](https://github.com/anthropics/claude-agent-sdk):

1. **Brainstorm → Spec → Plan → Execute**. Every feature starts with a conversational scoping session that produces a design spec. The spec is reviewed before writing the implementation plan, which is reviewed before any code is written. Only then does implementation begin.
2. **Subagent-driven execution**. Each task in the plan is dispatched to a fresh subagent with exactly the context it needs. Subagents follow TDD rigorously — failing test first, minimum code to pass, refactor — and commit after each task. The supervising agent reviews each subagent's work for spec compliance and code quality before moving to the next task.
3. **Hexagonal discipline**. The module structure (`core/` pure, `tui/` I/O) is enforced by Zig's import graph: `core/` files never import `tui/` files. This makes refactoring safe — the f64 optimization touched only `mandelbrot.zig` and existing tests continued to pass unchanged, proving the change was purely internal.
4. **Everything testable**. The render pipeline is `(state, iter_buf) → ANSI bytes` — a pure function. Deterministic. The buffer can be computed synchronously in tests. The event loop's state transitions (`processEvent`) are likewise pure. 100+ unit tests + 12 CLI tests verify every layer.
5. **Benchmark-driven optimization**. Each perf optimization was isolated in its own commit and measured against the previous commit's benchmark results. The evidence trail lives in `benchmarks/results.log`. No optimization was accepted without a measured improvement.

The specs and plans for each feature are in `docs/superpowers/specs/` and `docs/superpowers/plans/` — they read as a retrospective of how each design decision was made.

## License

MIT
