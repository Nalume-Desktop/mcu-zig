const std = @import("std");

const mcu_cpp_sources = [_][]const u8{
    "cpp/blend/blend.cc",
    "cpp/cam/cam.cc",
    "cpp/cam/hct.cc",
    "cpp/cam/hct_solver.cc",
    "cpp/cam/viewing_conditions.cc",
    "cpp/contrast/contrast.cc",
    "cpp/dislike/dislike.cc",
    "cpp/dynamiccolor/dynamic_color.cc",
    "cpp/dynamiccolor/dynamic_scheme.cc",
    "cpp/dynamiccolor/material_dynamic_colors.cc",
    "cpp/palettes/tones.cc",
    "cpp/quantize/celebi.cc",
    "cpp/quantize/lab.cc",
    "cpp/quantize/wsmeans.cc",
    "cpp/quantize/wu.cc",
    "cpp/scheme/scheme_content.cc",
    "cpp/scheme/scheme_expressive.cc",
    "cpp/scheme/scheme_fidelity.cc",
    "cpp/scheme/scheme_fruit_salad.cc",
    "cpp/scheme/scheme_monochrome.cc",
    "cpp/scheme/scheme_neutral.cc",
    "cpp/scheme/scheme_rainbow.cc",
    "cpp/scheme/scheme_tonal_spot.cc",
    "cpp/scheme/scheme_vibrant.cc",
    "cpp/score/score.cc",
    "cpp/temperature/temperature_cache.cc",
    "cpp/utils/utils.cc",
};

const cpp_flags = [_][]const u8{
    "-std=c++17",
    "-fno-exceptions",
    "-fno-rtti",
    "-D_USE_MATH_DEFINES",
};

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const mcu_dep = b.dependency("material_color_utilities", .{});

    const mcu_cpp_mod = b.createModule(.{
        .target = target,
        .optimize = optimize,
        .link_libcpp = true,
    });
    mcu_cpp_mod.addIncludePath(mcu_dep.path(""));
    mcu_cpp_mod.addIncludePath(b.path("shim"));
    mcu_cpp_mod.addIncludePath(b.path("c"));
    mcu_cpp_mod.addCSourceFiles(.{
        .root = mcu_dep.path(""),
        .files = &mcu_cpp_sources,
        .flags = &cpp_flags,
    });
    mcu_cpp_mod.addCSourceFile(.{
        .file = b.path("c/mcu_c.cc"),
        .flags = &cpp_flags,
    });

    const mcu_static_lib = b.addLibrary(.{
        .name = "mcu",
        .linkage = .static,
        .root_module = mcu_cpp_mod,
    });
    b.installArtifact(mcu_static_lib);

    const mcu_mod = b.addModule("mcu", .{
        .root_source_file = b.path("src/root.zig"),
        .target = target,
        .optimize = optimize,
    });
    mcu_mod.linkLibrary(mcu_static_lib);

    const unit_tests = b.addTest(.{
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/root.zig"),
            .target = target,
            .optimize = optimize,
        }),
    });
    unit_tests.root_module.linkLibrary(mcu_static_lib);

    const run_unit_tests = b.addRunArtifact(unit_tests);
    const test_step = b.step("test", "Run mcu-zig unit tests");
    test_step.dependOn(&run_unit_tests.step);
}
