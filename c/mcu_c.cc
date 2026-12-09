#include "mcu_c.h"

#include <cstdlib>
#include <cstring>
#include <map>
#include <memory>
#include <vector>

#include "cpp/blend/blend.h"
#include "cpp/cam/cam.h"
#include "cpp/cam/hct.h"
#include "cpp/cam/hct_solver.h"
#include "cpp/cam/viewing_conditions.h"
#include "cpp/contrast/contrast.h"
#include "cpp/dislike/dislike.h"
#include "cpp/dynamiccolor/dynamic_scheme.h"
#include "cpp/dynamiccolor/variant.h"
#include "cpp/palettes/tones.h"
#include "cpp/quantize/celebi.h"
#include "cpp/quantize/wsmeans.h"
#include "cpp/quantize/wu.h"
#include "cpp/scheme/scheme_content.h"
#include "cpp/scheme/scheme_expressive.h"
#include "cpp/scheme/scheme_fidelity.h"
#include "cpp/scheme/scheme_fruit_salad.h"
#include "cpp/scheme/scheme_monochrome.h"
#include "cpp/scheme/scheme_neutral.h"
#include "cpp/scheme/scheme_rainbow.h"
#include "cpp/scheme/scheme_tonal_spot.h"
#include "cpp/scheme/scheme_vibrant.h"
#include "cpp/score/score.h"
#include "cpp/temperature/temperature_cache.h"
#include "cpp/utils/utils.h"

namespace mcu = material_color_utilities;

