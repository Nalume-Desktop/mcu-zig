//! Idiomatic Zig bindings for Google's Material Color Utilities (MCU),
//! statically compiled from C++17 source with zero external system dependencies.

const std = @import("std");
pub const c = @import("c.zig");

/// Packed 32-bit ARGB color (`0xAARRGGBB`).
pub const Argb = u32;

pub const Vec3 = c.Vec3;
pub const ColorCount = c.ColorCount;
pub const PixelCluster = c.PixelCluster;
pub const Variant = c.Variant;
pub const SchemeColors = c.SchemeColors;

/// Owned list of ARGB colors allocated across the C++ FFI boundary.
/// Must be released with `deinit()`.
pub const ArgbList = struct {
    raw: c.ArgbList,

    pub fn slice(self: ArgbList) []const Argb {
        if (self.raw.items) |ptr| {
            return ptr[0..self.raw.len];
        }
        return &.{};
    }

    pub fn deinit(self: *ArgbList) void {
        c.mcu_free_argb_list(&self.raw);
    }
};

/// Owned list of HCT colors allocated across the C++ FFI boundary.
/// Must be released with `deinit()`.
pub const HctList = struct {
    raw: c.HctList,

    pub fn slice(self: HctList) []const Hct {
        if (self.raw.items) |ptr| {
            return @ptrCast(ptr[0..self.raw.len]);
        }
        return &.{};
    }

    pub fn deinit(self: *HctList) void {
        c.mcu_free_hct_list(&self.raw);
    }
};

/// Result of Celebi or WSMeans color quantization.
/// Must be released with `deinit()`.
pub const QuantizerResult = struct {
    raw: c.QuantizerResult,

    pub fn colorCounts(self: QuantizerResult) []const ColorCount {
        if (self.raw.color_to_count) |ptr| {
            return ptr[0..self.raw.color_to_count_len];
        }
        return &.{};
    }

    pub fn pixelClusters(self: QuantizerResult) []const PixelCluster {
        if (self.raw.input_to_cluster) |ptr| {
            return ptr[0..self.raw.input_to_cluster_len];
        }
        return &.{};
    }

    pub fn deinit(self: *QuantizerResult) void {
        c.mcu_free_quantizer_result(&self.raw);
    }
};

// ============================================================================
// Color & Pixel Utilities
// ============================================================================

