#!/usr/bin/env bash
set -uo pipefail
cd "$(dirname "$0")"
failed=()
for build in ${1:-spec builds/*}; do
	for db in postgres sqlite; do
		image=onespec/$(basename "$build"):$db
		docker build -q --build-arg DB=$db -t "$image" "$build" >/dev/null && ./parity.sh "$image" || failed+=("$image")
	done
done
if [ ${#failed[@]} -gt 0 ]; then echo "FAILED: ${failed[*]}"; exit 1; fi
echo "all passed"
