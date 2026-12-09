#ifndef MCU_ZIG_SHIM_ABSL_STRINGS_STR_CAT_H_
#define MCU_ZIG_SHIM_ABSL_STRINGS_STR_CAT_H_

#include <cinttypes>
#include <cstdint>
#include <cstdio>
#include <string>

namespace absl {

struct Hex {
  uint64_t value;
  explicit Hex(uint32_t v) : value(v) {}
  explicit Hex(uint64_t v) : value(v) {}
  explicit Hex(int32_t v) : value(static_cast<uint32_t>(v)) {}
};

inline std::string StrCat(Hex hex) {
  char buf[32];
  int len = std::snprintf(buf, sizeof(buf), "%" PRIx64, hex.value);
  if (len <= 0) return {};
  return std::string(buf, static_cast<size_t>(len));
}

}  // namespace absl

#endif  // MCU_ZIG_SHIM_ABSL_STRINGS_STR_CAT_H_
