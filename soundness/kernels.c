/* Integer kernels that exercise every transfer function of zero-analysis.
   Each takes arbitrary inputs and avoids undefined behaviour, so any value is
   a legal test input. */
#include <stdint.h>

uint32_t k_masks(uint32_t x, uint32_t y) {
  uint32_t a = (x << 8) & 0xff;            /* zero */
  uint32_t b = (x | 0x10) & 0xf0;          /* nonzero, bits [4,7] */
  uint32_t c = (y & 0xff00) | (x & 0x0f);
  return a + b + (c ^ 0x3300);
}

uint64_t k_widen(uint16_t t, uint8_t u, int16_t s) {
  uint64_t a = (uint64_t)t << 32;          /* bits [32,47] */
  uint64_t b = (uint64_t)u << 4;
  int64_t c = (int64_t)s;                  /* sext */
  uint64_t d = a + b;
  return d * 3 + (uint64_t)c + (d >> 7);
}

uint32_t k_arith(uint32_t x, uint32_t y) {
  uint32_t ex = x << 3, ey = (y | 1) << 2;   /* multiples of 8 and 4 */
  uint32_t s = ex + ey, d = ex - ey, m = ex * ey;
  uint32_t lo = (x & 0xfff), hi = (y & 0xfff);
  uint32_t p = lo * hi;                    /* < 2^24 */
  return s ^ d ^ m ^ p ^ (lo + hi) ^ (lo - hi);
}

uint32_t k_div(uint32_t x, uint32_t y) {
  uint32_t a = (x | 0x100) & 0xff00;
  uint32_t q1 = a / 16, q2 = a / ((y & 7) | 1), q3 = a / 0x10000;
  uint32_t r1 = a % 64, r2 = x % ((y & 0xff) | 1), r3 = (x & 0x3f) % 0x80;
  return q1 + q2 + q3 + r1 + r2 + r3;
}

int32_t k_sdiv(int32_t x, int32_t y) {
  int32_t a = x & 0x7ff0, b = (y & 0x3f) | 1;
  int32_t c = (x | 0x40) & 0x7fc0;
  int32_t q1 = a / b, q2 = a / 16, q3 = c / 3, q4 = (a & 0xf) / 32;
  int32_t r1 = a % b, r2 = a % 16, r3 = c % 7, r4 = (a & 0xf0) % 512;
  return q1 + q2 + q3 + q4 + r1 + r2 + r3 + r4;
}

int32_t k_shift(int32_t x, uint32_t y) {
  int32_t a = (x & 0x7ff0) >> 4;           /* ashr of nonnegative */
  int32_t b = x >> 3;                      /* ashr of anything */
  uint32_t c = ((y | 0x80) & 0xff0) >> 6;
  uint32_t d = (y & 0xf) >> 4;             /* zero */
  return a + b + (int32_t)(c + d);
}

uint8_t k_trunc(uint32_t x, uint64_t y) {
  uint8_t a = (uint8_t)(x << 8);           /* zero */
  uint8_t b = (uint8_t)((x | 2) & 0x3e);
  uint16_t c = (uint16_t)(y >> 40);
  return a + b + (uint8_t)c;
}

uint32_t k_phi(int c, uint32_t x, uint32_t y, uint32_t n) {
  uint32_t r;
  if (c > 0) r = x | 1;
  else if (c < 0) r = (y | 4) << 3;
  else r = 0x100;
  uint32_t acc = r;
  for (uint32_t i = 0; i < (n & 15); i++)
    acc = (acc << 1) | (x & 1) | 2;
  return r + acc + (r == 0) + (acc != 0);
}

uint32_t k_select(uint32_t x, uint32_t y) {
  uint32_t a = x > y ? (x | 8) : (y & 0xf0) | 0x10;
  uint32_t b = (x & 1) ? (x << 4) : (y << 6);
  return a + b + ((a & 0x7) == 0);
}

uint64_t k_mix(uint64_t x, uint64_t y) {
  uint64_t h = x;
  for (int i = 0; i < 4; i++) {
    h ^= (h >> 13) | (y << 7);
    h *= 0x9E3779B97F4A7C15ull;
    h += ((h & 0xff) << 24) | 0x100;
  }
  return h;
}
