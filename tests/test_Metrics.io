# test_Metrics.io - Unit tests for Metrics module

doFile(Path with(System launchPath, "../fontdue/Math.io"))
doFile(Path with(System launchPath, "../fontdue/Metrics.io"))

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

writeln("--- Metrics Tests ---")

# OutlineBounds
writeln("OutlineBounds:")
ob := OutlineBounds with(-5.0, -3.0, 10.0, 8.0)
assertEq(ob xmin, -5.0, "OutlineBounds xmin")
assertEq(ob ymin, -3.0, "OutlineBounds ymin")
assertEq(ob width, 10.0, "OutlineBounds width")
assertEq(ob height, 8.0, "OutlineBounds height")

scaled := ob scale(2.0)
assertEq(scaled width, 20.0, "OutlineBounds scale width")
assertEq(scaled height, 16.0, "OutlineBounds scale height")

# GlyphMetrics
writeln("GlyphMetrics:")
m := GlyphMetrics clone
assert(m xmin == 0, "GlyphMetrics default xmin is 0")
assert(m width == 0, "GlyphMetrics default width is 0")

gm := GlyphMetrics with(0, -2, 10, 15, 12.0, 0.0, OutlineBounds with(-1.0, -1.0, 8.0, 10.0))
assertEq(gm width, 10, "GlyphMetrics width")
assertEq(gm advanceWidth, 12.0, "GlyphMetrics advanceWidth")
assertEq(gm bounds width, 8.0, "GlyphMetrics bounds width")

# LineMetrics
writeln("LineMetrics:")
lm := LineMetrics with(800.0, -200.0, 200.0)
assertEq(lm ascent, 800.0, "LineMetrics ascent")
assertEq(lm descent, -200.0, "LineMetrics descent")
assertEq(lm lineGap, 200.0, "LineMetrics lineGap")
assertEq(lm newLineSize, 1200.0, "LineMetrics newLineSize (800 - (-200) + 200)")

lms := lm scale(2.0)
assertEq(lms ascent, 1600.0, "LineMetrics scale ascent")
assertEq(lms newLineSize, 2400.0, "LineMetrics scale newLineSize")

# GlyphRasterConfig
writeln("GlyphRasterConfig:")
rc1 := GlyphRasterConfig with(65, 16.0, 12345)
rc2 := GlyphRasterConfig with(65, 16.0, 12345)
rc3 := GlyphRasterConfig with(66, 16.0, 12345)

assert(rc1 equals(rc2), "GlyphRasterConfig equality")
assert(rc1 equals(rc3) not, "GlyphRasterConfig inequality")

# GlyphPosition
writeln("GlyphPosition:")
gp := GlyphPosition clone
gp setX(10.0)
gp setY(20.0)
gp setWidth(8)
gp setHeight(12)
assertEq(gp x, 10.0, "GlyphPosition x")
assertEq(gp width, 8, "GlyphPosition width")

# Summary
writeln("")
writeln("Metrics Tests: " .. passed .. " passed, " .. failed .. " failed")

if(failed > 0, System exit(1))
