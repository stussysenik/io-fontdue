# Geometry.io - Outline geometry builder for fontdue
# Converts font outline data (points, curves) into line segments ready for rasterization.
# Handles cubic and quadratic Bezier curve flattening via recursive subdivision.

Geometry := Object clone

# ---------------------------------------------------------------------------
# QuadCurve - quadratic Bezier curve (3 control points)
# ---------------------------------------------------------------------------
QuadCurve := Object clone do(
    a ::= Point clone
    b ::= Point clone
    c ::= Point clone

    init := method(
        setA(Point clone)
        setB(Point clone)
        setC(Point clone)
    )

    with := method(pa, pb, pc,
        q := self clone
        q setA(pa)
        q setB(pb)
        q setC(pc)
        q
    )

    scale := method(s,
        QuadCurve with(a scale(s), b scale(s), c scale(s))
    )

    # Test if curve is flat enough (triangle area test)
    isFlat := method(threshold,
        d1 := a distanceSquared(b)
        d2 := b distanceSquared(c)
        d3 := a distanceSquared(c)
        (d1 sqrt + d2 sqrt) < (threshold * (d3 sqrt))
    )

    # Split curve at midpoint t=0.5 into two sub-curves
    split := method(
        q0 := a midpoint(b)
        q1 := b midpoint(c)
        r0 := q0 midpoint(q1)
        list(
            QuadCurve with(a, q0, r0),
            QuadCurve with(r0, q1, c)
        )
    )

    # Evaluate point at parameter t
    pointAt := method(t,
        tm := 1.0 - t
        ax := tm * tm * (a x) + 2.0 * tm * t * (b x) + t * t * (c x)
        ay := tm * tm * (a y) + 2.0 * tm * t * (b y) + t * t * (c y)
        Point with(ax, ay)
    )
)

# ---------------------------------------------------------------------------
# CubeCurve - cubic Bezier curve (4 control points)
# ---------------------------------------------------------------------------
CubeCurve := Object clone do(
    a ::= Point clone
    b ::= Point clone
    c ::= Point clone
    d ::= Point clone

    init := method(
        setA(Point clone)
        setB(Point clone)
        setC(Point clone)
        setD(Point clone)
    )

    with := method(pa, pb, pc, pd,
        q := self clone
        q setA(pa)
        q setB(pb)
        q setC(pc)
        q setD(pd)
        q
    )

    scale := method(s,
        CubeCurve with(a scale(s), b scale(s), c scale(s), d scale(s))
    )

    isFlat := method(threshold,
        d1 := a distanceSquared(b)
        d2 := b distanceSquared(c)
        d3 := c distanceSquared(d)
        d4 := a distanceSquared(d)
        ((d1 sqrt) + (d2 sqrt) + (d3 sqrt)) < (threshold * (d4 sqrt))
    )

    split := method(
        q0 := a midpoint(b)
        q1 := b midpoint(c)
        q2 := c midpoint(d)
        r0 := q0 midpoint(q1)
        r1 := q1 midpoint(q2)
        s0 := r0 midpoint(r1)
        list(
            CubeCurve with(a, q0, r0, s0),
            CubeCurve with(s0, r1, q2, d)
        )
    )

    pointAt := method(t,
        tm := 1.0 - t
        a0 := tm * tm * tm
        a1 := 3.0 * (tm * tm) * t
        a2 := 3.0 * tm * (t * t)
        a3 := t * t * t
        cx := a0 * (a x) + a1 * (b x) + a2 * (c x) + a3 * (d x)
        cy := a0 * (a y) + a1 * (b y) + a2 * (c y) + a3 * (d y)
        Point with(cx, cy)
    )
)

# ---------------------------------------------------------------------------
# Segment - a curve segment for the flattening stack
# ---------------------------------------------------------------------------
Segment := Object clone do(
    a ::= Point clone
    at ::= 0.0
    c ::= Point clone
    ct ::= 0.0

    with := method(pa, pat, pc, pct,
        s := self clone
        s setA(pa)
        s setAt(pat)
        s setC(pc)
        s setCt(pct)
        s
    )
)

