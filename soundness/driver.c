/* Runs every kernel on many pseudo-random inputs: driver N [seed]. */
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

uint32_t k_masks(uint32_t, uint32_t);
uint64_t k_widen(uint16_t, uint8_t, int16_t);
uint32_t k_arith(uint32_t, uint32_t);
uint32_t k_div(uint32_t, uint32_t);
int32_t k_sdiv(int32_t, int32_t);
int32_t k_shift(int32_t, uint32_t);
uint8_t k_trunc(uint32_t, uint64_t);
uint32_t k_phi(int, uint32_t, uint32_t, uint32_t);
uint32_t k_select(uint32_t, uint32_t);
uint64_t k_mix(uint64_t, uint64_t);

static uint64_t state;
static uint64_t next(void) {
  state ^= state << 13; state ^= state >> 7; state ^= state << 17;
  /* mix in edge cases: 0, all ones, single bits, small numbers */
  switch (state % 16) {
  case 0: return 0;
  case 1: return ~0ull;
  case 2: return 1ull << (state >> 58);
  case 3: return state % 17;
  default: return state * 0x2545F4914F6CDD1Dull;
  }
}

int main(int argc, char **argv) {
  long n = argc > 1 ? atol(argv[1]) : 1000000;
  state = argc > 2 ? strtoull(argv[2], 0, 0) : 88172645463325252ull;
  uint64_t sink = 0;
  for (long i = 0; i < n; i++) {
    uint64_t a = next(), b = next(), c = next(), d = next();
    sink += k_masks(a, b) + k_widen(a, b, c) + k_arith(a, b) + k_div(a, b);
    sink += k_sdiv(a, b) + k_shift(a, b) + k_trunc(a, b) + k_select(a, b);
    sink += k_phi((int)c, a, b, d) + k_mix(a, b);
  }
  printf("ok %llu\n", (unsigned long long)sink);
  return 0;
}
