#!/usr/bin/env bash
# The checks that need no Mac: the shared color package is unchanged, the rules build with no
# warnings, the tests pass, and a run of daily puzzles is sound.
set -euo pipefail
cd "$(dirname "$0")/.."
sh Packages/ColorBook/Tools/checksums.sh
swift build -c release -Xswiftc -warnings-as-errors
swift test -c release -Xswiftc -enable-testing
.build/release/labels-tool audit 40
