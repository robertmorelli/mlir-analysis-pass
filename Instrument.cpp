#include "Instrument.h"

#include "mlir/Dialect/LLVMIR/LLVMDialect.h"
#include "mlir/IR/Builders.h"
#include "mlir/IR/Matchers.h"
#include "llvm/ADT/APInt.h"
#include "llvm/Support/raw_ostream.h"

using namespace mlir;

namespace zero {

static constexpr const char *checkName = "__zero_check";

static bool worthChecking(const IntReprState &state) {
  if (state.isBottom())
    return false;
  return !(state.kind == Kind::Top && state.lowestOne == -1);
}

static Value intConstant(OpBuilder &b, Location loc, Type type,
                         const llvm::APInt &value) {
  return LLVM::ConstantOp::create(b, loc, type, b.getIntegerAttr(type, value));
}

// The fact as an i1: zero -> v == 0, nonzero -> v != 0, and a known bit range
// [lo, hi] -> (v & ~mask(lo..hi)) == 0.  Facts are conjoined.
static Value buildCondition(OpBuilder &b, Location loc, Value v,
                            IntReprState state) {
  auto type = v.getType();
  unsigned width = type.getIntOrFloatBitWidth();
  auto zero = intConstant(b, loc, type, llvm::APInt(width, 0));
  auto i1 = b.getI1Type();
  Value ok = intConstant(b, loc, i1, llvm::APInt(1, 1));

  auto conjoin = [&](Value c) { ok = LLVM::AndOp::create(b, loc, ok, c); };

  if (state.kind == Kind::Zero)
    conjoin(LLVM::ICmpOp::create(b, loc, LLVM::ICmpPredicate::eq, v, zero));
  if (state.kind == Kind::NonZero)
    conjoin(LLVM::ICmpOp::create(b, loc, LLVM::ICmpPredicate::ne, v, zero));
  if (state.kind != Kind::Zero && state.lowestOne != -1) {
    unsigned lo = state.lpo();
    unsigned hi = std::min<unsigned>(state.hpo(width), width - 1);
    auto allowed = llvm::APInt::getBitsSet(width, lo, hi + 1);
    auto outside = intConstant(b, loc, type, ~allowed);
    Value stray = LLVM::AndOp::create(b, loc, v, outside);
    conjoin(LLVM::ICmpOp::create(b, loc, LLVM::ICmpPredicate::eq, stray, zero));
  }
  return ok;
}

static std::string describe(Value v, const IntReprState &state) {
  std::string text;
  llvm::raw_string_ostream os(text);
  Location loc = v.getLoc();
  if (auto arg = dyn_cast<BlockArgument>(v))
    if (!arg.getOwner()->empty())
      loc = arg.getOwner()->front().getLoc();
  // Prefer the source position (file:line:col) over the whole location tree.
  if (auto file = loc->findInstanceOf<FileLineColLoc>())
    os << file.getFilename().getValue() << ":" << file.getLine() << ":"
       << file.getColumn();
  else
    loc.print(os);
  if (auto func = v.getParentRegion()->getParentOfType<LLVM::LLVMFuncOp>())
    os << " in @" << func.getName();
  if (auto arg = dyn_cast<BlockArgument>(v))
    os << ": block argument #" << arg.getArgNumber();
  else
    os << ": " << v.getDefiningOp()->getName();
  os << " (i" << v.getType().getIntOrFloatBitWidth() << ") claimed "
     << name(state.kind);
  if (state.lowestOne != -1)
    os << ", set bits within [" << state.lowestOne << ", " << state.highestOne
       << "]";
  return text;
}

void instrument(ModuleOp module,
                llvm::function_ref<IntReprState(Value)> lookup) {
  auto *ctx = module.getContext();
  OpBuilder b(ctx);
  auto ptrType = LLVM::LLVMPointerType::get(ctx);
  auto i1 = b.getI1Type();

  // Gather first: the facts belong to the IR as analyzed.
  struct Site {
    Value value;
    IntReprState state;
  };
  std::vector<Site> sites;
  module.walk([&](LLVM::LLVMFuncOp func) {
    func.walk([&](Block *block) {
      for (auto arg : block->getArguments())
        if (arg.getType().isInteger())
          if (auto state = lookup(arg); worthChecking(state))
            sites.push_back({arg, state});
      for (auto &op : *block) {
        if (op.getNumResults() != 1 || op.hasTrait<OpTrait::IsTerminator>())
          continue;
        if (matchPattern(&op, m_Constant()))
          continue;
        auto result = op.getResult(0);
        if (!result.getType().isInteger())
          continue;
        if (auto state = lookup(result); worthChecking(state))
          sites.push_back({result, state});
      }
    });
  });

  b.setInsertionPointToEnd(module.getBody());
  if (!module.lookupSymbol(checkName)) {
    auto fnType = LLVM::LLVMFunctionType::get(LLVM::LLVMVoidType::get(ctx),
                                              {i1, ptrType});
    LLVM::LLVMFuncOp::create(b, module.getLoc(), checkName, fnType);
  }

  unsigned counter = 0;
  for (auto &site : sites) {
    auto text = describe(site.value, site.state);
    auto globalName = ("__zero_msg_" + llvm::Twine(counter++)).str();
    auto arrayType = LLVM::LLVMArrayType::get(b.getI8Type(), text.size() + 1);
    b.setInsertionPointToEnd(module.getBody());
    LLVM::GlobalOp::create(b, module.getLoc(), arrayType, /*isConstant=*/true,
                           LLVM::Linkage::Private, globalName,
                           b.getStringAttr(text + '\0'));

    Location loc = site.value.getLoc();
    if (auto arg = dyn_cast<BlockArgument>(site.value)) {
      auto *block = arg.getOwner();
      b.setInsertionPointToStart(block);
      if (!block->empty() && isa<LLVM::LandingpadOp>(block->front()))
        b.setInsertionPointAfter(&block->front());
    } else
      b.setInsertionPointAfter(site.value.getDefiningOp());
    auto ok = buildCondition(b, loc, site.value, site.state);
    auto msg = LLVM::AddressOfOp::create(b, loc, ptrType, globalName);
    LLVM::CallOp::create(b, loc, TypeRange{}, checkName, ValueRange{ok, msg});
  }
}

} // namespace zero
