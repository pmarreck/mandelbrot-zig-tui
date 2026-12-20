# Browser renderer

Build with `nix build .#pages -o result-pages`. Open `result-pages/README.html` in a browser, or pass that file or a deployed URL to `node web/verify.mjs` with Chromium on PATH. The optional second argument names an existing screenshot directory. The HTML works offline. Jump points share one link preview.

The generator takes the lead, initial command, native usage and benchmark from the root README. It embeds the Zig module, Ghostty terminal, worker, screenshot and license texts. The Pages workflow publishes only the generated directory after the Nix checks pass on the main branch.

- `renderer.zig` calls the same iteration and ANSI frame functions as the native CLI. Each worker owns its memory. The output slice lasts until the next call. It needs no WASI imports or filesystem.
- `worker.js` copies that slice before returning. The controller terminates a busy worker when another view supersedes it. The renderer bounds the grid, coordinate range, zoom and iteration count.
- `terminal.js` decodes ANSI with ghostty-web and paints a fixed cell grid. It draws the four quadrants of each block explicitly to avoid gaps from font fallback.
- Both `index.html` and `README.html` mount the same optimized Elm explorer. The static guide, screenshot and opening command work without JavaScript. The Elm model owns navigation, form validation, request IDs and recovery. `explorer.js` connects its ports to the browser, worker and canvas.
- Scroll over the display to center on a cell and double or halve the zoom. Elsewhere the wheel scrolls the page. Preset links preserve Blocks or ASCII, including through Back, Forward and reload. Reset returns to Seahorse Valley in Blocks.
- Edit the center, zoom and iteration count, then select Render. The copyable CLI command reflects the rendered settings. To match the browser grid, add `--cols 150 --rows 39` for the extra info row. The browser accepts structured view parameters and has no editable shell or terminal caret.

The project pins Elm and its offline packages in Nix. Run `nix build .#checks.x86_64-linux.elm` for formatting, Elm tests and elm-review. Both `./test` and the sandboxed full suite require that check.

## Reproduce the screenshot

On a machine with Chromium, Node and Berkeley Mono installed locally, run the following from the checkout. The capture uses the Cobalt2 palette and a 150 × 39 native block frame. It verifies that the installed font loads. Only the resulting PNG belongs on the site.

```sh
nix build
nix build .#ghostty-web -o result-ghostty
node web/capture.mjs result/bin/mandelbrot result-ghostty/dist/ghostty-web.umd.cjs result-capture.png
```

The browser tests exercise desktop keyboard input, a narrow touch viewport, history, jump links, reset and fallback. The required `./test` suite compares the embedded WebAssembly module's output bytes with the CLI before the info bar. It runs under Node without a graphical browser.
