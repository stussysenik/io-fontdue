# test_Geometry.io - Unit tests for Geometry module

doFile(Path with(System launchPath, "../fontdue/Math.io"))
doFile(Path with(System launchPath, "../fontdue/Metrics.io"))
doFile(Path with(System launchPath, "../fontdue/Geometry.io"))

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

writeln("--- Geometry Tests ---")

# QuadCurve tests
writeln("QuadCurve:")
a := Point with(0.0, 0.0)
b := Point with(10.0, 20.0)
c := Point with(20.0, 0.0)
qc := QuadCurve with(a, b, c)

assertEq(qc a x, 0.0, "QuadCurve a.x")
assertEq(qc b y, 20.0, "QuadCurve b.y")
assertEq(qc c x, 20.0, "QuadCurve c.x")

# Point at t=0.5 should be roughly (10, 10)
pt := qc pointAt(0.5)
assertEq((pt x) round, 10, "QuadCurve pointAt(0.5) x")
assertEq((pt y) round, 10, "QuadCurve pointAt(0.5) y")

# Split produces two curves
halves := qc split
assertEq(halves size, 2, "QuadCurve split produces 2 curves")

# CubeCurve tests
writeln("CubeCurve:")
a := Point with(0.0, 0.0)
b := Point with(10.0, 20.0)
c := Point with(30.0, 20.0)
d := Point with(40.0, 0.0)
cc := CubeCurve with(a, b, c, d)

assertEq(cc a x, 0.0, "CubeCurve a.x")
assertEq(cc d x, 40.0, "CubeCurve d.x")

# Point at t=0.5 midpoint
pt := cc pointAt(0.5)
assertEq((pt x) round, 20, "CubeCurve pointAt(0.5) x")
assertEq((pt y) round, 15, "CubeCurve pointAt(0.5) y")

# Split
halves := cc split
assertEq(halves size, 2, "CubeCurve split produces 2 curves")

# OutlineBuilder tests
writeln("OutlineBuilder:")
builder := OutlineBuilder with(1.0, 1000.0)

# Build a simple square outline
builder moveTo(100, 100)
builder lineTo(500, 100)
builder lineTo(500, 500)
builder lineTo(100, 500)
builder closePath

result := builder finalize
vLines := result at(0)
mLines := result at(1)
bounds := result at(2)

assert(bounds isValid, "OutlineBuilder produces valid bounds for square")
assertEq(bounds xmin, 100.0, "Square bounds xmin")
assertEq(bounds ymin, 100.0, "Square bounds ymin")
assertEq(bounds xmax, 500.0, "Square bounds xmax")
assertEq(bounds ymax, 500.0, "Square bounds ymax")

assert(vLines size > 0 or mLines size > 0, "OutlineBuilder produces line segments")

# Build a triangle with curve
writeln("Curve outline:")
builder2 := OutlineBuilder with(1.0, 1000.0)
builder2 moveTo(100, 100)
builder2 lineTo(300, 400)
builder2 quadTo(500, 400, 700, 100)
builder2 closePath

result2 := builder2 finalize
vLines2 := result2 at(0)
mLines2 := result2 at(1)
bounds2 := result2 at(2)

assert(bounds2 isValid, "OutlineBuilder produces valid bounds for curve outline")
assert(bounds2 xmin <= bounds2 xmax, "Bounds are well-ordered")
assert(vLines2 size > 0 or mLines2 size > 0, "Curve outline produces line segments")

# Summary
writeln("")
writeln("Geometry Tests: " .. passed .. " passed, " .. failed .. " failed")

if(failed > 0, System exit(1))