pub const utils = struct {
    pub fn red(argb: Argb) u8 {
        return @intCast(c.mcu_red_from_int(argb));
    }

    pub fn green(argb: Argb) u8 {
        return @intCast(c.mcu_green_from_int(argb));
    }

    pub fn blue(argb: Argb) u8 {
        return @intCast(c.mcu_blue_from_int(argb));
    }

    pub fn alpha(argb: Argb) u8 {
        return @intCast(c.mcu_alpha_from_int(argb));
    }

    pub fn argbFromRgb(r: u8, g: u8, b: u8) Argb {
        return c.mcu_argb_from_rgb(r, g, b);
    }

    pub fn argbFromRgba(r: u8, g: u8, b: u8, a: u8) Argb {
        return (@as(Argb, a) << 24) | (@as(Argb, r) << 16) | (@as(Argb, g) << 8) | @as(Argb, b);
    }

    pub fn argbFromLinrgb(linrgb: Vec3) Argb {
        return c.mcu_argb_from_linrgb(linrgb);
    }

    pub fn isOpaque(argb: Argb) bool {
        return c.mcu_is_opaque(argb);
    }

    pub fn sanitizeDegreesInt(degrees: i32) i32 {
        return @intCast(c.mcu_sanitize_degrees_int(@intCast(degrees)));
    }

    pub fn sanitizeDegreesDouble(degrees: f64) f64 {
        return c.mcu_sanitize_degrees_double(degrees);
    }

    pub fn diffDegrees(a: f64, b: f64) f64 {
        return c.mcu_diff_degrees(a, b);
    }

    pub fn rotationDirection(from: f64, to: f64) f64 {
        return c.mcu_rotation_direction(from, to);
    }

    pub fn lstarFromArgb(argb: Argb) f64 {
        return c.mcu_lstar_from_argb(argb);
    }

    /// Formats `argb` as lowercase hex without `0x` prefix into `buf` (e.g. `"ff4285f4"`).
    /// Returns the written slice. `buf` should be at least 9 bytes.
    pub fn hexFromArgbBuf(argb: Argb, buf: []u8) []const u8 {
        const len = c.mcu_hex_from_argb(argb, buf.ptr, buf.len);
        const written = @min(len, if (buf.len > 0) buf.len - 1 else 0);
        return buf[0..written];
    }

    pub fn linearized(rgb_component: u8) f64 {
        return c.mcu_linearized(rgb_component);
    }

    pub fn delinearized(rgb_component: f64) u8 {
        return @intCast(c.mcu_delinearized(rgb_component));
    }

    pub fn yFromLstar(lstar: f64) f64 {
        return c.mcu_y_from_lstar(lstar);
    }

    pub fn lstarFromY(y: f64) f64 {
        return c.mcu_lstar_from_y(y);
    }

    pub fn intFromLstar(lstar: f64) Argb {
        return c.mcu_int_from_lstar(lstar);
    }

    pub fn signum(num: f64) i32 {
        return @intCast(c.mcu_signum(num));
    }

    pub fn lerp(start: f64, stop: f64, amount: f64) f64 {
        return c.mcu_lerp(start, stop, amount);
    }

    /// Converts packed RGBA8888 bytes (`[r, g, b, a, ...]`) into an allocated `[]Argb` slice.
    pub fn argbSliceFromRgba(allocator: std.mem.Allocator, rgba_bytes: []const u8) ![]Argb {
        const pixel_count = rgba_bytes.len / 4;
        const out = try allocator.alloc(Argb, pixel_count);
        for (0..pixel_count) |i| {
            const base = i * 4;
            out[i] = argbFromRgba(
                rgba_bytes[base],
                rgba_bytes[base + 1],
                rgba_bytes[base + 2],
                rgba_bytes[base + 3],
            );
        }
        return out;
    }

    /// Converts packed RGB888 bytes (`[r, g, b, ...]`) into an allocated opaque `[]Argb` slice.
    pub fn argbSliceFromRgb(allocator: std.mem.Allocator, rgb_bytes: []const u8) ![]Argb {
        const pixel_count = rgb_bytes.len / 3;
        const out = try allocator.alloc(Argb, pixel_count);
        for (0..pixel_count) |i| {
            const base = i * 3;
            out[i] = argbFromRgb(
                rgb_bytes[base],
                rgb_bytes[base + 1],
                rgb_bytes[base + 2],
            );
        }
        return out;
    }
};

// ============================================================================
// Quantization (Celebi / Wu / WSMeans)
// ============================================================================

pub const quantize = struct {
    /// Runs Material's standard Celebi quantizer (Wu + WSMeans).
    pub fn celebi(pixels: []const Argb, max_colors: u16) QuantizerResult {
        return .{
            .raw = c.mcu_quantize_celebi(
                if (pixels.len > 0) pixels.ptr else null,
                pixels.len,
                max_colors,
            ),
        };
    }

    /// Runs Xiaolin Wu's color quantizer.
    pub fn wu(pixels: []const Argb, max_colors: u16) ArgbList {
        return .{
            .raw = c.mcu_quantize_wu(
                if (pixels.len > 0) pixels.ptr else null,
                pixels.len,
                max_colors,
            ),
        };
    }

    /// Runs Weighted Squared-distance K-Means (WSMeans) quantizer.
    pub fn wsmeans(
        input_pixels: []const Argb,
        starting_clusters: []const Argb,
        max_colors: u16,
    ) QuantizerResult {
        return .{
            .raw = c.mcu_quantize_wsmeans(
                if (input_pixels.len > 0) input_pixels.ptr else null,
                input_pixels.len,
                if (starting_clusters.len > 0) starting_clusters.ptr else null,
                starting_clusters.len,
                max_colors,
            ),
        };
    }
};

// ============================================================================
// Scoring & End-to-End Source Color Extraction
// ============================================================================

