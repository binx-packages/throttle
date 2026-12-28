#!/bin/sh
# Runs the package's tests with coverage: ./test.sh [binx test arguments]
#
# Every line must run (100%). `--seed 1` gives a virtual clock: a test that waits
# for half a minute takes no time.
set -eu
cd "$(dirname "$0")"

binx test tests --coverage --min 100 --seed 1 "$@"