# ---------------------------------------------------------------------------
# OutlineBuilder - accumulates outline geometry from font data
# Uses recursive subdivision to flatten curves into line segments.
# Tracks the outline area to detect winding direction and compute bounds.
# ---------------------------------------------------------------------------
OutlineBuilder := Object clone do(
    vLines ::= List clone       # Vertical-ish lines
    mLines ::= List clone       # Monotonic diagonal lines
    bounds ::= AABB clone       # Effective bounding box
    startPoint ::= Point clone  # Start of current contour
    prevPoint ::= Point clone   # Previous point in contour
    area ::= 0.0               # Accumulated signed area
    maxArea ::= 0.0            # Threshold for curve flatness
    scale ::= 0.0
    unitsPerEm ::= 0.0

    init := method(
        setVLines(List clone)
        setMLines(List clone)
        setBounds(AABB clone)
        setStartPoint(Point clone)
        setPrevPoint(Point clone)
        setArea(0.0)
        setMaxArea(0.0)
        setScale(0.0)
        setUnitsPerEm(0.0)
    )

    with := method(ascale, aunitsPerEm,
        b := self clone
        b setScale(ascale)
        b setUnitsPerEm(aunitsPerEm)
        # Error threshold: 3 pixels worth of area
        b setMaxArea(3.0 * 2.0 * (aunitsPerEm / ascale))
        b
    )

    # Move the pen to a new starting point
    moveTo := method(x, y,
        p := Point with(x, y)
        setStartPoint(p)
        setPrevPoint(p)
        self
    )

    # Draw a straight line from prev point
    lineTo := method(x, y,
        p := Point with(x, y)
        self pushLine(prevPoint, p)
        setPrevPoint(p)
        self
    )

    # Draw a quadratic Bezier curve, flattening it first
    quadTo := method(cx, cy, ex, ey,
        control := Point with(cx, cy)
        endPt := Point with(ex, ey)
        curve := QuadCurve with(prevPoint, control, endPt)
        self flattenQuad(curve)
        setPrevPoint(endPt)
        self
    )

    # Draw a cubic Bezier curve, flattening it first
    curveTo := method(c1x, c1y, c2x, c2y, ex, ey,
        c1 := Point with(c1x, c1y)
        c2 := Point with(c2x, c2y)
        endPt := Point with(ex, ey)
        curve := CubeCurve with(prevPoint, c1, c2, endPt)
        self flattenCube(curve)
        setPrevPoint(endPt)
        self
    )

    # Close the current contour
    closePath := method(
        if(startPoint x != prevPoint x or startPoint y != prevPoint y,
            self pushLine(prevPoint, startPoint)
        )
        setPrevPoint(startPoint)
        self
    )

    # Recursively flatten a quadratic curve via area-based subdivision
    flattenQuad := method(curve,
        segs := List clone
        segs append(Segment with(curve a, 0.0, curve c, 1.0))

        while(segs size > 0,
            seg := segs pop
            bt := (seg at + seg ct) / 2.0
            b := curve pointAt(bt)
            # Twice the triangle area (signed)
            segArea := ((b x) - (seg a x)) * ((seg c y) - (seg a y))
                     - ((seg c x) - (seg a x)) * ((b y) - (seg a y))

            if(segArea abs > maxArea,
                segs append(Segment with(b, bt, seg c, seg ct))
                segs append(Segment with(seg a, seg at, b, bt))
            ,
                self pushLine(seg a, seg c)
            )
        )
        self
    )

    # Recursively flatten a cubic curve
    flattenCube := method(curve,
        segs := List clone
        segs append(Segment with(curve a, 0.0, curve d, 1.0))

        while(segs size > 0,
            seg := segs pop
            bt := (seg at + seg ct) / 2.0
            b := curve pointAt(bt)
            segArea := ((b x) - (seg a x)) * ((seg c y) - (seg a y))
                     - ((seg c x) - (seg a x)) * ((b y) - (seg a y))

            if(segArea abs > maxArea,
                segs append(Segment with(b, bt, seg c, seg ct))
                segs append(Segment with(seg a, seg at, b, bt))
            ,
                self pushLine(seg a, seg c)
            )
        )
        self
    )

    # Push a line segment, tracking area and bounds
    pushLine := method(start, end,
        # Skip horizontal lines (y doesn't change)
        if(start y == end y,
            return self
        )

        # Accumulate signed area
        setArea(area + (end y - start y) * (end x + start x))

        # Create a Line object
        ln := Line with(start, end)
        if(ln isVertical,
            vLines append(ln)
        ,
            mLines append(ln)
        )

        # Update bounding box
        bounds expand(start x, start y)
        bounds expand(end x, end y)
        self
    )

    # Finalize: reposition lines relative to bounds, handle winding direction
    finalize := method(
        if(vLines size == 0 and mLines size == 0,
            # Empty glyph
            return list(vLines, mLines, bounds)
        )

        reversePoints := area > 0.0

        nvLines := List clone
        for(i, 0, vLines size - 1,
            line := vLines at(i)
            nvLines append(line reposition(bounds, reversePoints))
        )

        nmLines := List clone
        for(i, 0, mLines size - 1,
            line := mLines at(i)
            nmLines append(line reposition(bounds, reversePoints))
        )

        list(nvLines, nmLines, bounds)
    )
)