pub const score = struct {
    pub const Options = struct {
        desired: usize = 4,
        fallback_color_argb: Argb = 0xff4285f4,
        filter: bool = true,
    };

    /// Ranks quantized color populations by suitability for a UI theme.
    pub fn rankedSuggestions(entries: []const ColorCount, options: Options) ArgbList {
        return .{
            .raw = c.mcu_score_ranked_suggestions(
                if (entries.len > 0) entries.ptr else null,
                entries.len,
                .{
                    .desired = options.desired,
                    .fallback_color_argb = options.fallback_color_argb,
                    .filter = options.filter,
                },
            ),
        };
    }
};

/// High-level helper: runs `quantize.celebi` followed by `score.rankedSuggestions`
/// directly on an ARGB pixel slice and returns the ranked seed colors.
pub fn extractSourceColors(
    pixels: []const Argb,
    max_colors: u16,
    options: score.Options,
) ArgbList {
    var quantized = quantize.celebi(pixels, max_colors);
    defer quantized.deinit();
    return score.rankedSuggestions(quantized.colorCounts(), options);
}

/// High-level helper: returns the single top-ranked seed color from an ARGB pixel slice.
pub fn extractBestColor(pixels: []const Argb, max_colors: u16) Argb {
    var ranked = extractSourceColors(pixels, max_colors, .{ .desired = 1 });
    defer ranked.deinit();
    const s = ranked.slice();
    return if (s.len > 0) s[0] else 0xff4285f4;
}

// ============================================================================
// ViewingConditions, CAM16 & HCT
// ============================================================================

pub const ViewingConditions = struct {
    raw: c.ViewingConditions,

    pub fn default() ViewingConditions {
        return .{ .raw = c.mcu_viewing_conditions_default() };
    }

    pub fn create(
        white_point: [3]f64,
        adapting_luminance: f64,
        background_lstar: f64,
        surround: f64,
        discounting_illuminant: bool,
    ) ViewingConditions {
        return .{
            .raw = c.mcu_viewing_conditions_create(
                &white_point,
                adapting_luminance,
                background_lstar,
                surround,
                discounting_illuminant,
            ),
        };
    }

    pub fn defaultWithBackgroundLstar(background_lstar: f64) ViewingConditions {
        return .{ .raw = c.mcu_viewing_conditions_default_with_background_lstar(background_lstar) };
    }
};

pub const Cam = extern struct {
    hue: f64,
    chroma: f64,
    j: f64,
    q: f64,
    m: f64,
    s: f64,
    jstar: f64,
    astar: f64,
    bstar: f64,

    pub fn fromInt(argb: Argb) Cam {
        return fromC(c.mcu_cam_from_int(argb));
    }

    pub fn fromIntWithViewingConditions(argb: Argb, vc: *const ViewingConditions) Cam {
        return fromC(c.mcu_cam_from_int_and_viewing_conditions(argb, &vc.raw));
    }

    pub fn fromUcs(jstar: f64, astar: f64, bstar: f64, vc: ?*const ViewingConditions) Cam {
        return fromC(c.mcu_cam_from_ucs_and_viewing_conditions(
            jstar,
            astar,
            bstar,
            if (vc) |v| &v.raw else null,
        ));
    }

    pub fn fromXyz(x: f64, y: f64, z: f64, vc: ?*const ViewingConditions) Cam {
        return fromC(c.mcu_cam_from_xyz_and_viewing_conditions(
            x,
            y,
            z,
            if (vc) |v| &v.raw else null,
        ));
    }

    pub fn intFromHcl(hue: f64, chroma: f64, lstar: f64) Argb {
        return c.mcu_int_from_hcl(hue, chroma, lstar);
    }

    pub fn toInt(self: Cam) Argb {
        return c.mcu_int_from_cam(self.toC());
    }

    fn fromC(raw: c.Cam) Cam {
        return .{
            .hue = raw.hue,
            .chroma = raw.chroma,
            .j = raw.j,
            .q = raw.q,
            .m = raw.m,
            .s = raw.s,
            .jstar = raw.jstar,
            .astar = raw.astar,
            .bstar = raw.bstar,
        };
    }

    fn toC(self: Cam) c.Cam {
        return .{
            .hue = self.hue,
            .chroma = self.chroma,
            .j = self.j,
            .q = self.q,
            .m = self.m,
            .s = self.s,
            .jstar = self.jstar,
            .astar = self.astar,
            .bstar = self.bstar,
        };
    }
};

