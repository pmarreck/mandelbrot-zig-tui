#!/usr/bin/env bash
set -u
set +f

artifacts=$1
root=$(cd "$(dirname "$0")/.." && pwd)
errors=0
run() {
	"$@"
	local status=$?
	if [ "$status" -ne 0 ]; then errors=$((errors + 1)); fi
}

echo '=== Unit tests (ReleaseSafe) ==='
units=("$artifacts"/libexec/unit/suite-*)
if [[ ! -x "${units[0]}" ]]; then
	echo 'Missing prepared unit executables' >&2
	exit 1
fi
for unit in "${units[@]}"; do run "$unit"; done
echo '=== Runner contract ==='
run bash "$root/tests/cli/test_runner.bash"
echo '=== CLI tests ==='
run bash "$root/tests/cli/test_cli.bash" "$artifacts/bin/mandelbrot"
echo '=== PTY integration tests ==='
run bash "$root/tests/integration/test_tmux.bash" "$artifacts/bin/mandelbrot"
run node "$root/tests/pages.mjs" "$artifacts/bin/mandelbrot" "$2"
printf 'Failed suites: %s\n' "$errors"
exit "$errors"
