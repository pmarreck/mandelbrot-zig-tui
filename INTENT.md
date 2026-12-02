# Mandelbrot TUI Explorer

An interactive terminal-based Mandelbrot set explorer written in Zig, for people who want to explore the set with mouse and keyboard navigation.

## Desired outcomes

- Render the Mandelbrot set with terminal color and density characters, with higher-resolution block and kitty graphics modes.
- Support click-to-zoom, keyboard navigation, and reproducible views across terminal sizes.
- Keep exploration responsive through measured computation improvements and background caching.
- Preserve deep-zoom precision with a pure computational core separated from terminal I/O.

## Scope and constraints

The original overview called for 256 ANSI colors and f128 precision near 10^-33. Later rendering and double-double designs extend color output and replace production f128 iteration with approximately 30 decimal digits of double-double precision. The original deeper precision goal remains a future requirement; current implementation is not evidence of unlimited zoom accuracy.

The [double-double design](docs/superpowers/specs/2026-04-20-double-double-design.md) retains f128 as a correctness reference. The [README](README.md) describes the implemented interface. Additional fractal types, arbitrary precision, and a C FFI remain planned extensions, not current capability.

Build through Nix. Keep rendering deterministic from explicit state, and preserve independent computation tests, CLI tests, and real-terminal integration tests. Performance claims require measured optimized builds; approximate mathematical membership must not be presented as a proof of membership.

## Verification

Success requires correct escape-time and viewport calculations, consistent precision dispatch, usable terminal interaction, and reproducible view restoration. Run the complete local `./test` and canonical `nix build` before accepting code changes. Record any unavailable or omitted checks explicitly.

Purpose was recovered from the original `PROJECT_OVERVIEW.md`, the README, and the existing design specifications. See [terminology](TERMINOLOGY.md), [open work](PLAN.md), and [completed work](docs/PLAN_LOG.md).
