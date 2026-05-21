# io-fontdue.io - Main loader for the fontdue library
# When run as main script, loads all modules and makes Fontdue namespace available.
# Tests should use: doFile(Path with(System launchPath, "fontdue/ModuleName.io"))
#
# Usage: io io-fontdue.io
#        io tests/test_Math.io

# Idempotent loading
if(getSlot("FontdueLoaded") and FontdueLoaded == true,
    return
)
FontdueLoaded := true

# We use a simple convention: libPath is the directory containing io-fontdue.io
# plus "/fontdue". For test scripts, use their own path resolution.
libPath := Path with(System launchPath, "fontdue")

# Helper: ensure a module is loaded
loadModule := method(name,
    doFile(Path with(libPath, name))
)

# Core modules in dependency order
loadModule("Math.io")
loadModule("Metrics.io")
loadModule("Geometry.io")
loadModule("Raster.io")
loadModule("Font.io")
loadModule("Layout.io")

# Public API namespace
Fontdue := Object clone do(
    version := "0.1.0"
    description := "fontdue: fast font rendering in Io"

    # Type aliases (objects are already in global scope)
    Point             := Point
    Line              := Line
    AABB              := AABB
    OutlineBounds     := OutlineBounds
    GlyphMetrics      := GlyphMetrics
    LineMetrics       := LineMetrics
    GlyphRasterConfig := GlyphRasterConfig
    GlyphPosition     := GlyphPosition
    LayoutSettings    := LayoutSettings
    TextStyle         := TextStyle
    LinePosition      := LinePosition
    FontSettings      := FontSettings
    Glyph             := Glyph

    CoordinateSystem  := CoordinateSystem
    HorizontalAlign   := HorizontalAlign
    VerticalAlign     := VerticalAlign
    WrapStyle         := WrapStyle

    Font              := Font
    TestFont          := TestFont
    TextLayout        := TextLayout
    GlyphRaster       := GlyphRaster
    OutlineBuilder    := OutlineBuilder
    Geometry          := Geometry
    Math              := Math

    newLayout := method(cs,
        TextLayout with(cs)
    )

    newTestFont := method(
        TestFont create
    )

    rasterizeChar := method(font, char, px,
        font rasterize(char, px)
    )
)

writeln("fontdue " .. Fontdue version .. " loaded")
