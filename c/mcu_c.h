#ifndef MCU_ZIG_C_API_H_
#define MCU_ZIG_C_API_H_

#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

typedef uint32_t mcu_argb_t;

typedef struct mcu_vec3 {
  double a;
  double b;
  double c;
} mcu_vec3_t;

typedef struct mcu_viewing_conditions {
  double adapting_luminance;
  double background_lstar;
  double surround;
  bool discounting_illuminant;
  double background_y_to_white_point_y;
  double aw;
  double nbb;
  double ncb;
  double c;
  double n_c;
  double fl;
  double fl_root;
  double z;
  double white_point[3];
  double rgb_d[3];
} mcu_viewing_conditions_t;

typedef struct mcu_cam {
  double hue;
  double chroma;
  double j;
  double q;
  double m;
  double s;
  double jstar;
  double astar;
  double bstar;
} mcu_cam_t;

typedef struct mcu_hct {
  double hue;
  double chroma;
  double tone;
  mcu_argb_t argb;
} mcu_hct_t;

typedef struct mcu_color_count {
  mcu_argb_t color;
  uint32_t count;
} mcu_color_count_t;

typedef struct mcu_pixel_cluster {
  mcu_argb_t input_pixel;
  mcu_argb_t cluster_pixel;
} mcu_pixel_cluster_t;

typedef struct mcu_quantizer_result {
  mcu_color_count_t* color_to_count;
  size_t color_to_count_len;
  mcu_pixel_cluster_t* input_to_cluster;
  size_t input_to_cluster_len;
} mcu_quantizer_result_t;

typedef struct mcu_argb_list {
  mcu_argb_t* items;
  size_t len;
} mcu_argb_list_t;

typedef struct mcu_hct_list {
  mcu_hct_t* items;
  size_t len;
} mcu_hct_list_t;

typedef struct mcu_score_options {
  size_t desired;
  mcu_argb_t fallback_color_argb;
  bool filter;
} mcu_score_options_t;

typedef enum mcu_variant {
  MCU_VARIANT_MONOCHROME = 0,
  MCU_VARIANT_NEUTRAL = 1,
  MCU_VARIANT_TONAL_SPOT = 2,
  MCU_VARIANT_VIBRANT = 3,
  MCU_VARIANT_EXPRESSIVE = 4,
  MCU_VARIANT_FIDELITY = 5,
  MCU_VARIANT_CONTENT = 6,
  MCU_VARIANT_RAINBOW = 7,
  MCU_VARIANT_FRUIT_SALAD = 8,
} mcu_variant_t;

typedef struct mcu_scheme_colors {
  mcu_argb_t primary_palette_key_color;
  mcu_argb_t secondary_palette_key_color;
  mcu_argb_t tertiary_palette_key_color;
  mcu_argb_t neutral_palette_key_color;
  mcu_argb_t neutral_variant_palette_key_color;
  mcu_argb_t background;
  mcu_argb_t on_background;
  mcu_argb_t surface;
  mcu_argb_t surface_dim;
  mcu_argb_t surface_bright;
  mcu_argb_t surface_container_lowest;
  mcu_argb_t surface_container_low;
  mcu_argb_t surface_container;
  mcu_argb_t surface_container_high;
  mcu_argb_t surface_container_highest;
  mcu_argb_t on_surface;
  mcu_argb_t surface_variant;
  mcu_argb_t on_surface_variant;
  mcu_argb_t inverse_surface;
  mcu_argb_t inverse_on_surface;
  mcu_argb_t outline;
  mcu_argb_t outline_variant;
  mcu_argb_t shadow;
  mcu_argb_t scrim;
  mcu_argb_t surface_tint;
  mcu_argb_t primary;
  mcu_argb_t on_primary;
  mcu_argb_t primary_container;
  mcu_argb_t on_primary_container;
  mcu_argb_t inverse_primary;
  mcu_argb_t secondary;
  mcu_argb_t on_secondary;
  mcu_argb_t secondary_container;
  mcu_argb_t on_secondary_container;
  mcu_argb_t tertiary;
  mcu_argb_t on_tertiary;
  mcu_argb_t tertiary_container;
  mcu_argb_t on_tertiary_container;
  mcu_argb_t error;
  mcu_argb_t on_error;
  mcu_argb_t error_container;
  mcu_argb_t on_error_container;
  mcu_argb_t primary_fixed;
  mcu_argb_t primary_fixed_dim;
  mcu_argb_t on_primary_fixed;
  mcu_argb_t on_primary_fixed_variant;
  mcu_argb_t secondary_fixed;
  mcu_argb_t secondary_fixed_dim;
  mcu_argb_t on_secondary_fixed;
  mcu_argb_t on_secondary_fixed_variant;
  mcu_argb_t tertiary_fixed;
  mcu_argb_t tertiary_fixed_dim;
  mcu_argb_t on_tertiary_fixed;
  mcu_argb_t on_tertiary_fixed_variant;
} mcu_scheme_colors_t;

