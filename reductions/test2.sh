#!/bin/sh
# a phi is proven nonzero
out=$(opt -passes=sccp,adce "$1" | mlir-translate --import-llvm | mlir-opt --load-pass-plugin="$(dirname "$0")/../build/ZeroAnalysis.dylib" --pass-pipeline='builtin.module(zero-analysis)' 2>&1 >/dev/null)
echo "$out" | grep -q 'argument: .* is nonzero'
