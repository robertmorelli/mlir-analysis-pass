#!/bin/sh
# the whoops.patch plugin's checks fail on an add, the real plugin's checks don't
# usage: BUGGY_PLUGIN=path/to/whoops/ZeroAnalysis.dylib ./test_bug.sh file.ll
run() {
  exe=$(mktemp)
  mlir-translate --import-llvm "$2" | mlir-opt --load-pass-plugin="$1" --pass-pipeline='builtin.module(zero-analysis{instrument=true})' |
    mlir-translate --mlir-to-llvmir | clang "$(dirname "$0")/../runtime/zero_check.c" -x ir - -w -o "$exe" && timeout 5 "$exe" 2>&1; rm -f "$exe"
}
run "$BUGGY_PLUGIN" "$1" | grep -q 'violation.*llvm.add' && ! run "$(dirname "$0")/../build/ZeroAnalysis.dylib" "$1" | grep -q violation