typedef struct mcu_tonal_palette mcu_tonal_palette_t;
typedef struct mcu_dynamic_scheme mcu_dynamic_scheme_t;
typedef struct mcu_temperature_cache mcu_temperature_cache_t;

/* Memory management for returned lists */
void mcu_free_quantizer_result(mcu_quantizer_result_t* result);
void mcu_free_argb_list(mcu_argb_list_t* list);
void mcu_free_hct_list(mcu_hct_list_t* list);

/* Utils */
int mcu_red_from_int(mcu_argb_t argb);
int mcu_green_from_int(mcu_argb_t argb);
int mcu_blue_from_int(mcu_argb_t argb);
int mcu_alpha_from_int(mcu_argb_t argb);
mcu_argb_t mcu_argb_from_rgb(int red, int green, int blue);
mcu_argb_t mcu_argb_from_linrgb(mcu_vec3_t linrgb);
bool mcu_is_opaque(mcu_argb_t argb);
int mcu_sanitize_degrees_int(int degrees);
double mcu_sanitize_degrees_double(double degrees);
double mcu_diff_degrees(double a, double b);
double mcu_rotation_direction(double from, double to);
double mcu_lstar_from_argb(mcu_argb_t argb);
size_t mcu_hex_from_argb(mcu_argb_t argb, char* buf, size_t buf_len);
double mcu_linearized(int rgb_component);
int mcu_delinearized(double rgb_component);
double mcu_y_from_lstar(double lstar);
double mcu_lstar_from_y(double y);
mcu_argb_t mcu_int_from_lstar(double lstar);
int mcu_signum(double num);
double mcu_lerp(double start, double stop, double amount);

/* Quantize */
mcu_quantizer_result_t mcu_quantize_celebi(const mcu_argb_t* pixels,
                                           size_t len,
                                           uint16_t max_colors);
mcu_argb_list_t mcu_quantize_wu(const mcu_argb_t* pixels,
                                size_t len,
                                uint16_t max_colors);
mcu_quantizer_result_t mcu_quantize_wsmeans(const mcu_argb_t* input_pixels,
                                            size_t input_len,
                                            const mcu_argb_t* starting_clusters,
                                            size_t starting_len,
                                            uint16_t max_colors);

/* Score */
mcu_argb_list_t mcu_score_ranked_suggestions(const mcu_color_count_t* entries,
                                             size_t len,
                                             mcu_score_options_t options);

/* ViewingConditions & CAM16 */
mcu_viewing_conditions_t mcu_viewing_conditions_default(void);
mcu_viewing_conditions_t mcu_viewing_conditions_create(
    const double white_point[3],
    double adapting_luminance,
    double background_lstar,
    double surround,
    bool discounting_illuminant);
mcu_viewing_conditions_t mcu_viewing_conditions_default_with_background_lstar(
    double background_lstar);

mcu_cam_t mcu_cam_from_int(mcu_argb_t argb);
mcu_cam_t mcu_cam_from_int_and_viewing_conditions(
    mcu_argb_t argb,
    const mcu_viewing_conditions_t* vc);
mcu_argb_t mcu_int_from_hcl(double hue, double chroma, double lstar);
mcu_argb_t mcu_int_from_cam(mcu_cam_t cam);
mcu_cam_t mcu_cam_from_ucs_and_viewing_conditions(
    double jstar,
    double astar,
    double bstar,
    const mcu_viewing_conditions_t* vc);
mcu_cam_t mcu_cam_from_xyz_and_viewing_conditions(
    double x,
    double y,
    double z,
    const mcu_viewing_conditions_t* vc);

/* HCT & Solver */
mcu_hct_t mcu_hct_from_int(mcu_argb_t argb);
mcu_hct_t mcu_hct_from(double hue, double chroma, double tone);
mcu_hct_t mcu_hct_set_hue(mcu_hct_t hct, double new_hue);
mcu_hct_t mcu_hct_set_chroma(mcu_hct_t hct, double new_chroma);
mcu_hct_t mcu_hct_set_tone(mcu_hct_t hct, double new_tone);
mcu_argb_t mcu_hct_solve_to_int(double hue, double chroma, double lstar);
mcu_cam_t mcu_hct_solve_to_cam(double hue, double chroma, double lstar);

