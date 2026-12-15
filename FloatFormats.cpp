#include "FloatFormats.h"
#include "ZeroDomain.h"

namespace zero {

FloatFormat formats[8] = {{"i8", 8, 0}, {"i16", 16, 0}, {"i32", 32, 0}, {"i64", 64, 0}, {"f16", 11, 5}, {"f32", 24, 8}, {"f64", 53, 11}, {"F8E4M3", 3, 4}};

bool FloatFormat::can_represent(const IntReprState &state) const {
  if (state.kind == Kind::Bottom)
    return false;
  if (state.kind == Kind::Zero)
    return true;
  if (state.lowestOne == -1 || state.highestOne < state.lowestOne)
    return false;
  if (mantissaSize == 0 || exponentSize > 31)
    return false;

  if (exponentSize == 0)
    return static_cast<unsigned>(state.highestOne) < mantissaSize;

  auto span = static_cast<unsigned>(state.highestOne - state.lowestOne + 1);
  auto maxExponent = (1u << (exponentSize - 1)) - 1;
  return span <= mantissaSize &&
         static_cast<unsigned>(state.highestOne) <= maxExponent;
}

}
