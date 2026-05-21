# test_Font.io - Unit tests for Font module

doFile(Path with(System launchPath, "../fontdue/Math.io"))
doFile(Path with(System launchPath, "../fontdue/Metrics.io"))
doFile(Path with(System launchPath, "../fontdue/Geometry.io"))
doFile(Path with(System launchPath, "../fontdue/Raster.io"))
doFile(Path with(System launchPath, "../fontdue/Font.io"))

passed := 0
failed := 0

assert := method(condition, description,
    if(condition,
        passed = passed + 1
        writeln("  PASS: " .. description)
    ,
        failed = failed + 1
        writeln("  FAIL: " .. description)
    )
)

assertEq := method(actual, expected, description,
    if(actual == expected,
        passed = passed + 1
        writeln("  PASS: " .. description .. " (= " .. expected .. ")")
    ,
        failed = failed + 1
        writeln("  FAIL: " .. description .. " (expected " .. expected .. ", got " .. actual .. ")")
    )
)

writeln("--- Font Tests ---")

# Create test font
font := TestFont create

# Basic font properties
writeln("Font properties:")
assert(font name == "io-fontdue-builtin", "Font has correct name")
assert(font unitsPerEm == 1000.0, "Font unitsPerEm is 1000")
assert(font glyphCount > 0, "Font has glyphs")

# Line metrics
lm := font getHorizontalLineMetrics(16.0)
assert(lm != nil, "Font has horizontal line metrics")
assert(lm ascent > 0, "LineMetrics ascent > 0")
assert(lm descent < 0, "LineMetrics descent < 0")

# Scale factor
sf := font scaleFactor(16.0)
assertEq((sf * 1000) round, 16, "Scale factor for 16px on 1000 upem")

# Character lookup
writeln("Character lookup:")
assert(font hasGlyph(65), "Font has glyph for 'A' (65)")
assert(font hasGlyph(90), "Font has glyph for 'Z' (90)")
assert(font hasGlyph(97), "Font has glyph for 'a' (97)")
assert(font hasGlyph(48), "Font has glyph for '0' (48)")
assert(font hasGlyph(57), "Font has glyph for '9' (57)")

idxA := font lookupGlyphIndex(65)
idxZ := font lookupGlyphIndex(90)
assert(idxA > 0, "'A' glyph index > 0")
assert(idxZ > 0, "'Z' glyph index > 0")

# Metrics retrieval
writeln("Glyph metrics:")
m := font metrics(65, 16.0)
assert(m width > 0, "Glyph 'A' metrics has width > 0")
assert(m height > 0, "Glyph 'A' metrics has height > 0")
assert(m advanceWidth > 0, "Glyph 'A' advanceWidth > 0")
assert(m bounds width > 0, "Glyph 'A' bounds width > 0")

# Rasterization
writeln("Rasterization:")
result := font rasterize(65, 16.0)  # 'A'
metrics := result at(0)
bitmap := result at(1)

assert(metrics width > 0, "Rasterized 'A' metrics width > 0")
assert(metrics height > 0, "Rasterized 'A' metrics height > 0")
assert(bitmap size > 0, "Rasterized 'A' bitmap not empty")
assert(bitmap size == metrics width * metrics height, "Bitmap size matches width*height")

# Verify bitmap contains non-zero coverage
hasCoverage := false
for(i, 0, bitmap size - 1,
    if(bitmap at(i) asNumber > 0, hasCoverage = true)
)
assert(hasCoverage, "Rasterized 'A' bitmap has actual coverage")

# Rasterize a digit
result2 := font rasterize(49, 16.0)  # '1'
metrics2 := result2 at(0)
bitmap2 := result2 at(1)
assert(bitmap2 size > 0, "Rasterized '1' bitmap not empty")

# Space character
writeln("Space character:")
result3 := font rasterize(32, 16.0)
metrics3 := result3 at(0)
assert(metrics3 width == 0, "Space glyph has zero width metrics")

# Zero px returns empty
writeln("Edge cases:")
result4 := font rasterize(65, 0.0)
assert((result4 at(0)) width == 0, "Zero px rasterize returns empty metrics")

# Subpixel rasterization
writeln("Subpixel rasterization:")
result5 := font rasterizeSubpixel(65, 16.0)
metrics5 := result5 at(0)
bitmap5 := result5 at(1)
# Subpixel bitmap is 3x wider
assert(bitmap5 size == metrics5 width * 3 * metrics5 height, "Subpixel bitmap has 3x width")

# Summary
writeln("")
writeln("Font Tests: " .. passed .. " passed, " .. failed .. " failed")

if(failed > 0, System exit(1))
