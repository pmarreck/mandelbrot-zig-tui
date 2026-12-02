# PLAN log

Completed PLAN.md items retired by plan-retire, oldest retirement first.

## Retired 2026-12-02

- [x] [Completed] Project scaffolding (build.zig, flake.nix, scripts) — ~2026-04-01 14:45 EST
- [x] [Completed] Core mandelbrot computation (f128 escape-time + region fill) — ~2026-04-01 15:00 EST
- [x] [Completed] Core viewport math (screen↔complex, zoom, pan, adaptive iter) — ~2026-04-01 15:15 EST
- [x] [Completed] Core coloring (density chars + 256-color gradient) — ~2026-04-01 15:30 EST
- [x] [Completed] TUI input parsing (keys, arrows, SGR mouse) — ~2026-04-01 15:45 EST
- [x] [Completed] TUI terminal control (raw mode, mouse, SIGWINCH) — ~2026-04-01 16:00 EST
- [x] [Completed] TUI renderer (pure state → ANSI buffer) — ~2026-04-01 16:15 EST
- [x] [Completed] TUI app event loop + main entry point — ~2026-04-01 16:30 EST
- [x] [Completed] CLI test suite — ~2026-04-01 16:40 EST
- [x] [Completed] Progressive pre-rendering: CacheLevel + CacheStack — ~2026-04-19 18:00 EST
- [x] [Completed] Parallel computeRegion (3-thread row-band split) — ~2026-04-19 18:15 EST
- [x] [Completed] 3-offset doubling algorithm with generation-counter cancellation — ~2026-04-19 18:30 EST
- [x] [Completed] BackgroundScheduler (coordinator + pre-computation of levels 1-4) — ~2026-04-19 18:40 EST
- [x] [Completed] renderFrameFromBuffer (decoupled compute from render) — ~2026-04-19 18:45 EST
- [x] [Completed] Cache-aware event loop integration — ~2026-04-19 18:55 EST
- [x] [Completed] Benchmark suite baseline (./bm) — ~2026-04-19 19:05 EST
- [x] [Completed] Perf: thread count auto-detect (cap 12) — ~2026-04-19 20:45 EST
- [x] [Completed] Perf: stride-based (interleaved) row assignment — ~2026-04-19 21:00 EST
- [x] [Completed] Perf: f64 hot loop with f128 fallback above zoom 10^13 — ~2026-04-19 21:20 EST
- [x] [Completed] Perf: --bench-zoom-sequence CLI flag + hyperfine-friendly --bench-quiet — ~2026-04-19 21:30 EST
- [x] [Completed] Benchmark regression detection in bm script — ~2026-04-19 20:15 EST
- [x] [Completed] Block quadrant glyph mode (2×2 sub-pixel rendering, `g` toggle, `--glyph=blocks`, `MANDELBROT_SUBBLOCK` env var) — ~2026-04-20 EST
- [x] [Recent completions] Animated zoom mode (`--animate`, linear center + log zoom, stats to stderr, non-tty aware for recording) — ~2026-04-20 EST
- [x] [Recent completions] Double-double arithmetic replacing f128 soft-float fallback — ~2026-04-20 EST
