#pragma once
#include <stdbool.h>
#include <math.h>

// Geometry adapted from liquidass 0.1.1-2b Controls.x; no renderer dependency.
#define HAOGE_SETTINGSSHELF_IOS26_ROW_HEIGHT 52.0
#define HAOGE_SETTINGSSHELF_IOS26_ROW_RADIUS 32.0
#define HAOGE_SETTINGSSHELF_IOS26_SIDEBAR_WIDTH 340.0
#define HAOGE_SETTINGSSHELF_IOS26_SIDEBAR_INSET 12.0

static inline double haoge_settingsshelf_ios26RowHeight(double original, bool exempt, bool accessibility) {
    return !exempt && !accessibility && isfinite(original) && original >= 44.0 && original <= HAOGE_SETTINGSSHELF_IOS26_ROW_HEIGHT
        ? HAOGE_SETTINGSSHELF_IOS26_ROW_HEIGHT : original;
}
static inline double haoge_settingsshelf_ios26Corner(double original, double height) {
    return isfinite(original) && isfinite(height) && height > 0.0 &&
        (fabs(original - 10.0) <= 0.25 || fabs(original - 27.0) <= 0.25 || fabs(original - 32.0) <= 0.25)
        ? HAOGE_SETTINGSSHELF_IOS26_ROW_RADIUS : original;
}
static inline double haoge_settingsshelf_ios26RowCorner(double original, double height, bool singleRow, bool previouslyStyled) {
    if (!isfinite(original) || !isfinite(height) || height <= 0.0) return original;
    double radius = previouslyStyled ? HAOGE_SETTINGSSHELF_IOS26_ROW_RADIUS
        : haoge_settingsshelf_ios26Corner(original, height);
    if (radius != HAOGE_SETTINGSSHELF_IOS26_ROW_RADIUS) return original;
    // Opposing corners of a single-row card must fit within its height.
    return singleRow ? fmin(radius, height * 0.5) : radius;
}
static inline bool haoge_settingsshelf_ios26CanInset(double width, double height, double top) {
    return isfinite(width) && isfinite(height) && isfinite(top) && top >= 12.0 &&
        width >= 240.0 && height > top + 80.0;
}
static inline double haoge_settingsshelf_ios26Scale(double original, double factor) {
    if (!isfinite(original) || original <= 1.0 || !isfinite(factor) || factor <= 0.0) return original;
    return round(original * factor);
}
