//! Low-level C ABI declarations matching `c/mcu_c.h`.
//! Handwritten to avoid `@cImport` / `translate-c` dependencies in Zig 0.17+.

pub const Argb = u32;

pub const Vec3 = extern struct {
    a: f64,
    b: f64,
    c: f64,
};

pub const ViewingConditions = extern struct {
    adapting_luminance: f64,
    background_lstar: f64,
    surround: f64,
    discounting_illuminant: bool,
    background_y_to_white_point_y: f64,
    aw: f64,
    nbb: f64,
    ncb: f64,
    c: f64,
    n_c: f64,
    fl: f64,
    fl_root: f64,
    z: f64,
    white_point: [3]f64,
    rgb_d: [3]f64,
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
};

pub const Hct = extern struct {
    hue: f64,
    chroma: f64,
    tone: f64,
    argb: Argb,
};

pub const ColorCount = extern struct {
    color: Argb,
    count: u32,
};

pub const PixelCluster = extern struct {
    input_pixel: Argb,
    cluster_pixel: Argb,
};

pub const QuantizerResult = extern struct {
    color_to_count: ?[*]ColorCount,
    color_to_count_len: usize,
    input_to_cluster: ?[*]PixelCluster,
    input_to_cluster_len: usize,
};

pub const ArgbList = extern struct {
    items: ?[*]Argb,
    len: usize,
};

pub const HctList = extern struct {
    items: ?[*]Hct,
    len: usize,
};

pub const ScoreOptions = extern struct {
    desired: usize,
    fallback_color_argb: Argb,
    filter: bool,
};

pub const Variant = enum(c_int) {
    monochrome = 0,
    neutral = 1,
    tonal_spot = 2,
    vibrant = 3,
    expressive = 4,
    fidelity = 5,
    content = 6,
    rainbow = 7,
    fruit_salad = 8,
};

pub const SchemeColors = extern struct {
    primary_palette_key_color: Argb,
    secondary_palette_key_color: Argb,
    tertiary_palette_key_color: Argb,
    neutral_palette_key_color: Argb,
    neutral_variant_palette_key_color: Argb,
    background: Argb,
    on_background: Argb,
    surface: Argb,
    surface_dim: Argb,
    surface_bright: Argb,
    surface_container_lowest: Argb,
    surface_container_low: Argb,
    surface_container: Argb,
    surface_container_high: Argb,
    surface_container_highest: Argb,
    on_surface: Argb,
    surface_variant: Argb,
    on_surface_variant: Argb,
    inverse_surface: Argb,
    inverse_on_surface: Argb,
    outline: Argb,
    outline_variant: Argb,
    shadow: Argb,
    scrim: Argb,
    surface_tint: Argb,
    primary: Argb,
    on_primary: Argb,
    primary_container: Argb,
    on_primary_container: Argb,
    inverse_primary: Argb,
    secondary: Argb,
    on_secondary: Argb,
    secondary_container: Argb,
    on_secondary_container: Argb,
    tertiary: Argb,
    on_tertiary: Argb,
    tertiary_container: Argb,
    on_tertiary_container: Argb,
    error_color: Argb,
    on_error: Argb,
    error_container: Argb,
    on_error_container: Argb,
    primary_fixed: Argb,
    primary_fixed_dim: Argb,
    on_primary_fixed: Argb,
    on_primary_fixed_variant: Argb,
    secondary_fixed: Argb,
    secondary_fixed_dim: Argb,
    on_secondary_fixed: Argb,
    on_secondary_fixed_variant: Argb,
    tertiary_fixed: Argb,
    tertiary_fixed_dim: Argb,
    on_tertiary_fixed: Argb,
    on_tertiary_fixed_variant: Argb,
};

pub const TonalPalette = opaque {};
pub const DynamicScheme = opaque {};
pub const TemperatureCache = opaque {};

// Memory management
pub extern "c" fn mcu_free_quantizer_result(result: *QuantizerResult) void;
pub extern "c" fn mcu_free_argb_list(list: *ArgbList) void;
pub extern "c" fn mcu_free_hct_list(list: *HctList) void;

