#!/usr/bin/env bash
set -u

# Exercise the actual entry point in disposable trees with a recording Nix
# adapter. The prepared suite has an independently chosen exit status.
root=$(cd "$(dirname "$0")/../.." && pwd)
scratch=$(mktemp -d "${TMPDIR:-/tmp}/mandelbrot-runner.XXXXXX") || exit 1
errors=0
write_script() {
	printf '#!%s\n' "$BASH" > "$1" || exit 1
	cat >> "$1" || exit 1
	chmod +x "$1" || exit 1
}
for status in 0 7; do
	case_dir="$scratch/case $status"
	mkdir -p "$case_dir/tools" "$case_dir/prepared suite/bin" "$case_dir/tests/cli" || exit 1
	cp "$root/test" "$case_dir/test" || exit 1
	write_script "$case_dir/tools/nix" <<'SH'
printf '%s\n' "$*" >> "$CASE_DIR/nix-calls"
if [[ "$1" != build || "$*" != *'.#test-suite'* ]]; then exit 31; fi
if [[ "${BUILD_FAIL:-0}" != 0 ]]; then exit "$BUILD_FAIL"; fi
printf '%s\n' "$CASE_DIR/prepared suite"
SH
	write_script "$case_dir/prepared suite/bin/test-suite" <<'SH'
printf 'executed\n' >> "$CASE_DIR/executions"
exit "$SUITE_STATUS"
SH
	# A legacy fallback must not let the entry point report success.
	printf '#!/usr/bin/env bash\nexit 0\n' > "$case_dir/tests/cli/test_cli.bash"
	output=$(cd "$case_dir" && CASE_DIR="$case_dir" SUITE_STATUS="$status" PATH="$case_dir/tools:$PATH" bash ./test 2>&1)
	rc=$?
	if [[ "$rc" == "$status" && -f "$case_dir/executions" && $(wc -l < "$case_dir/nix-calls") == 1 ]]; then
		printf 'PASS: prepared suite executes once and propagates status %s\n' "$status"
	else
		printf 'FAIL: prepared suite status %s (actual %s)\n%s\n' "$status" "$rc" "$output"
		errors=$((errors + 1))
	fi
done

case_dir="$scratch/build failure"
mkdir -p "$case_dir/tools" || exit 1
cp "$root/test" "$case_dir/test" || exit 1
cp "$scratch/case 0/tools/nix" "$case_dir/tools/nix" || exit 1
output=$(cd "$case_dir" && CASE_DIR="$case_dir" BUILD_FAIL=23 PATH="$case_dir/tools:$PATH" bash ./test 2>&1)
rc=$?
if [[ "$rc" == 23 && ! -f "$case_dir/executions" ]]; then
	printf 'PASS: preparation failure propagates without running a suite\n'
else
	printf 'FAIL: preparation failure (actual %s)\n%s\n' "$rc" "$output"
	errors=$((errors + 1))
fi

# The CLI suite must honor its explicit artifact even if the caller has a
# conflicting environment override or an old executable in the checkout.
case_dir="$scratch/cli selection"
mkdir -p "$case_dir" || exit 1
write_script "$case_dir/selected binary" <<'SH'
printf 'selected\n' >> "$CASE_DIR/selected"
exit 9
SH
write_script "$case_dir/stale binary" <<'SH'
printf 'stale\n' >> "$CASE_DIR/stale"
exit 9
SH
output=$(CASE_DIR="$case_dir" MANDELBROT_BIN="$case_dir/stale binary" bash "$root/tests/cli/test_cli.bash" "$case_dir/selected binary" 2>&1)
rc=$?
if [[ "$rc" != 0 && -s "$case_dir/selected" && ! -e "$case_dir/stale" ]]; then
	printf 'PASS: CLI suite selects explicit artifact over stale environment\n'
else
	printf 'FAIL: CLI suite artifact selection\n%s\n' "$output"
	errors=$((errors + 1))
fi

# A failure in any layer must reach the caller without suppressing later
# layers. Each fixture records its identity independently of the dispatcher.
case_dir="$scratch/suite dispatch"
mkdir -p "$case_dir/tests/cli" "$case_dir/tests/integration" "$case_dir/artifacts/libexec/unit" || exit 1
cp "$root/tests/run-suites.bash" "$case_dir/tests/run-suites.bash" || exit 1
for script in artifacts/libexec/unit/suite-0 tests/cli/test_runner.bash tests/cli/test_cli.bash tests/integration/test_tmux.bash; do
	write_script "$case_dir/$script" <<'SH'
printf '%s\n' "${0##*/}" >> "$CASE_DIR/dispatch"
if [[ "${0##*/}" == "$FAIL_NAME" ]]; then exit 7; fi
SH
done
write_script "$case_dir/node" <<'SH'
printf '%s\n' "${1##*/}" >> "$CASE_DIR/dispatch"
if [[ "${1##*/}" == "$FAIL_NAME" ]]; then exit 7; fi
SH
expected=$'suite-0\ntest_runner.bash\ntest_cli.bash\ntest_tmux.bash\npages.mjs'
for fail_name in none suite-0 test_runner.bash test_cli.bash test_tmux.bash pages.mjs; do
	: > "$case_dir/dispatch"
	output=$(CASE_DIR="$case_dir" FAIL_NAME="$fail_name" PATH="$case_dir:$PATH" bash "$case_dir/tests/run-suites.bash" "$case_dir/artifacts" pages 2>&1)
	rc=$?
	expected_status=1
	if [[ "$fail_name" == none ]]; then expected_status=0; fi
	if [[ "$rc" == "$expected_status" && $(cat "$case_dir/dispatch") == "$expected" ]]; then
		printf 'PASS: all suites execute with failure at %s\n' "$fail_name"
	else
		printf 'FAIL: suite dispatch with failure at %s (status %s)\n%s\n' "$fail_name" "$rc" "$output"
		errors=$((errors + 1))
	fi
done
exit "$errors"
