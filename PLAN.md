# PLAN

See [intent](INTENT.md), [completed work](docs/PLAN_LOG.md), and [follow-up context](docs/plan_context/follow-ups.md).

## Completed bounded milestone

- [x] Prepare current Nix test artifacts and make `./test` run unit, CLI, and PTY suites without stale binaries; Linux local suite and Nix full-suite/package pass (context: docs/plan_context/follow-ups.md; done 2026-12-02 17:55 EST; commit 43ec14b).
- [x] Send one coordinator receipt and recoverably remove all 16 handled inbox notes; inbox is empty and no owner decisions remain (done 2026-12-02 17:55 EST; verification commit 43ec14b).

## Next approved work

- [ ] Add cardioid and period-2 bulb early exits with boundary correctness tests and measured performance (context: docs/plan_context/follow-ups.md).
- [ ] Evaluate four-pixel f64 SIMD against the scalar reference and optimized baseline.
- [ ] Replace per-frame worker spawning with a persistent thread pool after measuring its cost.
- [ ] Add multi-sample benchmark statistics and investigate variability before setting regression thresholds.
- [ ] Implement pan shift-and-fill for overlapping cached data.
- [ ] Add arbitrary precision for zooms beyond double-double precision.
- [ ] Expose core functions through a C FFI.
- [ ] Make the info-bar command restore exact deep-zoom coordinates and view settings (context: docs/plan_context/follow-ups.md).
- [ ] Add Julia and Burning Ship fractal types.
- [ ] Establish localization scope and phase through the i18n workflow before implementation.
- [ ] Qualify the five supported OS/architecture build targets through Nix.
- [ ] Verify and implement advertised `--no-color`, `--no-ansi`, and `--simple` behavior.
- [ ] Migrate the legacy build entry point to required Nix builds and update its documentation.
- [x] Replace the retired Garnix badge through the Mechatron CI workflow. (done: 2026-12-20T11:07:12.352170297-05:00, id: 01a2943504e77015bd93ed6385e2e37e, commit: 30b6283, impact: 1, exposure: 10, upfront: 2, carrying: 1)

## Explicitly deferred

- [ ] Compare braille 2×4 rendering with blocks before implementing the deferred mode.
- [ ] Resolve the sextant 2×3 grid mismatch with the cache pyramid before implementing the deferred mode.

## Recent completions

- [x] Fix kitty info-bar toggle scroll (`i` in high-resolution graphics mode) — 2026-06-01 05:42 EDT
- [x] Reconcile cached zoom extraction as implemented in `src/tui/app.zig`; full-suite requalification remains in the current milestone (done 2026-12-02 EST; present at c711e89).

## Interactive README

- [x] Build and verify the interactive README with the native renderer in WebAssembly, then publish it on Pages and link it from GitHub. (impact: 5, exposure: 10, upfront: 6, carrying: 2, id: 01a293cac0bc7386bdd4261eb8997816, done: 2026-12-20T11:12:57.043869495-05:00, commit: 30b6283)
- [x] Move both browser entry points to Elm. Match pointer wheel zoom to the TUI, retain glyphs across jumps and verify custom views, fallback and the deployed page. (impact: 5, exposure: 10, upfront: 7, carrying: 3, id: 01a295048738796b8dcbce3cecdc7c5a, done: 2026-12-20T17:46:47.076272128-05:00, commit: aa67dcc)