pub const Hct = extern struct {
    hue: f64,
    chroma: f64,
    tone: f64,
    argb: Argb,

    pub fn fromInt(argb: Argb) Hct {
        return fromC(c.mcu_hct_from_int(argb));
    }

    pub fn from(hue: f64, chroma: f64, tone: f64) Hct {
        return fromC(c.mcu_hct_from(hue, chroma, tone));
    }

    pub fn toInt(self: Hct) Argb {
        return self.argb;
    }

    pub fn withHue(self: Hct, new_hue: f64) Hct {
        return fromC(c.mcu_hct_set_hue(self.toC(), new_hue));
    }

    pub fn withChroma(self: Hct, new_chroma: f64) Hct {
        return fromC(c.mcu_hct_set_chroma(self.toC(), new_chroma));
    }

    pub fn withTone(self: Hct, new_tone: f64) Hct {
        return fromC(c.mcu_hct_set_tone(self.toC(), new_tone));
    }

    pub fn solveToInt(hue: f64, chroma: f64, lstar: f64) Argb {
        return c.mcu_hct_solve_to_int(hue, chroma, lstar);
    }

    pub fn solveToCam(hue: f64, chroma: f64, lstar: f64) Cam {
        return Cam.fromC(c.mcu_hct_solve_to_cam(hue, chroma, lstar));
    }

    fn fromC(raw: c.Hct) Hct {
        return .{
            .hue = raw.hue,
            .chroma = raw.chroma,
            .tone = raw.tone,
            .argb = raw.argb,
        };
    }

    fn toC(self: Hct) c.Hct {
        return .{
            .hue = self.hue,
            .chroma = self.chroma,
            .tone = self.tone,
            .argb = self.argb,
        };
    }
};

// ============================================================================
// TonalPalette & KeyColor
// ============================================================================

pub const TonalPalette = struct {
    handle: *c.TonalPalette,

    pub fn fromInt(argb: Argb) TonalPalette {
        return .{ .handle = c.mcu_palette_from_int(argb) };
    }

    pub fn fromHct(hct: Hct) TonalPalette {
        return .{ .handle = c.mcu_palette_from_hct(hct.toC()) };
    }

    pub fn fromHueAndChroma(h: f64, ch: f64) TonalPalette {
        return .{ .handle = c.mcu_palette_from_hue_and_chroma(h, ch) };
    }

    pub fn fromHueChromaAndKeyColor(h: f64, ch: f64, key_color: Hct) TonalPalette {
        return .{ .handle = c.mcu_palette_from_hue_chroma_and_key_color(h, ch, key_color.toC()) };
    }

    pub fn deinit(self: *TonalPalette) void {
        c.mcu_palette_destroy(self.handle);
    }

    pub fn tone(self: TonalPalette, t: f64) Argb {
        return c.mcu_palette_get_tone(self.handle, t);
    }

    pub fn hue(self: TonalPalette) f64 {
        return c.mcu_palette_get_hue(self.handle);
    }

    pub fn chroma(self: TonalPalette) f64 {
        return c.mcu_palette_get_chroma(self.handle);
    }

    pub fn keyColor(self: TonalPalette) Hct {
        return Hct.fromC(c.mcu_palette_get_key_color(self.handle));
    }

    pub fn createKeyColor(h: f64, requested_chroma: f64) Hct {
        return Hct.fromC(c.mcu_key_color_create(h, requested_chroma));
    }
};

// ============================================================================
// DynamicScheme (All 9 Material 3 Scheme Variants & 54 Dynamic Color Tokens)
// ============================================================================

