# test_Raster.io - Unit tests for Raster module

doFile(Path with(System launchPath, "../fontdue/Math.io"))
doFile(Path with(System launchPath, "../fontdue/Metrics.io"))
doFile(Path with(System launchPath, "../fontdue/Geometry.io"))
doFile(Path with(System launchPath, "../fontdue/Raster.io"))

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

writeln("--- Raster Tests ---")

# FrameBuffer creation
writeln("FrameBuffer:")
fb := FrameBuffer with(10, 10)
assertEq(fb width, 10, "FrameBuffer width")
assertEq(fb height, 10, "FrameBuffer height")
assertEq(fb size, 100, "FrameBuffer size = w * h")
assertEq(fb buffer size, 100, "FrameBuffer buffer length")

# FrameBuffer initially all zeros
allZero := true
fb buffer foreach(v, if(v != 0.0, allZero = false))
assert(allZero, "FrameBuffer initialized to zeros")

# Bitmap conversion
bitmap := fb getBitmap
assertEq(bitmap size, 100, "Empty bitmap has correct size")
allZeroBytes := true
for(i, 0, bitmap size - 1,
    if(bitmap at(i) asNumber != 0, allZeroBytes = false)
)
assert(allZeroBytes, "Empty bitmap is all zero bytes")

# Rasterize a simple rectangular glyph
writeln("Simple rasterization:")
builder := OutlineBuilder with(1.0, 1000.0)
builder moveTo(2.0, 2.0)
builder lineTo(8.0, 2.0)
builder lineTo(8.0, 8.0)
builder lineTo(2.0, 8.0)
builder closePath
result := builder finalize
vLines := result at(0)
mLines := result at(1)
bounds := result at(2)

w := (bounds width ceil) + 1
h := (bounds height ceil) + 1
assert(w > 0, "Square bounds width > 0")
assert(h > 0, "Square bounds height > 0")

bitmap := GlyphRaster rasterize(vLines, mLines, w, h, 1.0, 1.0, 0.0, 0.0)

# Bitmap should not be empty and should have coverage
nonZeroCount := 0
for(i, 0, bitmap size - 1,
    if(bitmap at(i) asNumber > 0, nonZeroCount = nonZeroCount + 1)
)
assert(nonZeroCount > 0, "Rasterized square bitmap has non-zero coverage")

# All coverage values should be in [0, 255]
validValues := true
for(i, 0, bitmap size - 1,
    v := bitmap at(i) asNumber
    if(v < 0 or v > 255, validValues = false)
)
assert(validValues, "Bitmap values in range [0, 255]")

# Rasterize a triangle
writeln("Triangle rasterization:")
builder2 := OutlineBuilder with(1.0, 1000.0)
builder2 moveTo(2.0, 2.0)
builder2 lineTo(8.0, 2.0)
builder2 lineTo(5.0, 8.0)
builder2 closePath
result2 := builder2 finalize
vLines2 := result2 at(0)
mLines2 := result2 at(1)
bounds2 := result2 at(2)

w2 := (bounds2 width ceil) + 1
h2 := (bounds2 height ceil) + 1

bitmap2 := GlyphRaster rasterize(vLines2, mLines2, w2, h2, 1.0, 1.0, 0.0, 0.0)

nonZero2 := 0
for(i, 0, bitmap2 size - 1,
    if(bitmap2 at(i) asNumber > 0, nonZero2 = nonZero2 + 1)
)
assert(nonZero2 > 0, "Rasterized triangle bitmap has non-zero coverage")

# Summary
writeln("")
writeln("Raster Tests: " .. passed .. " passed, " .. failed .. " failed")

if(failed > 0, System exit(1))