// Utils
pub extern "c" fn mcu_red_from_int(argb: Argb) c_int;
pub extern "c" fn mcu_green_from_int(argb: Argb) c_int;
pub extern "c" fn mcu_blue_from_int(argb: Argb) c_int;
pub extern "c" fn mcu_alpha_from_int(argb: Argb) c_int;
pub extern "c" fn mcu_argb_from_rgb(red: c_int, green: c_int, blue: c_int) Argb;
pub extern "c" fn mcu_argb_from_linrgb(linrgb: Vec3) Argb;
pub extern "c" fn mcu_is_opaque(argb: Argb) bool;
pub extern "c" fn mcu_sanitize_degrees_int(degrees: c_int) c_int;
pub extern "c" fn mcu_sanitize_degrees_double(degrees: f64) f64;
pub extern "c" fn mcu_diff_degrees(a: f64, b: f64) f64;
pub extern "c" fn mcu_rotation_direction(from: f64, to: f64) f64;
pub extern "c" fn mcu_lstar_from_argb(argb: Argb) f64;
pub extern "c" fn mcu_hex_from_argb(argb: Argb, buf: ?[*]u8, buf_len: usize) usize;
pub extern "c" fn mcu_linearized(rgb_component: c_int) f64;
pub extern "c" fn mcu_delinearized(rgb_component: f64) c_int;
pub extern "c" fn mcu_y_from_lstar(lstar: f64) f64;
pub extern "c" fn mcu_lstar_from_y(y: f64) f64;
pub extern "c" fn mcu_int_from_lstar(lstar: f64) Argb;
pub extern "c" fn mcu_signum(num: f64) c_int;
pub extern "c" fn mcu_lerp(start: f64, stop: f64, amount: f64) f64;

// Quantize
pub extern "c" fn mcu_quantize_celebi(pixels: ?[*]const Argb, len: usize, max_colors: u16) QuantizerResult;
pub extern "c" fn mcu_quantize_wu(pixels: ?[*]const Argb, len: usize, max_colors: u16) ArgbList;
pub extern "c" fn mcu_quantize_wsmeans(
    input_pixels: ?[*]const Argb,
    input_len: usize,
    starting_clusters: ?[*]const Argb,
    starting_len: usize,
    max_colors: u16,
) QuantizerResult;

// Score
pub extern "c" fn mcu_score_ranked_suggestions(
    entries: ?[*]const ColorCount,
    len: usize,
    options: ScoreOptions,
) ArgbList;

// ViewingConditions & CAM16
pub extern "c" fn mcu_viewing_conditions_default() ViewingConditions;
pub extern "c" fn mcu_viewing_conditions_create(
    white_point: *const [3]f64,
    adapting_luminance: f64,
    background_lstar: f64,
    surround: f64,
    discounting_illuminant: bool,
) ViewingConditions;
pub extern "c" fn mcu_viewing_conditions_default_with_background_lstar(background_lstar: f64) ViewingConditions;

pub extern "c" fn mcu_cam_from_int(argb: Argb) Cam;
pub extern "c" fn mcu_cam_from_int_and_viewing_conditions(argb: Argb, vc: ?*const ViewingConditions) Cam;
pub extern "c" fn mcu_int_from_hcl(hue: f64, chroma: f64, lstar: f64) Argb;
pub extern "c" fn mcu_int_from_cam(cam: Cam) Argb;
pub extern "c" fn mcu_cam_from_ucs_and_viewing_conditions(
    jstar: f64,
    astar: f64,
    bstar: f64,
    vc: ?*const ViewingConditions,
) Cam;
pub extern "c" fn mcu_cam_from_xyz_and_viewing_conditions(
    x: f64,
    y: f64,
    z: f64,
    vc: ?*const ViewingConditions,
) Cam;

// HCT & Solver
pub extern "c" fn mcu_hct_from_int(argb: Argb) Hct;
pub extern "c" fn mcu_hct_from(hue: f64, chroma: f64, tone: f64) Hct;
pub extern "c" fn mcu_hct_set_hue(hct: Hct, new_hue: f64) Hct;
pub extern "c" fn mcu_hct_set_chroma(hct: Hct, new_chroma: f64) Hct;
pub extern "c" fn mcu_hct_set_tone(hct: Hct, new_tone: f64) Hct;
pub extern "c" fn mcu_hct_solve_to_int(hue: f64, chroma: f64, lstar: f64) Argb;
pub extern "c" fn mcu_hct_solve_to_cam(hue: f64, chroma: f64, lstar: f64) Cam;

