#ifndef ZERO_INSTRUMENT_H
#define ZERO_INSTRUMENT_H

#include "ZeroDomain.h"
#include "mlir/IR/BuiltinOps.h"
#include "llvm/ADT/STLFunctionalExtras.h"

namespace zero {

/// Turn every proved fact into a runtime check.  For each integer value in an
/// llvm.func whose state is not bottom or plain top, insert right after its
/// definition
///
///     llvm.call @__zero_check(%ok, %msg) : (i1, !llvm.ptr) -> ()
///
/// where %ok is the fact evaluated on the concrete value and %msg names the
/// source location and the fact.  The runtime (runtime/zero_check.c) prints the
/// message and aborts when %ok is false.
void instrument(mlir::ModuleOp module,
                llvm::function_ref<IntReprState(mlir::Value)> lookup);

} // namespace zero

#endif
