#!/bin/sh
# Interestingness test for the injected bug (inject-bug.patch).
# A whole program (LLVM IR with its own main) is interesting when, after
# instrumentation with the BUGGY plugin, running it reports a violated fact
# about an llvm.add, while the same program instrumented with the CORRECT
# plugin runs without any violation.  The second half keeps llvm-reduce from
# "finding" violations it created itself by introducing undef/poison.
#   BUGGY_PLUGIN=/path/to/buggy/ZeroAnalysis.dylib ./test_bug.sh file.ll
DIR="$(cd "$(dirname "$0")" && pwd)"
GOOD="$DIR/../build/ZeroAnalysis.dylib"
BAD="${BUGGY_PLUGIN:?set BUGGY_PLUGIN}"
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
mlir-translate --import-llvm "$1" -o "$T/in.mlir" 2>/dev/null || exit 1
build() { # plugin exe
  mlir-opt --load-pass-plugin="$1" \
    --pass-pipeline='builtin.module(zero-analysis{instrument=true})' \
    "$T/in.mlir" -o "$T/$2.mlir" 2>/dev/null &&
  mlir-translate --mlir-to-llvmir "$T/$2.mlir" -o "$T/$2.ll" 2>/dev/null &&
  clang -O0 -w -o "$T/$2" "$T/$2.ll" "$DIR/../runtime/zero_check.c" 2>/dev/null
}
build "$BAD" bad || exit 1
build "$GOOD" good || exit 1
timeout 5 "$T/bad" 2000 >/dev/null 2>"$T/bad.err"
grep -q 'soundness violation.*llvm.add' "$T/bad.err" || exit 1
timeout 5 "$T/good" 2000 >/dev/null 2>"$T/good.err"
[ $? -lt 124 ] || exit 1
grep -q 'soundness violation' "$T/good.err" && exit 1
exit 0