// TonalPalette & KeyColor
pub extern "c" fn mcu_palette_from_int(argb: Argb) *TonalPalette;
pub extern "c" fn mcu_palette_from_hct(hct: Hct) *TonalPalette;
pub extern "c" fn mcu_palette_from_hue_and_chroma(hue: f64, chroma: f64) *TonalPalette;
pub extern "c" fn mcu_palette_from_hue_chroma_and_key_color(hue: f64, chroma: f64, key_color: Hct) *TonalPalette;
pub extern "c" fn mcu_palette_destroy(palette: *TonalPalette) void;
pub extern "c" fn mcu_palette_get_tone(palette: *const TonalPalette, tone: f64) Argb;
pub extern "c" fn mcu_palette_get_hue(palette: *const TonalPalette) f64;
pub extern "c" fn mcu_palette_get_chroma(palette: *const TonalPalette) f64;
pub extern "c" fn mcu_palette_get_key_color(palette: *const TonalPalette) Hct;
pub extern "c" fn mcu_key_color_create(hue: f64, requested_chroma: f64) Hct;

// DynamicScheme & Variants
pub extern "c" fn mcu_scheme_create(
    source_color: Hct,
    variant: Variant,
    is_dark: bool,
    contrast_level: f64,
) *DynamicScheme;
pub extern "c" fn mcu_scheme_destroy(scheme: *DynamicScheme) void;
pub extern "c" fn mcu_scheme_source_color_argb(scheme: *const DynamicScheme) Argb;
pub extern "c" fn mcu_scheme_source_color_hct(scheme: *const DynamicScheme) Hct;
pub extern "c" fn mcu_scheme_variant(scheme: *const DynamicScheme) Variant;
pub extern "c" fn mcu_scheme_is_dark(scheme: *const DynamicScheme) bool;
pub extern "c" fn mcu_scheme_contrast_level(scheme: *const DynamicScheme) f64;
pub extern "c" fn mcu_scheme_get_colors(scheme: *const DynamicScheme) SchemeColors;
pub extern "c" fn mcu_scheme_primary_palette_tone(scheme: *const DynamicScheme, tone: f64) Argb;
pub extern "c" fn mcu_scheme_secondary_palette_tone(scheme: *const DynamicScheme, tone: f64) Argb;
pub extern "c" fn mcu_scheme_tertiary_palette_tone(scheme: *const DynamicScheme, tone: f64) Argb;
pub extern "c" fn mcu_scheme_neutral_palette_tone(scheme: *const DynamicScheme, tone: f64) Argb;
pub extern "c" fn mcu_scheme_neutral_variant_palette_tone(scheme: *const DynamicScheme, tone: f64) Argb;
pub extern "c" fn mcu_scheme_error_palette_tone(scheme: *const DynamicScheme, tone: f64) Argb;

// Blend
pub extern "c" fn mcu_blend_harmonize(design_color: Argb, key_color: Argb) Argb;
pub extern "c" fn mcu_blend_hct_hue(from: Argb, to: Argb, amount: f64) Argb;
pub extern "c" fn mcu_blend_cam16_ucs(from: Argb, to: Argb, amount: f64) Argb;

// Contrast
pub extern "c" fn mcu_contrast_ratio_of_tones(tone_a: f64, tone_b: f64) f64;
pub extern "c" fn mcu_contrast_lighter(tone: f64, ratio: f64) f64;
pub extern "c" fn mcu_contrast_darker(tone: f64, ratio: f64) f64;
pub extern "c" fn mcu_contrast_lighter_unsafe(tone: f64, ratio: f64) f64;
pub extern "c" fn mcu_contrast_darker_unsafe(tone: f64, ratio: f64) f64;

// Dislike
pub extern "c" fn mcu_dislike_is_disliked(hct: Hct) bool;
pub extern "c" fn mcu_dislike_fix_if_disliked(hct: Hct) Hct;

// Temperature
pub extern "c" fn mcu_temp_cache_create(input: Hct) *TemperatureCache;
pub extern "c" fn mcu_temp_cache_destroy(cache: *TemperatureCache) void;
pub extern "c" fn mcu_temp_cache_get_complement(cache: *TemperatureCache) Hct;
pub extern "c" fn mcu_temp_cache_get_analogous(cache: *TemperatureCache, count: c_int, divisions: c_int) HctList;
pub extern "c" fn mcu_temp_cache_get_relative_temperature(cache: *TemperatureCache, hct: Hct) f64;
pub extern "c" fn mcu_temp_raw_temperature(hct: Hct) f64;
