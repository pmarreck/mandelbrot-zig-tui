# Follow-up context

## Resumption scope

The October 14 fleet request was processed on December 2, 2026. It renews ordinary approved work, requests plan reconciliation, and limits this resumption to a bounded milestone. Explicit holds remain in force. The earlier restoration notice required waiting for direction; the later request supplies that direction. Fourteen legacy greetings contain no outstanding implementation requests.

The selected milestone was restoring trustworthy local verification before further optimization. At resumption, `./test` ran unit and CLI tests but omitted `tests/integration/test_tmux.bash`. The CLI suite defaulted to an existing `zig-out/bin/mandelbrot` and rebuilt only if absent, so it could test stale code. Its positional binary argument was ignored even though Nix passed one. Required tests must run against freshly prepared Nix artifacts, including PTY checks, without publishing test products into the working installation.

The first computation optimization remains cardioid/period-2-bulb early exit. Its previous 20–40% estimate is unverified. Preserve output near boundaries and compare optimized-build measurements before acceptance. SIMD, a persistent worker pool, and multi-sample statistics follow; their previous performance assumptions need fresh measurements.

## Reconciled entries

Cached zoom extraction is present in `src/tui/app.zig` through `findCoveringLevel` and `extractInto`; the old claim that zoom always invalidates the cache is stale. Existing cache tests cover extraction. Requalification belongs to the complete suite.

The info bar already emits view environment variables and has a CLI assertion. Its coordinates use 15 decimal places, so the old requirement to restore an *exact* view remains open for deep zoom and iteration/glyph settings. Do not close it merely because a command is displayed.

The `--no-color`, `--no-ansi`, and `--simple` switches appear in help but need behavior verification. Keep the requirement open rather than trusting the old “wired up” claim.

Braille and sextant modes remain explicitly deferred. Braille needs comparison with blocks; sextants do not align with the 2× cache pyramid. Localization remains a planned direction requiring the canonical i18n workflow. Cross-platform work retains the five-target goal, using current hyphenated command conventions when implemented.

The legacy `build` script still allows direct compilation and README instructions describe that path. A scoped Nix-only build migration remains outstanding. The README's retired Garnix badge also needs replacement under the Mechatron CI workflow.

## Verification milestone

The baseline canonical Nix build succeeded with the pinned Zig 0.16.0 toolchain. The runner regression failed against the old entry point for preparation selection and exit-status propagation; a separate run against the original CLI script failed explicit-artifact selection. Both regressions pass with the changes.

`./test` now prepares ReleaseSafe unit executables and the application through Nix, then executes unit, runner-contract, CLI, and PTY suites locally on every invocation. Local Linux execution uses Bubblewrap with a read-only host filesystem and private process, network, and scratch namespaces. The test-only procps dependency supplies the existing PTY cleanup command. A separate `full-suite` check exercises the same suites in the Nix sandbox. Local confinement on other platforms remains unqualified and fails explicitly; no foreign-platform runtime claim is made.

The final complete local run passed 140 unit tests, nine runner checks, 19 CLI checks, and 17 PTY checks. The canonical Nix package and `checks.x86_64-linux.full-suite` also built successfully with sandboxing enabled. Commit `43ec14b` delivers the verification changes. No Mandelbrot computation optimization is part of this bounded milestone. The next approved computation item is cardioid/period-2-bulb early exit; the October request's one-milestone limit ends this resumption after verification and inbox reconciliation.

One durable coordinator receipt was delivered, all 16 handled envelopes were moved recoverably to Trash, and the project inbox was verified empty. No unresolved owner decision was identified. The original overview remains recoverable from Git history and Trash; its purpose and definitions now live in `INTENT.md` and `TERMINOLOGY.md`.

## Historical performance evidence

The former plan reported Apple M4 Max, 16 cores, ReleaseFast, 200×60 terminal measurements:

| Metric | Baseline (f128, 3 threads, bands) | After f64 hot loop | Total speedup |
|---|---|---|---|
| Shallow (zoom=1) sequential | 41.12 ms/frame | ~1.21 ms/frame | ~34× |
| Deep (zoom=1000) sequential | 66.11 ms/frame | ~2.02 ms/frame | ~33× |
| Shallow parallel (12 threads) | 26.61 ms/frame | ~0.58 ms/frame | ~46× |
| Deep parallel (12 threads) | 25.61 ms/frame | ~0.35 ms/frame | ~73× |

The original record names `benchmarks/results.log` and commits `b33a57d` (threads), `40007ac` (stride), and `12a4a94` (f64 hot loop). These are historical claims, not measurements from this resumption.
