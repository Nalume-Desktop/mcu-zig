# mcu-zig

Zig 0.17+ bindings for Google's [material-color-utilities](https://github.com/material-foundation/material-color-utilities) (MCU), statically compiled from C++17 source with zero external system dependencies.

## Features

- **Zero external system libraries**: Compiles MCU C++17 source + a thin C99 bridge directly via Zig's bundled Clang and `libc++` into a static library (`libmcu.a`).
- **Lightweight Abseil shim**: Replaces MCU's 3 Abseil usages (`flat_hash_map`, `flat_hash_set`, `StrCat(Hex(...))`) with standard C++17 headers—no `abseil-cpp` required.
- **No `@cImport` / `translate-c`**: Handwritten `extern "c"` bindings ready for Zig 0.17+.
- **Full Material Color Utilities coverage**:
  - `quantize`: `celebi`, `wu`, `wsmeans`
  - `score`: `rankedSuggestions`, plus convenience helpers `extractSourceColors` and `extractBestColor`
  - `utils`: ARGB/RGB/RGBA/LinRGB/L*/Y/Hex helpers and pixel buffer conversion (`argbSliceFromRgba`, `argbSliceFromRgb`)
  - `Hct`, `Cam`, `ViewingConditions`
  - `TonalPalette` & `KeyColor`
  - `DynamicScheme`: All 9 Material 3 variants (`monochrome`, `neutral`, `tonal_spot`, `vibrant`, `expressive`, `fidelity`, `content`, `rainbow`, `fruit_salad`) and all 54 semantic color tokens (`SchemeColors`)
  - `blend`, `contrast`, `dislike`, `TemperatureCache`

## Installation

Add `mcu-zig` to your `build.zig.zon`:

```sh
zig fetch --save git+https://github.com/<your-username>/mcu-zig
```

Then wire the `mcu` module in your `build.zig`:

```zig
const mcu_dep = b.dependency("mcu_zig", .{
    .target = target,
    .optimize = optimize,
});
exe.root_module.addImport("mcu", mcu_dep.module("mcu"));
```

## Quick Example

```zig
const std = @import("std");
const mcu = @import("mcu");

pub fn main() !void {
    // 1. Quantize + Score pixels to extract seed color(s)
    const pixels = [_]mcu.Argb{ 0xff4285f4, 0xff4285f4, 0xffea4335 };
    const seed = mcu.extractBestColor(&pixels, 128);

    // 2. Generate a Material 3 DynamicScheme
    var scheme = mcu.DynamicScheme.init(seed, .tonal_spot, false, 0.0);
    defer scheme.deinit();

    const colors = scheme.colors();
    var hex_buf: [16]u8 = undefined;
    std.debug.print("primary: #{s}\n", .{mcu.utils.hexFromArgbBuf(colors.primary, &hex_buf)});
}
```

## Build & Test

```sh
zig build test
zig build
```

Cross-compile example (fully static musl):

```sh
zig build -Dtarget=x86_64-linux-musl -Doptimize=ReleaseFast
```