pub const DynamicScheme = struct {
    handle: *c.DynamicScheme,

    pub fn init(
        source_argb: Argb,
        scheme_variant: Variant,
        dark: bool,
        contrast_lvl: f64,
    ) DynamicScheme {
        return initFromHct(Hct.fromInt(source_argb), scheme_variant, dark, contrast_lvl);
    }

    pub fn initFromHct(
        source_hct: Hct,
        scheme_variant: Variant,
        dark: bool,
        contrast_lvl: f64,
    ) DynamicScheme {
        return .{
            .handle = c.mcu_scheme_create(source_hct.toC(), scheme_variant, dark, contrast_lvl),
        };
    }

    pub fn deinit(self: *DynamicScheme) void {
        c.mcu_scheme_destroy(self.handle);
    }

    pub fn sourceColorArgb(self: DynamicScheme) Argb {
        return c.mcu_scheme_source_color_argb(self.handle);
    }

    pub fn sourceColorHct(self: DynamicScheme) Hct {
        return Hct.fromC(c.mcu_scheme_source_color_hct(self.handle));
    }

    pub fn variant(self: DynamicScheme) Variant {
        return c.mcu_scheme_variant(self.handle);
    }

    pub fn isDark(self: DynamicScheme) bool {
        return c.mcu_scheme_is_dark(self.handle);
    }

    pub fn contrastLevel(self: DynamicScheme) f64 {
        return c.mcu_scheme_contrast_level(self.handle);
    }

    /// Evaluates and returns all 54 Material 3 dynamic color tokens at once.
    pub fn colors(self: DynamicScheme) SchemeColors {
        return c.mcu_scheme_get_colors(self.handle);
    }

    pub fn primaryPaletteTone(self: DynamicScheme, t: f64) Argb {
        return c.mcu_scheme_primary_palette_tone(self.handle, t);
    }

    pub fn secondaryPaletteTone(self: DynamicScheme, t: f64) Argb {
        return c.mcu_scheme_secondary_palette_tone(self.handle, t);
    }

    pub fn tertiaryPaletteTone(self: DynamicScheme, t: f64) Argb {
        return c.mcu_scheme_tertiary_palette_tone(self.handle, t);
    }

    pub fn neutralPaletteTone(self: DynamicScheme, t: f64) Argb {
        return c.mcu_scheme_neutral_palette_tone(self.handle, t);
    }

    pub fn neutralVariantPaletteTone(self: DynamicScheme, t: f64) Argb {
        return c.mcu_scheme_neutral_variant_palette_tone(self.handle, t);
    }

    pub fn errorPaletteTone(self: DynamicScheme, t: f64) Argb {
        return c.mcu_scheme_error_palette_tone(self.handle, t);
    }
};

// ============================================================================
// Blend, Contrast, Dislike, Temperature
// ============================================================================

pub const blend = struct {
    pub fn harmonize(design_color: Argb, key_color: Argb) Argb {
        return c.mcu_blend_harmonize(design_color, key_color);
    }

    pub fn hctHue(from: Argb, to: Argb, amount: f64) Argb {
        return c.mcu_blend_hct_hue(from, to, amount);
    }

    pub fn cam16Ucs(from: Argb, to: Argb, amount: f64) Argb {
        return c.mcu_blend_cam16_ucs(from, to, amount);
    }
};

pub const contrast = struct {
    pub fn ratioOfTones(tone_a: f64, tone_b: f64) f64 {
        return c.mcu_contrast_ratio_of_tones(tone_a, tone_b);
    }

    pub fn lighter(t: f64, ratio: f64) ?f64 {
        const res = c.mcu_contrast_lighter(t, ratio);
        return if (res < 0.0) null else res;
    }

    pub fn darker(t: f64, ratio: f64) ?f64 {
        const res = c.mcu_contrast_darker(t, ratio);
        return if (res < 0.0) null else res;
    }

    pub fn lighterUnsafe(t: f64, ratio: f64) f64 {
        return c.mcu_contrast_lighter_unsafe(t, ratio);
    }

    pub fn darkerUnsafe(t: f64, ratio: f64) f64 {
        return c.mcu_contrast_darker_unsafe(t, ratio);
    }
};