namespace {

mcu_hct_t ToCHct(const mcu::Hct& hct) {
  return mcu_hct_t{
      hct.get_hue(),
      hct.get_chroma(),
      hct.get_tone(),
      hct.ToInt(),
  };
}

mcu::Hct FromCHct(mcu_hct_t hct) {
  return mcu::Hct(hct.argb);
}

mcu_cam_t ToCCam(const mcu::Cam& cam) {
  return mcu_cam_t{
      cam.hue,
      cam.chroma,
      cam.j,
      cam.q,
      cam.m,
      cam.s,
      cam.jstar,
      cam.astar,
      cam.bstar,
  };
}

mcu::Cam FromCCam(mcu_cam_t cam) {
  mcu::Cam out;
  out.hue = cam.hue;
  out.chroma = cam.chroma;
  out.j = cam.j;
  out.q = cam.q;
  out.m = cam.m;
  out.s = cam.s;
  out.jstar = cam.jstar;
  out.astar = cam.astar;
  out.bstar = cam.bstar;
  return out;
}

mcu_viewing_conditions_t ToCViewingConditions(const mcu::ViewingConditions& vc) {
  mcu_viewing_conditions_t out{};
  out.adapting_luminance = vc.adapting_luminance;
  out.background_lstar = vc.background_lstar;
  out.surround = vc.surround;
  out.discounting_illuminant = vc.discounting_illuminant;
  out.background_y_to_white_point_y = vc.background_y_to_white_point_y;
  out.aw = vc.aw;
  out.nbb = vc.nbb;
  out.ncb = vc.ncb;
  out.c = vc.c;
  out.n_c = vc.n_c;
  out.fl = vc.fl;
  out.fl_root = vc.fl_root;
  out.z = vc.z;
  std::memcpy(out.white_point, vc.white_point, sizeof(out.white_point));
  std::memcpy(out.rgb_d, vc.rgb_d, sizeof(out.rgb_d));
  return out;
}

mcu::ViewingConditions FromCViewingConditions(const mcu_viewing_conditions_t& vc) {
  mcu::ViewingConditions out{};
  out.adapting_luminance = vc.adapting_luminance;
  out.background_lstar = vc.background_lstar;
  out.surround = vc.surround;
  out.discounting_illuminant = vc.discounting_illuminant;
  out.background_y_to_white_point_y = vc.background_y_to_white_point_y;
  out.aw = vc.aw;
  out.nbb = vc.nbb;
  out.ncb = vc.ncb;
  out.c = vc.c;
  out.n_c = vc.n_c;
  out.fl = vc.fl;
  out.fl_root = vc.fl_root;
  out.z = vc.z;
  std::memcpy(out.white_point, vc.white_point, sizeof(out.white_point));
  std::memcpy(out.rgb_d, vc.rgb_d, sizeof(out.rgb_d));
  return out;
}

mcu_quantizer_result_t ToCQuantizerResult(const mcu::QuantizerResult& res) {
  mcu_quantizer_result_t out{nullptr, 0, nullptr, 0};

  if (!res.color_to_count.empty()) {
    size_t n = res.color_to_count.size();
    auto* arr = static_cast<mcu_color_count_t*>(
        std::malloc(n * sizeof(mcu_color_count_t)));
    if (arr != nullptr) {
      size_t i = 0;
      for (const auto& kv : res.color_to_count) {
        arr[i++] = mcu_color_count_t{kv.first, kv.second};
      }
      out.color_to_count = arr;
      out.color_to_count_len = n;
    }
  }

  if (!res.input_pixel_to_cluster_pixel.empty()) {
    size_t n = res.input_pixel_to_cluster_pixel.size();
    auto* arr = static_cast<mcu_pixel_cluster_t*>(
        std::malloc(n * sizeof(mcu_pixel_cluster_t)));
    if (arr != nullptr) {
      size_t i = 0;
      for (const auto& kv : res.input_pixel_to_cluster_pixel) {
        arr[i++] = mcu_pixel_cluster_t{kv.first, kv.second};
      }
      out.input_to_cluster = arr;
      out.input_to_cluster_len = n;
    }
  }

  return out;
}

mcu_argb_list_t ToCArgbList(const std::vector<mcu::Argb>& vec) {
  mcu_argb_list_t out{nullptr, 0};
  if (vec.empty()) return out;
  auto* arr = static_cast<mcu_argb_t*>(std::malloc(vec.size() * sizeof(mcu_argb_t)));
  if (arr == nullptr) return out;
  std::memcpy(arr, vec.data(), vec.size() * sizeof(mcu_argb_t));
  out.items = arr;
  out.len = vec.size();
  return out;
}

mcu_variant_t ToCVariant(mcu::Variant v) {
  switch (v) {
    case mcu::Variant::kMonochrome: return MCU_VARIANT_MONOCHROME;
    case mcu::Variant::kNeutral: return MCU_VARIANT_NEUTRAL;
    case mcu::Variant::kTonalSpot: return MCU_VARIANT_TONAL_SPOT;
    case mcu::Variant::kVibrant: return MCU_VARIANT_VIBRANT;
    case mcu::Variant::kExpressive: return MCU_VARIANT_EXPRESSIVE;
    case mcu::Variant::kFidelity: return MCU_VARIANT_FIDELITY;
    case mcu::Variant::kContent: return MCU_VARIANT_CONTENT;
    case mcu::Variant::kRainbow: return MCU_VARIANT_RAINBOW;
    case mcu::Variant::kFruitSalad: return MCU_VARIANT_FRUIT_SALAD;
  }
  return MCU_VARIANT_TONAL_SPOT;
}

}  // namespace

struct mcu_tonal_palette {
  mcu::TonalPalette inner;
  explicit mcu_tonal_palette(mcu::TonalPalette p) : inner(std::move(p)) {}
};

struct mcu_dynamic_scheme {
  std::unique_ptr<mcu::DynamicScheme> inner;
  explicit mcu_dynamic_scheme(std::unique_ptr<mcu::DynamicScheme> s)
      : inner(std::move(s)) {}
};

struct mcu_temperature_cache {
  mcu::TemperatureCache inner;
  explicit mcu_temperature_cache(mcu::Hct hct) : inner(hct) {}
};

