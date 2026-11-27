#!/bin/sh
set -e
root="$(cd "$(dirname "$0")/.." && pwd)"
for test in "$root"/tests/*_test.lua; do
	lua "$test" "$root" | tail -1
done
