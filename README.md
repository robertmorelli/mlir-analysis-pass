# MLIR out-of-tree dataflow analysis template

A starting point for writing an MLIR dataflow analysis as a loadable `mlir-opt`
plugin, with no LLVM source tree required and nothing to patch upstream.

The included analysis, `zero-analysis`, decides which integer values in the LLVM
dialect are known to be zero. It has exactly two transfer rules and is meant to
be replaced: the point is the scaffolding around it.

## Building

```sh
cmake -S . -B build
cmake --build build
ctest --test-dir build --output-on-failure
```

That is the whole procedure on Linux, macOS, and WSL2. There is no platform
flag to set and no path to edit. `CMakeLists.txt` finds MLIR by asking
whichever `llvm-config` is on your `PATH` where its CMake package lives, so if
`mlir-opt` runs, the build should configure.

To build against a specific MLIR instead:

```sh
cmake -S . -B build -DMLIR_DIR=/path/to/prefix/lib/cmake/mlir
```

You need an LLVM built with MLIR enabled and plugins enabled
(`-DLLVM_ENABLE_PROJECTS=mlir -DLLVM_ENABLE_PLUGINS=ON`; both are ordinary on
Linux and macOS). Distribution packages work: on Debian and Ubuntu that is
`libmlir-dev` alongside `llvm-dev`. On macOS, Homebrew's `llvm` is the easy
route if it ships `mlir-opt` for your version; otherwise build LLVM yourself.
The configure step diagnoses the cases it can detect — no MLIR
found, plugins disabled in the host LLVM, or an `mlir-opt` on `PATH` whose
version does not match what you are building against.

## Running

```sh
./run.sh input.mlir
```

`run.sh` locates the plugin whatever it is called on your platform and puts the
annotated listing on stdout. Or invoke `mlir-opt` yourself:

```sh
mlir-opt --load-pass-plugin=build/ZeroAnalysis.so \
         --pass-pipeline='builtin.module(zero-analysis)' \
         input.mlir -o /dev/null
```

using `build/ZeroAnalysis.dylib` on macOS. The pass leaves the IR unchanged and
writes it to stdout as usual; the annotated view goes to stderr, so the two
streams can be redirected independently. Annotations are comments, so the
annotated listing is still valid MLIR. Values at top or bottom are left
unannotated, so that what prints is exactly what was proved.

Get input in the LLVM dialect from C with:

```sh
clang -S -emit-llvm -o - input.c | mlir-translate --import-llvm
```

## What is where

Two files hold the analysis; the rest is reusable scaffolding.

| File | |
|---|---|
| `ZeroDomain.h` | The abstract domain: the lattice elements and their join. |
| `ZeroAnalysis.cpp` | The transfer function: two rules, plus a default. |
| `ZeroAnalysis.h` | Ties the domain to MLIR's sparse forward analysis. |
| `Annotate.{h,cpp}` | Prints IR with a comment on each value. Domain-agnostic. |
| `Plugin.cpp` | The pass, the solver setup, and the `mlir-opt` entry point. |
| `cmake/RunTest.cmake` | The test runner. |

To build a different analysis, replace `ZeroDomain.h` and the transfer
functions in `ZeroAnalysis.cpp`. To rename the whole thing, rename the files,
the `zero` namespace, and the three places `ZeroAnalysis` and `zero-analysis`
appear in `CMakeLists.txt` and `Plugin.cpp`.

## Find fun facts
this will find a few locations in sqlite where f32 works as an int representation but i32 doesnt
```sh
clang -S -emit-llvm -o - input.c |
  mlir-translate --import-llvm |
  mlir-opt --load-pass-plugin=build/ZeroAnalysis.dylib \
    --pass-pipeline='builtin.module(zero-analysis)' -o /dev/null 2>&1 |
  grep -v 'i32' | grep 'i64, f32' | grep -v 'constant'
```
so i guess they could have saved 4 bytes somewhere... maybe
