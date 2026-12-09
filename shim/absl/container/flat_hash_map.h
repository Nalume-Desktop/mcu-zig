#ifndef MCU_ZIG_SHIM_ABSL_CONTAINER_FLAT_HASH_MAP_H_
#define MCU_ZIG_SHIM_ABSL_CONTAINER_FLAT_HASH_MAP_H_

#include <functional>
#include <memory>
#include <unordered_map>
#include <utility>

namespace absl {

template <typename Key,
          typename T,
          typename Hash = std::hash<Key>,
          typename KeyEqual = std::equal_to<Key>,
          typename Allocator = std::allocator<std::pair<const Key, T>>>
using flat_hash_map = std::unordered_map<Key, T, Hash, KeyEqual, Allocator>;

}  // namespace absl

#endif  // MCU_ZIG_SHIM_ABSL_CONTAINER_FLAT_HASH_MAP_H_