pub const dislike = struct {
    pub fn isDisliked(hct: Hct) bool {
        return c.mcu_dislike_is_disliked(hct.toC());
    }

    pub fn fixIfDisliked(hct: Hct) Hct {
        return Hct.fromC(c.mcu_dislike_fix_if_disliked(hct.toC()));
    }
};

pub const TemperatureCache = struct {
    handle: *c.TemperatureCache,

    pub fn init(input: Hct) TemperatureCache {
        return .{ .handle = c.mcu_temp_cache_create(input.toC()) };
    }

    pub fn deinit(self: *TemperatureCache) void {
        c.mcu_temp_cache_destroy(self.handle);
    }

    pub fn complement(self: *TemperatureCache) Hct {
        return Hct.fromC(c.mcu_temp_cache_get_complement(self.handle));
    }

    pub fn analogous(self: *TemperatureCache) HctList {
        return self.analogousCustom(5, 12);
    }

    pub fn analogousCustom(self: *TemperatureCache, count: i32, divisions: i32) HctList {
        return .{
            .raw = c.mcu_temp_cache_get_analogous(
                self.handle,
                @intCast(count),
                @intCast(divisions),
            ),
        };
    }

    pub fn relativeTemperature(self: *TemperatureCache, hct: Hct) f64 {
        return c.mcu_temp_cache_get_relative_temperature(self.handle, hct.toC());
    }

    pub fn rawTemperature(hct: Hct) f64 {
        return c.mcu_temp_raw_temperature(hct.toC());
    }
};

// ============================================================================
// Unit Tests
// ============================================================================

test "utils color channel & hex conversions" {
    const color = utils.argbFromRgb(0x89, 0xbc, 0xe1);
    try std.testing.expectEqual(@as(Argb, 0xff89bce1), color);
    try std.testing.expectEqual(@as(u8, 0xff), utils.alpha(color));
    try std.testing.expectEqual(@as(u8, 0x89), utils.red(color));
    try std.testing.expectEqual(@as(u8, 0xbc), utils.green(color));
    try std.testing.expectEqual(@as(u8, 0xe1), utils.blue(color));
    try std.testing.expect(utils.isOpaque(color));

    var buf: [16]u8 = undefined;
    const hex = utils.hexFromArgbBuf(color, &buf);
    try std.testing.expectEqualStrings("ff89bce1", hex);
}

test "utils pixel slice helpers with SafeAllocator" {
    var gpa: std.heap.SafeAllocator = .init(std.heap.page_allocator, .{});
    defer {
        const leaks = gpa.deinit();
        std.debug.assert(leaks == 0);
    }
    const allocator = gpa.allocator();

    const rgba = [_]u8{ 255, 0, 0, 255, 0, 255, 0, 128 };
    const argb_rgba = try utils.argbSliceFromRgba(allocator, &rgba);
    defer allocator.free(argb_rgba);
    try std.testing.expectEqualSlices(Argb, &.{ 0xffff0000, 0x8000ff00 }, argb_rgba);

    const rgb = [_]u8{ 0x42, 0x85, 0xf4 };
    const argb_rgb = try utils.argbSliceFromRgb(allocator, &rgb);
    defer allocator.free(argb_rgb);
    try std.testing.expectEqualSlices(Argb, &.{0xff4285f4}, argb_rgb);
}

test "quantize celebi, wu, wsmeans and score pipeline" {
    const red: Argb = 0xffff0000;
    const green: Argb = 0xff00ff00;
    const blue: Argb = 0xff0000ff;

    var pixels: [300]Argb = undefined;
    for (0..150) |i| pixels[i] = blue;
    for (150..250) |i| pixels[i] = red;
    for (250..300) |i| pixels[i] = green;

    var wu_res = quantize.wu(&pixels, 16);
    defer wu_res.deinit();
    try std.testing.expect(wu_res.slice().len >= 3);

    var celebi_res = quantize.celebi(&pixels, 16);
    defer celebi_res.deinit();
    try std.testing.expect(celebi_res.colorCounts().len >= 3);

    var wsmeans_res = quantize.wsmeans(&pixels, wu_res.slice(), 16);
    defer wsmeans_res.deinit();
    try std.testing.expect(wsmeans_res.colorCounts().len >= 3);

    var ranked = score.rankedSuggestions(celebi_res.colorCounts(), .{ .desired = 4 });
    defer ranked.deinit();
    try std.testing.expect(ranked.slice().len >= 1);

    const best = extractBestColor(&pixels, 16);
    try std.testing.expectEqual(ranked.slice()[0], best);
}

