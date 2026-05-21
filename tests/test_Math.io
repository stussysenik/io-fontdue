# test_Math.io - Unit tests for the Math module (Point, Line, AABB)

doFile(Path with(System launchPath, "../fontdue/Math.io"))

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

writeln("--- Math Tests ---")

# Point tests
writeln("Point:")
p1 := Point with(3.0, 4.0)
p2 := Point with(0.0, 0.0)
p3 := Point with(6.0, 8.0)

assert(p1 x == 3.0, "Point x coordinate stores correctly")
assert(p1 y == 4.0, "Point y coordinate stores correctly")
assertEq((p1 distanceSquared(p2)) round, 25, "Point distanceSquared from origin")
assertEq((p1 distance(p2)) round, 5, "Point distance from origin")

pScaled := p1 scale(2.0)
assertEq(pScaled x, 6.0, "Point scale x")
assertEq(pScaled y, 8.0, "Point scale y")

mid := p1 midpoint(p3)
assertEq(mid x, 4.5, "Point midpoint x")
assertEq(mid y, 6.0, "Point midpoint y")

# AABB tests
writeln("AABB:")
aabb := AABB clone
assert(aabb xmin > 0, "AABB default xmin is large")
assert(aabb xmax < 0, "AABB default xmax is small")

aabb expand(1.0, 2.0)
aabb expand(-3.0, 5.0)
assertEq(aabb xmin, -3.0, "AABB expand xmin")
assertEq(aabb xmax, 1.0, "AABB expand xmax")
assertEq(aabb ymin, 2.0, "AABB expand ymin")
assertEq(aabb ymax, 5.0, "AABB expand ymax")
assertEq(aabb width, 4.0, "AABB width")
assertEq(aabb height, 3.0, "AABB height")
assert(aabb isValid, "AABB isValid after expand")

# Line tests
writeln("Line:")
start := Point with(1.0, 2.0)
end := Point with(5.0, 8.0)
ln := Line with(start, end)

assertEq(ln x0, 1.0, "Line x0")
assertEq(ln y0, 2.0, "Line y0")
assertEq(ln x1, 5.0, "Line x1")
assertEq(ln y1, 8.0, "Line y1")
assertEq(ln dx, 4.0, "Line dx")
assertEq(ln dy, 6.0, "Line dy")
assertEq((ln invDx * 1000) round, 250, "Line invDx")
assertEq((ln invDy * 1000) round, 167, "Line invDy approx")

# Vertical line test
vStart := Point with(5.0, 1.0)
vEnd := Point with(5.0, 10.0)
vln := Line with(vStart, vEnd)
assert(vln isVertical, "Vertical line detected")
assert(vln isHorizontal not, "Vertical line is not horizontal")

# Horizontal line test
hStart := Point with(1.0, 3.0)
hEnd := Point with(10.0, 3.0)
hln := Line with(hStart, hEnd)
assert(hln isHorizontal, "Horizontal line detected")
assert(hln isVertical not, "Horizontal line is not vertical")

# Line repositioning
bounds := AABB clone
bounds expand(1.0, 2.0)
bounds expand(5.0, 8.0)
rpln := ln reposition(bounds, false)

# Summary
writeln("")
writeln("Math Tests: " .. passed .. " passed, " .. failed .. " failed")

if(failed > 0, System exit(1))
