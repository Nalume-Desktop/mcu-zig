#ifndef MCU_ZIG_SHIM_ABSL_CONTAINER_FLAT_HASH_SET_H_
#define MCU_ZIG_SHIM_ABSL_CONTAINER_FLAT_HASH_SET_H_

#include <functional>
#include <memory>
#include <unordered_set>

namespace absl {

template <typename Key,
          typename Hash = std::hash<Key>,
          typename KeyEqual = std::equal_to<Key>,
          typename Allocator = std::allocator<Key>>
using flat_hash_set = std::unordered_set<Key, Hash, KeyEqual, Allocator>;

}  // namespace absl

#endif  // MCU_ZIG_SHIM_ABSL_CONTAINER_FLAT_HASH_SET_H_