extern "C" {

/* Memory management */
void mcu_free_quantizer_result(mcu_quantizer_result_t* result) {
  if (!result) return;
  std::free(result->color_to_count);
  std::free(result->input_to_cluster);
  result->color_to_count = nullptr;
  result->color_to_count_len = 0;
  result->input_to_cluster = nullptr;
  result->input_to_cluster_len = 0;
}

void mcu_free_argb_list(mcu_argb_list_t* list) {
  if (!list) return;
  std::free(list->items);
  list->items = nullptr;
  list->len = 0;
}

void mcu_free_hct_list(mcu_hct_list_t* list) {
  if (!list) return;
  std::free(list->items);
  list->items = nullptr;
  list->len = 0;
}

/* Utils */
int mcu_red_from_int(mcu_argb_t argb) { return mcu::RedFromInt(argb); }
int mcu_green_from_int(mcu_argb_t argb) { return mcu::GreenFromInt(argb); }
int mcu_blue_from_int(mcu_argb_t argb) { return mcu::BlueFromInt(argb); }
int mcu_alpha_from_int(mcu_argb_t argb) { return mcu::AlphaFromInt(argb); }
mcu_argb_t mcu_argb_from_rgb(int red, int green, int blue) {
  return mcu::ArgbFromRgb(red, green, blue);
}
mcu_argb_t mcu_argb_from_linrgb(mcu_vec3_t linrgb) {
  return mcu::ArgbFromLinrgb(mcu::Vec3{linrgb.a, linrgb.b, linrgb.c});
}
bool mcu_is_opaque(mcu_argb_t argb) { return mcu::IsOpaque(argb); }
int mcu_sanitize_degrees_int(int degrees) {
  return mcu::SanitizeDegreesInt(degrees);
}
double mcu_sanitize_degrees_double(double degrees) {
  return mcu::SanitizeDegreesDouble(degrees);
}
double mcu_diff_degrees(double a, double b) { return mcu::DiffDegrees(a, b); }
double mcu_rotation_direction(double from, double to) {
  return mcu::RotationDirection(from, to);
}
double mcu_lstar_from_argb(mcu_argb_t argb) { return mcu::LstarFromArgb(argb); }
size_t mcu_hex_from_argb(mcu_argb_t argb, char* buf, size_t buf_len) {
  std::string hex = mcu::HexFromArgb(argb);
  if (buf != nullptr && buf_len > 0) {
    size_t copy_len = hex.size() < (buf_len - 1) ? hex.size() : (buf_len - 1);
    std::memcpy(buf, hex.data(), copy_len);
    buf[copy_len] = '\0';
  }
  return hex.size();
}
double mcu_linearized(int rgb_component) { return mcu::Linearized(rgb_component); }
int mcu_delinearized(double rgb_component) {
  return mcu::Delinearized(rgb_component);
}
double mcu_y_from_lstar(double lstar) { return mcu::YFromLstar(lstar); }
double mcu_lstar_from_y(double y) { return mcu::LstarFromY(y); }
mcu_argb_t mcu_int_from_lstar(double lstar) { return mcu::IntFromLstar(lstar); }
int mcu_signum(double num) { return mcu::Signum(num); }
double mcu_lerp(double start, double stop, double amount) {
  return mcu::Lerp(start, stop, amount);
}

/* Quantize */
mcu_quantizer_result_t mcu_quantize_celebi(const mcu_argb_t* pixels,
                                           size_t len,
                                           uint16_t max_colors) {
  std::vector<mcu::Argb> vec;
  if (pixels != nullptr && len > 0) {
    vec.assign(pixels, pixels + len);
  }
  return ToCQuantizerResult(mcu::QuantizeCelebi(vec, max_colors));
}

mcu_argb_list_t mcu_quantize_wu(const mcu_argb_t* pixels,
                                size_t len,
                                uint16_t max_colors) {
  std::vector<mcu::Argb> vec;
  if (pixels != nullptr && len > 0) {
    vec.assign(pixels, pixels + len);
  }
  return ToCArgbList(mcu::QuantizeWu(vec, max_colors));
}

mcu_quantizer_result_t mcu_quantize_wsmeans(const mcu_argb_t* input_pixels,
                                            size_t input_len,
                                            const mcu_argb_t* starting_clusters,
                                            size_t starting_len,
                                            uint16_t max_colors) {
  std::vector<mcu::Argb> inputs;
  if (input_pixels != nullptr && input_len > 0) {
    inputs.assign(input_pixels, input_pixels + input_len);
  }
  std::vector<mcu::Argb> clusters;
  if (starting_clusters != nullptr && starting_len > 0) {
    clusters.assign(starting_clusters, starting_clusters + starting_len);
  }
  return ToCQuantizerResult(mcu::QuantizeWsmeans(inputs, clusters, max_colors));
}

/* Score */
mcu_argb_list_t mcu_score_ranked_suggestions(const mcu_color_count_t* entries,
                                             size_t len,
                                             mcu_score_options_t options) {
  std::map<mcu::Argb, uint32_t> population;
  if (entries != nullptr) {
    for (size_t i = 0; i < len; ++i) {
      population[entries[i].color] = entries[i].count;
    }
  }
  mcu::ScoreOptions opts;
  opts.desired = options.desired;
  opts.fallback_color_argb = static_cast<int>(options.fallback_color_argb);
  opts.filter = options.filter;
  return ToCArgbList(mcu::RankedSuggestions(population, opts));
}

/* ViewingConditions & CAM16 */
mcu_viewing_conditions_t mcu_viewing_conditions_default(void) {
  return ToCViewingConditions(mcu::kDefaultViewingConditions);
}

mcu_viewing_conditions_t mcu_viewing_conditions_create(
    const double white_point[3],
    double adapting_luminance,
    double background_lstar,
    double surround,
    bool discounting_illuminant) {
  return ToCViewingConditions(mcu::CreateViewingConditions(
      white_point, adapting_luminance, background_lstar, surround,
      discounting_illuminant));
}

mcu_viewing_conditions_t mcu_viewing_conditions_default_with_background_lstar(
    double background_lstar) {
  return ToCViewingConditions(
      mcu::DefaultWithBackgroundLstar(background_lstar));
}

mcu_cam_t mcu_cam_from_int(mcu_argb_t argb) {
  return ToCCam(mcu::CamFromInt(argb));
}

mcu_cam_t mcu_cam_from_int_and_viewing_conditions(
    mcu_argb_t argb,
    const mcu_viewing_conditions_t* vc) {
  mcu::ViewingConditions cpp_vc =
      vc ? FromCViewingConditions(*vc) : mcu::kDefaultViewingConditions;
  return ToCCam(mcu::CamFromIntAndViewingConditions(argb, cpp_vc));
}

mcu_argb_t mcu_int_from_hcl(double hue, double chroma, double lstar) {
  return mcu::IntFromHcl(hue, chroma, lstar);
}

mcu_argb_t mcu_int_from_cam(mcu_cam_t cam) {
  return mcu::IntFromCam(FromCCam(cam));
}

mcu_cam_t mcu_cam_from_ucs_and_viewing_conditions(
    double jstar,
    double astar,
    double bstar,
    const mcu_viewing_conditions_t* vc) {
  mcu::ViewingConditions cpp_vc =
      vc ? FromCViewingConditions(*vc) : mcu::kDefaultViewingConditions;
  return ToCCam(
      mcu::CamFromUcsAndViewingConditions(jstar, astar, bstar, cpp_vc));
}

mcu_cam_t mcu_cam_from_xyz_and_viewing_conditions(
    double x,
    double y,
    double z,
    const mcu_viewing_conditions_t* vc) {
  mcu::ViewingConditions cpp_vc =
      vc ? FromCViewingConditions(*vc) : mcu::kDefaultViewingConditions;
  return ToCCam(mcu::CamFromXyzAndViewingConditions(x, y, z, cpp_vc));
}

/* HCT & Solver */
mcu_hct_t mcu_hct_from_int(mcu_argb_t argb) {
  return ToCHct(mcu::Hct(argb));
}

mcu_hct_t mcu_hct_from(double hue, double chroma, double tone) {
  return ToCHct(mcu::Hct(hue, chroma, tone));
}

mcu_hct_t mcu_hct_set_hue(mcu_hct_t hct, double new_hue) {
  mcu::Hct cpp_hct = FromCHct(hct);
  cpp_hct.set_hue(new_hue);
  return ToCHct(cpp_hct);
}

mcu_hct_t mcu_hct_set_chroma(mcu_hct_t hct, double new_chroma) {
  mcu::Hct cpp_hct = FromCHct(hct);
  cpp_hct.set_chroma(new_chroma);
  return ToCHct(cpp_hct);
}

mcu_hct_t mcu_hct_set_tone(mcu_hct_t hct, double new_tone) {
  mcu::Hct cpp_hct = FromCHct(hct);
  cpp_hct.set_tone(new_tone);
  return ToCHct(cpp_hct);
}

mcu_argb_t mcu_hct_solve_to_int(double hue, double chroma, double lstar) {
  return mcu::SolveToInt(hue, chroma, lstar);
}

mcu_cam_t mcu_hct_solve_to_cam(double hue, double chroma, double lstar) {
  return ToCCam(mcu::SolveToCam(hue, chroma, lstar));
}

/* TonalPalette & KeyColor */
mcu_tonal_palette_t* mcu_palette_from_int(mcu_argb_t argb) {
  return new mcu_tonal_palette(mcu::TonalPalette(argb));
}

mcu_tonal_palette_t* mcu_palette_from_hct(mcu_hct_t hct) {
  return new mcu_tonal_palette(mcu::TonalPalette(FromCHct(hct)));
}

mcu_tonal_palette_t* mcu_palette_from_hue_and_chroma(double hue, double chroma) {
  return new mcu_tonal_palette(mcu::TonalPalette(hue, chroma));
}

mcu_tonal_palette_t* mcu_palette_from_hue_chroma_and_key_color(
    double hue,
    double chroma,
    mcu_hct_t key_color) {
  return new mcu_tonal_palette(
      mcu::TonalPalette(hue, chroma, FromCHct(key_color)));
}

void mcu_palette_destroy(mcu_tonal_palette_t* palette) {
  delete palette;
}

mcu_argb_t mcu_palette_get_tone(const mcu_tonal_palette_t* palette, double tone) {
  return palette->inner.get(tone);
}

double mcu_palette_get_hue(const mcu_tonal_palette_t* palette) {
  return palette->inner.get_hue();
}

double mcu_palette_get_chroma(const mcu_tonal_palette_t* palette) {
  return palette->inner.get_chroma();
}

mcu_hct_t mcu_palette_get_key_color(const mcu_tonal_palette_t* palette) {
  return ToCHct(palette->inner.get_key_color());
}

mcu_hct_t mcu_key_color_create(double hue, double requested_chroma) {
  mcu::KeyColor kc(hue, requested_chroma);
  return ToCHct(kc.create());
}

/* DynamicScheme & Variants */
mcu_dynamic_scheme_t* mcu_scheme_create(mcu_hct_t source_color,
                                        mcu_variant_t variant,
                                        bool is_dark,
                                        double contrast_level) {
  mcu::Hct hct = FromCHct(source_color);
  std::unique_ptr<mcu::DynamicScheme> scheme;
  switch (variant) {
    case MCU_VARIANT_MONOCHROME:
      scheme = std::make_unique<mcu::SchemeMonochrome>(hct, is_dark, contrast_level);
      break;
    case MCU_VARIANT_NEUTRAL:
      scheme = std::make_unique<mcu::SchemeNeutral>(hct, is_dark, contrast_level);
      break;
    case MCU_VARIANT_TONAL_SPOT:
      scheme = std::make_unique<mcu::SchemeTonalSpot>(hct, is_dark, contrast_level);
      break;
    case MCU_VARIANT_VIBRANT:
      scheme = std::make_unique<mcu::SchemeVibrant>(hct, is_dark, contrast_level);
      break;
    case MCU_VARIANT_EXPRESSIVE:
      scheme = std::make_unique<mcu::SchemeExpressive>(hct, is_dark, contrast_level);
      break;
    case MCU_VARIANT_FIDELITY:
      scheme = std::make_unique<mcu::SchemeFidelity>(hct, is_dark, contrast_level);
      break;
    case MCU_VARIANT_CONTENT:
      scheme = std::make_unique<mcu::SchemeContent>(hct, is_dark, contrast_level);
      break;
    case MCU_VARIANT_RAINBOW:
      scheme = std::make_unique<mcu::SchemeRainbow>(hct, is_dark, contrast_level);
      break;
    case MCU_VARIANT_FRUIT_SALAD:
      scheme = std::make_unique<mcu::SchemeFruitSalad>(hct, is_dark, contrast_level);
      break;
    default:
      scheme = std::make_unique<mcu::SchemeTonalSpot>(hct, is_dark, contrast_level);
      break;
  }
  return new mcu_dynamic_scheme(std::move(scheme));
}

void mcu_scheme_destroy(mcu_dynamic_scheme_t* scheme) {
  delete scheme;
}

mcu_argb_t mcu_scheme_source_color_argb(const mcu_dynamic_scheme_t* scheme) {
  return scheme->inner->SourceColorArgb();
}

mcu_hct_t mcu_scheme_source_color_hct(const mcu_dynamic_scheme_t* scheme) {
  return ToCHct(scheme->inner->source_color_hct);
}

mcu_variant_t mcu_scheme_variant(const mcu_dynamic_scheme_t* scheme) {
  return ToCVariant(scheme->inner->variant);
}

bool mcu_scheme_is_dark(const mcu_dynamic_scheme_t* scheme) {
  return scheme->inner->is_dark;
}

double mcu_scheme_contrast_level(const mcu_dynamic_scheme_t* scheme) {
  return scheme->inner->contrast_level;
}

mcu_scheme_colors_t mcu_scheme_get_colors(const mcu_dynamic_scheme_t* scheme) {
  const auto& s = *scheme->inner;
  return mcu_scheme_colors_t{
      s.GetPrimaryPaletteKeyColor(),
      s.GetSecondaryPaletteKeyColor(),
      s.GetTertiaryPaletteKeyColor(),
      s.GetNeutralPaletteKeyColor(),
      s.GetNeutralVariantPaletteKeyColor(),
      s.GetBackground(),
      s.GetOnBackground(),
      s.GetSurface(),
      s.GetSurfaceDim(),
      s.GetSurfaceBright(),
      s.GetSurfaceContainerLowest(),
      s.GetSurfaceContainerLow(),
      s.GetSurfaceContainer(),
      s.GetSurfaceContainerHigh(),
      s.GetSurfaceContainerHighest(),
      s.GetOnSurface(),
      s.GetSurfaceVariant(),
      s.GetOnSurfaceVariant(),
      s.GetInverseSurface(),
      s.GetInverseOnSurface(),
      s.GetOutline(),
      s.GetOutlineVariant(),
      s.GetShadow(),
      s.GetScrim(),
      s.GetSurfaceTint(),
      s.GetPrimary(),
      s.GetOnPrimary(),
      s.GetPrimaryContainer(),
      s.GetOnPrimaryContainer(),
      s.GetInversePrimary(),
      s.GetSecondary(),
      s.GetOnSecondary(),
      s.GetSecondaryContainer(),
      s.GetOnSecondaryContainer(),
      s.GetTertiary(),
      s.GetOnTertiary(),
      s.GetTertiaryContainer(),
      s.GetOnTertiaryContainer(),
      s.GetError(),
      s.GetOnError(),
      s.GetErrorContainer(),
      s.GetOnErrorContainer(),
      s.GetPrimaryFixed(),
      s.GetPrimaryFixedDim(),
      s.GetOnPrimaryFixed(),
      s.GetOnPrimaryFixedVariant(),
      s.GetSecondaryFixed(),
      s.GetSecondaryFixedDim(),
      s.GetOnSecondaryFixed(),
      s.GetOnSecondaryFixedVariant(),
      s.GetTertiaryFixed(),
      s.GetTertiaryFixedDim(),
      s.GetOnTertiaryFixed(),
      s.GetOnTertiaryFixedVariant(),
  };
}

mcu_argb_t mcu_scheme_primary_palette_tone(const mcu_dynamic_scheme_t* scheme, double tone) {
  return scheme->inner->primary_palette.get(tone);
}
mcu_argb_t mcu_scheme_secondary_palette_tone(const mcu_dynamic_scheme_t* scheme, double tone) {
  return scheme->inner->secondary_palette.get(tone);
}
mcu_argb_t mcu_scheme_tertiary_palette_tone(const mcu_dynamic_scheme_t* scheme, double tone) {
  return scheme->inner->tertiary_palette.get(tone);
}
mcu_argb_t mcu_scheme_neutral_palette_tone(const mcu_dynamic_scheme_t* scheme, double tone) {
  return scheme->inner->neutral_palette.get(tone);
}
mcu_argb_t mcu_scheme_neutral_variant_palette_tone(const mcu_dynamic_scheme_t* scheme, double tone) {
  return scheme->inner->neutral_variant_palette.get(tone);
}
mcu_argb_t mcu_scheme_error_palette_tone(const mcu_dynamic_scheme_t* scheme, double tone) {
  return scheme->inner->error_palette.get(tone);
}

/* Blend */
mcu_argb_t mcu_blend_harmonize(mcu_argb_t design_color, mcu_argb_t key_color) {
  return mcu::BlendHarmonize(design_color, key_color);
}
mcu_argb_t mcu_blend_hct_hue(mcu_argb_t from, mcu_argb_t to, double amount) {
  return mcu::BlendHctHue(from, to, amount);
}
mcu_argb_t mcu_blend_cam16_ucs(mcu_argb_t from, mcu_argb_t to, double amount) {
  return mcu::BlendCam16Ucs(from, to, amount);
}

/* Contrast */
double mcu_contrast_ratio_of_tones(double tone_a, double tone_b) {
  return mcu::RatioOfTones(tone_a, tone_b);
}
double mcu_contrast_lighter(double tone, double ratio) {
  return mcu::Lighter(tone, ratio);
}
double mcu_contrast_darker(double tone, double ratio) {
  return mcu::Darker(tone, ratio);
}
double mcu_contrast_lighter_unsafe(double tone, double ratio) {
  return mcu::LighterUnsafe(tone, ratio);
}
double mcu_contrast_darker_unsafe(double tone, double ratio) {
  return mcu::DarkerUnsafe(tone, ratio);
}

/* Dislike */
bool mcu_dislike_is_disliked(mcu_hct_t hct) {
  return mcu::IsDisliked(FromCHct(hct));
}
mcu_hct_t mcu_dislike_fix_if_disliked(mcu_hct_t hct) {
  return ToCHct(mcu::FixIfDisliked(FromCHct(hct)));
}

/* Temperature */
mcu_temperature_cache_t* mcu_temp_cache_create(mcu_hct_t input) {
  return new mcu_temperature_cache(FromCHct(input));
}

void mcu_temp_cache_destroy(mcu_temperature_cache_t* cache) {
  delete cache;
}

mcu_hct_t mcu_temp_cache_get_complement(mcu_temperature_cache_t* cache) {
  return ToCHct(cache->inner.GetComplement());
}

mcu_hct_list_t mcu_temp_cache_get_analogous(mcu_temperature_cache_t* cache,
                                            int count,
                                            int divisions) {
  mcu_hct_list_t out{nullptr, 0};
  std::vector<mcu::Hct> vec = cache->inner.GetAnalogousColors(count, divisions);
  if (vec.empty()) return out;
  auto* arr = static_cast<mcu_hct_t*>(std::malloc(vec.size() * sizeof(mcu_hct_t)));
  if (arr == nullptr) return out;
  for (size_t i = 0; i < vec.size(); ++i) {
    arr[i] = ToCHct(vec[i]);
  }
  out.items = arr;
  out.len = vec.size();
  return out;
}

double mcu_temp_cache_get_relative_temperature(mcu_temperature_cache_t* cache,
                                               mcu_hct_t hct) {
  return cache->inner.GetRelativeTemperature(FromCHct(hct));
}

double mcu_temp_raw_temperature(mcu_hct_t hct) {
  return mcu::TemperatureCache::RawTemperature(FromCHct(hct));
}

}  // extern "C"
