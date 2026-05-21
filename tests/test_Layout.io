# test_Layout.io - Unit tests for Layout module

doFile(Path with(System launchPath, "../fontdue/Math.io"))
doFile(Path with(System launchPath, "../fontdue/Metrics.io"))
doFile(Path with(System launchPath, "../fontdue/Geometry.io"))
doFile(Path with(System launchPath, "../fontdue/Raster.io"))
doFile(Path with(System launchPath, "../fontdue/Font.io"))
doFile(Path with(System launchPath, "../fontdue/Layout.io"))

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

writeln("--- Layout Tests ---")

# Create test font
font := TestFont create
fonts := list(font)

# Layout settings
writeln("Layout coordinate systems:")
# PositiveYUp layout
layoutUp := TextLayout with(CoordinateSystem PositiveYUp)
assert(layoutUp flip == false, "PositiveYUp layout flip is false")

# PositiveYDown layout
layoutDown := TextLayout with(CoordinateSystem PositiveYDown)
assert(layoutDown flip == true, "PositiveYDown layout flip is true")

# Basic layout with simple text
writeln("Basic text layout:")
tl := TextLayout with(CoordinateSystem PositiveYUp)
tl setFonts(fonts)

settings := LayoutSettings clone
settings setX(0.0)
settings setY(0.0)
tl reset(settings)

style := TextStyle with("ABC", 16.0, 0)
tl append(style)

glyphs := tl getGlyphs
assert(glyphs size > 0, "Layout produces glyphs for 'ABC'")
assert(glyphs size >= 3, "Layout produces at least 3 glyphs for 'ABC'")

# First glyph should be 'A'
firstGlyph := glyphs at(0)
assert(firstGlyph parent == 65, "First glyph is 'A' (codepoint 65)")

# Glyphs should have non-zero positions
assert(glyphs at(0) x >= 0, "First glyph x >= 0")

# Layout height
writeln("Layout height:")
h := tl height
assert(h > 0, "Layout height is positive")

# Multiple styles
writeln("Multiple text styles:")
tl2 := TextLayout with(CoordinateSystem PositiveYUp)
tl2 setFonts(fonts)
tl2 reset(settings)
style1 := TextStyle with("AB", 16.0, 0)
style2 := TextStyle with("CD", 20.0, 0)
tl2 append(style1)
tl2 append(style2)

glyphs2 := tl2 getGlyphs
assert(glyphs2 size >= 4, "Multiple styles produce combined glyphs")

# Layout with alignment
writeln("Alignment settings:")
# Center-aligned layout
settingsCenter := LayoutSettings clone
settingsCenter setX(0.0)
settingsCenter setY(0.0)
settingsCenter setMaxWidth(400.0)
settingsCenter setHorizontalAlign(HorizontalAlign Center)

tl3 := TextLayout with(CoordinateSystem PositiveYUp)
tl3 setFonts(fonts)
tl3 reset(settingsCenter)
style3 := TextStyle with("AB", 16.0, 0)
tl3 append(style3)

glyphs3 := tl3 getGlyphs
assert(glyphs3 size > 0, "Center-aligned layout produces glyphs")

# Layout handles empty text gracefully
writeln("Empty text:");
tl4 := TextLayout with(CoordinateSystem PositiveYUp)
tl4 setFonts(fonts)
tl4 reset(settings)
tl4 append(TextStyle with("", 16.0, 0))
assert(tl4 getGlyphs size == 0, "Empty text produces no glyphs")

# WrapStyle constants exist
writeln("Enum values:");
assert(WrapStyle Word != WrapStyle Letter, "WrapStyle Word and Letter differ")
assert(HorizontalAlign Left != HorizontalAlign Center, "HorizontalAlign values differ")
assert(VerticalAlign Top != VerticalAlign Bottom, "VerticalAlign values differ")

# Test that LayoutSettings defaults work
writeln("LayoutSettings defaults:");
ls := LayoutSettings clone
assert(ls x == 0.0, "LayoutSettings default x = 0")
assert(ls y == 0.0, "LayoutSettings default y = 0")
assert(ls maxWidth == nil, "LayoutSettings default maxWidth is nil")
assert(ls horizontalAlign == HorizontalAlign Left, "LayoutSettings default horizontalAlign = Left")

# Summary
writeln("")
writeln("Layout Tests: " .. passed .. " passed, " .. failed .. " failed")

if(failed > 0, System exit(1))