test "HCT, CAM16, and ViewingConditions" {
    const google_blue: Argb = 0xff4285f4;
    const hct = Hct.fromInt(google_blue);
    try std.testing.expectEqual(google_blue, hct.toInt());
    try std.testing.expect(hct.hue > 250.0 and hct.hue < 290.0);
    try std.testing.expect(hct.chroma > 50.0);
    try std.testing.expect(hct.tone > 50.0 and hct.tone < 65.0);

    const lighter_hct = hct.withTone(80.0);
    try std.testing.expect(@abs(lighter_hct.tone - 80.0) < 1.0);

    const vc = ViewingConditions.default();
    const cam = Cam.fromIntWithViewingConditions(google_blue, &vc);
    try std.testing.expect(@abs(cam.hue - hct.hue) < 1.0);
    try std.testing.expectEqual(google_blue, Hct.solveToInt(hct.hue, hct.chroma, hct.tone));
}

test "TonalPalette and DynamicScheme across all variants" {
    const seed: Argb = 0xff6750a4;
    var palette = TonalPalette.fromInt(seed);
    defer palette.deinit();
    try std.testing.expectEqual(@as(Argb, 0xffffffff), palette.tone(100.0));
    try std.testing.expectEqual(@as(Argb, 0xff000000), palette.tone(0.0));

    const variants = [_]Variant{
        .monochrome,
        .neutral,
        .tonal_spot,
        .vibrant,
        .expressive,
        .fidelity,
        .content,
        .rainbow,
        .fruit_salad,
    };

    for (variants) |v| {
        var light_scheme = DynamicScheme.init(seed, v, false, 0.0);
        defer light_scheme.deinit();
        try std.testing.expectEqual(v, light_scheme.variant());
        try std.testing.expect(!light_scheme.isDark());
        const lc = light_scheme.colors();
        try std.testing.expect(utils.isOpaque(lc.primary));
        try std.testing.expect(utils.isOpaque(lc.surface));

        var dark_scheme = DynamicScheme.init(seed, v, true, 0.0);
        defer dark_scheme.deinit();
        try std.testing.expect(dark_scheme.isDark());
        const dc = dark_scheme.colors();
        try std.testing.expect(lc.surface != dc.surface);
    }
}

test "blend, contrast, dislike, and temperature" {
    const red: Argb = 0xffff0000;
    const blue: Argb = 0xff0000ff;
    const harmonized = blend.harmonize(red, blue);
    try std.testing.expect(harmonized != red);
    try std.testing.expect(utils.isOpaque(blend.hctHue(red, blue, 0.5)));
    try std.testing.expect(utils.isOpaque(blend.cam16Ucs(red, blue, 0.5)));

    try std.testing.expect(@abs(contrast.ratioOfTones(0.0, 100.0) - 21.0) < 0.01);
    try std.testing.expect(contrast.lighter(40.0, 4.5) != null);
    try std.testing.expect(contrast.darker(60.0, 4.5) != null);
    try std.testing.expect(contrast.lighter(95.0, 4.5) == null);
    try std.testing.expectEqual(@as(f64, 100.0), contrast.lighterUnsafe(95.0, 4.5));

    // Bile yellow-green is universally disliked in MCU
    const bile = Hct.from(100.0, 50.0, 50.0);
    try std.testing.expect(dislike.isDisliked(bile));
    const fixed = dislike.fixIfDisliked(bile);
    try std.testing.expect(!dislike.isDisliked(fixed));

    var temp = TemperatureCache.init(Hct.fromInt(0xff4285f4));
    defer temp.deinit();
    const comp = temp.complement();
    try std.testing.expect(utils.isOpaque(comp.toInt()));
    var analogous = temp.analogous();
    defer analogous.deinit();
    try std.testing.expectEqual(@as(usize, 5), analogous.slice().len);
}