/* TonalPalette & KeyColor */
mcu_tonal_palette_t* mcu_palette_from_int(mcu_argb_t argb);
mcu_tonal_palette_t* mcu_palette_from_hct(mcu_hct_t hct);
mcu_tonal_palette_t* mcu_palette_from_hue_and_chroma(double hue, double chroma);
mcu_tonal_palette_t* mcu_palette_from_hue_chroma_and_key_color(
    double hue,
    double chroma,
    mcu_hct_t key_color);
void mcu_palette_destroy(mcu_tonal_palette_t* palette);
mcu_argb_t mcu_palette_get_tone(const mcu_tonal_palette_t* palette, double tone);
double mcu_palette_get_hue(const mcu_tonal_palette_t* palette);
double mcu_palette_get_chroma(const mcu_tonal_palette_t* palette);
mcu_hct_t mcu_palette_get_key_color(const mcu_tonal_palette_t* palette);
mcu_hct_t mcu_key_color_create(double hue, double requested_chroma);

/* DynamicScheme & Variants */
mcu_dynamic_scheme_t* mcu_scheme_create(mcu_hct_t source_color,
                                        mcu_variant_t variant,
                                        bool is_dark,
                                        double contrast_level);
void mcu_scheme_destroy(mcu_dynamic_scheme_t* scheme);
mcu_argb_t mcu_scheme_source_color_argb(const mcu_dynamic_scheme_t* scheme);
mcu_hct_t mcu_scheme_source_color_hct(const mcu_dynamic_scheme_t* scheme);
mcu_variant_t mcu_scheme_variant(const mcu_dynamic_scheme_t* scheme);
bool mcu_scheme_is_dark(const mcu_dynamic_scheme_t* scheme);
double mcu_scheme_contrast_level(const mcu_dynamic_scheme_t* scheme);
mcu_scheme_colors_t mcu_scheme_get_colors(const mcu_dynamic_scheme_t* scheme);
mcu_argb_t mcu_scheme_primary_palette_tone(const mcu_dynamic_scheme_t* scheme, double tone);
mcu_argb_t mcu_scheme_secondary_palette_tone(const mcu_dynamic_scheme_t* scheme, double tone);
mcu_argb_t mcu_scheme_tertiary_palette_tone(const mcu_dynamic_scheme_t* scheme, double tone);
mcu_argb_t mcu_scheme_neutral_palette_tone(const mcu_dynamic_scheme_t* scheme, double tone);
mcu_argb_t mcu_scheme_neutral_variant_palette_tone(const mcu_dynamic_scheme_t* scheme, double tone);
mcu_argb_t mcu_scheme_error_palette_tone(const mcu_dynamic_scheme_t* scheme, double tone);

/* Blend */
mcu_argb_t mcu_blend_harmonize(mcu_argb_t design_color, mcu_argb_t key_color);
mcu_argb_t mcu_blend_hct_hue(mcu_argb_t from, mcu_argb_t to, double amount);
mcu_argb_t mcu_blend_cam16_ucs(mcu_argb_t from, mcu_argb_t to, double amount);

/* Contrast */
double mcu_contrast_ratio_of_tones(double tone_a, double tone_b);
double mcu_contrast_lighter(double tone, double ratio);
double mcu_contrast_darker(double tone, double ratio);
double mcu_contrast_lighter_unsafe(double tone, double ratio);
double mcu_contrast_darker_unsafe(double tone, double ratio);

/* Dislike */
bool mcu_dislike_is_disliked(mcu_hct_t hct);
mcu_hct_t mcu_dislike_fix_if_disliked(mcu_hct_t hct);

/* Temperature */
mcu_temperature_cache_t* mcu_temp_cache_create(mcu_hct_t input);
void mcu_temp_cache_destroy(mcu_temperature_cache_t* cache);
mcu_hct_t mcu_temp_cache_get_complement(mcu_temperature_cache_t* cache);
mcu_hct_list_t mcu_temp_cache_get_analogous(mcu_temperature_cache_t* cache,
                                            int count,
                                            int divisions);
double mcu_temp_cache_get_relative_temperature(mcu_temperature_cache_t* cache,
                                               mcu_hct_t hct);
double mcu_temp_raw_temperature(mcu_hct_t hct);

#ifdef __cplusplus
}
#endif

#endif  // MCU_ZIG_C_API_H_
