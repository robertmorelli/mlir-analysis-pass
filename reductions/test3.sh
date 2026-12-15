#!/bin/sh
# something non-constant fits in f32 but not i32
out=$(opt -passes=sccp,adce "$1" | mlir-translate --import-llvm | mlir-opt --load-pass-plugin="$(dirname "$0")/../build/ZeroAnalysis.dylib" --pass-pipeline='builtin.module(zero-analysis)' 2>&1 >/dev/null)
echo "$out" | grep -v constant | grep f32 | grep -qv i32
