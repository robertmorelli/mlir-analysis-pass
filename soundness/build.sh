#!/bin/sh
# Instrument a C file and link it into an executable.
#   ./build.sh source.c out [extra objects/flags...]
# OPT selects how the LLVM IR is prepared: "mem2reg" (default; SSA without
# InstCombine, so most of the arithmetic survives for the analysis to see) or
# an -O level such as "-O1".
set -eu
DIR="$(cd "$(dirname "$0")" && pwd)"
PLUGIN="${PLUGIN:-$DIR/../build/ZeroAnalysis.dylib}"
[ -f "$PLUGIN" ] || PLUGIN="$DIR/../build/ZeroAnalysis.so"
SRC=$1 OUT=$2; shift 2
OPT=${OPT:-mem2reg}
T=$(mktemp -d)
if [ "$OPT" = mem2reg ]; then
  clang -g ${CFLAGS:-} -O0 -Xclang -disable-O0-optnone -S -emit-llvm -o "$T/a.ll" "$SRC"
  opt -S -passes=mem2reg -o "$T/b.ll" "$T/a.ll"
else
  clang -g ${CFLAGS:-} "$OPT" -S -emit-llvm -o "$T/b.ll" "$SRC"
fi
mlir-translate --import-llvm --mlir-print-debuginfo "$T/b.ll" -o "$T/c.mlir" 2>/dev/null
mlir-opt --load-pass-plugin="$PLUGIN" \
  --pass-pipeline='builtin.module(zero-analysis{instrument=true})' \
  "$T/c.mlir" -o "$T/d.mlir"
mlir-translate --mlir-to-llvmir "$T/d.mlir" -o "$T/e.ll"
clang -O1 -w -o "$OUT" "$T/e.ll" "$DIR/../runtime/zero_check.c" "$@"
echo "checks inserted: $(grep -c '__zero_check(' "$T/d.mlir")" >&2
rm -rf "$T"
