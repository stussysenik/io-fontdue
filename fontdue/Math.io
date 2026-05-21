# Math.io - Geometric primitives for fontdue
# Point, Line, and AABB (axis-aligned bounding box) types.
# All operations are immutable - they return new objects.

Math := Object clone

# ---------------------------------------------------------------------------
# Point - a 2D coordinate with x, y in subpixel space
# ---------------------------------------------------------------------------
Point := Object clone do(
    x ::= 0.0
    y ::= 0.0

    init := method(
        setX(0.0)
        setY(0.0)
    )

    with := method(nx, ny,
        p := self clone
        p setX(nx)
        p setY(ny)
        p
    )

    scale := method(s,
        Point with(x * s, y * s)
    )

    distanceSquared := method(other,
        dx := x - other x
        dy := y - other y
        dx * dx + dy * dy
    )

    distance := method(other,
        (self distanceSquared(other)) sqrt
    )

    midpoint := method(other,
        Point with((x + other x) / 2, (y + other y) / 2)
    )

    asString := method(
        "Point(#{x}, #{y})" interpolate
    )
)

# ---------------------------------------------------------------------------
# AABB - Axis-Aligned Bounding Box
# ---------------------------------------------------------------------------
AABB := Object clone do(
    xmin ::= 0.0
    ymin ::= 0.0
    xmax ::= 0.0
    ymax ::= 0.0

    init := method(
        self xmin = 1.0e30
        self ymin = 1.0e30
        self xmax = -1.0e30
        self ymax = -1.0e30
    )

    expand := method(px, py,
        if(px < xmin, setXmin(px))
        if(px > xmax, setXmax(px))
        if(py < ymin, setYmin(py))
        if(py > ymax, setYmax(py))
        self
    )

    width := method(xmax - xmin)
    height := method(ymax - ymin)

    isValid := method(
        xmin <= xmax and ymin <= ymax
    )

    asString := method(
        "AABB(#{xmin}, #{ymin} -> #{xmax}, #{ymax})" interpolate
    )
)

# ---------------------------------------------------------------------------
# Line - a line segment for rasterization
# coords: start.x, start.y, end.x, end.y (all f32 in subpixels)
# nudge: start_x_nudge, start_y_nudge, end_x_nudge, end_y_nudge
#        (0 = floor nudge, 1 = ceil nudge)
# adjustment: x_first_adj, y_first_adj (1.0 or 0.0 for first step)
# params: tdx (1/dx), tdy (1/dy), dx, dy
# ---------------------------------------------------------------------------
Line := Object clone do(
    x0 ::= 0.0
    y0 ::= 0.0
    x1 ::= 0.0
    y1 ::= 0.0
    startNudgeX ::= 0
    startNudgeY ::= 0
    endNudgeX ::= 0
    endNudgeY ::= 0
    firstAdjX ::= 0.0
    firstAdjY ::= 0.0
    invDx ::= 0.0
    invDy ::= 0.0
    dx ::= 0.0
    dy ::= 0.0
    isVertical ::= false
    isHorizontal ::= false

    init := method(
        self invDx = 0
        self invDy = 0
        self dx = 0
        self dy = 0
    )

    with := method(start, end,
        l := self clone
        l setX0(start x)
        l setY0(start y)
        l setX1(end x)
        l setY1(end y)

        # Determine nudge and first-adj values
        # When x increases, start is floor-nudged (0), first adj is 1.0
        # When x decreases, start is ceil-nudged (1), first adj is 0.0
        if(end x >= start x,
            l setStartNudgeX(0)
            l setFirstAdjX(1.0)
        ,
            l setStartNudgeX(1)
            l setFirstAdjX(0.0)
        )

        if(end y >= start y,
            l setStartNudgeY(0)
            l setFirstAdjY(1.0)
        ,
            l setStartNudgeY(1)
            l setFirstAdjY(0.0)
        )

        # End nudge
        l setEndNudgeX(if(end x > start x, 1, 0))
        l setEndNudgeY(if(end y > start y, 1, 0))

        # Compute dx, dy and their inverses
        l setDx(end x - start x)
        l setDy(end y - start y)

        if(l dx == 0.0,
            l setInvDx(1.0e30)
            l setIsVertical(true)
        ,
            l setInvDx(1.0 / l dx)
            l setIsVertical(false)
        )

        if(l dy == 0.0,
            l setInvDy(1.0e30)
            l setIsHorizontal(true)
        ,
            l setInvDy(1.0 / l dy)
            l setIsHorizontal(false)
        )

        l
    )

    # Reposition line relative to glyph bounds. If reverse is true, swap endpoints.
    reposition := method(bounds, reverse,
        x0t := x0
        y0t := y0
        x1t := x1
        y1t := y1

        if(reverse,
            tmp := x0t; x0t = x1t; x1t = tmp
            tmp := y0t; y0t = y1t; y1t = tmp
        )

        x0t = x0t - (bounds xmin)
        y0t = y0t - (bounds ymax)
        y0t = y0t abs

        x1t = x1t - (bounds xmin)
        y1t = y1t - (bounds ymax)
        y1t = y1t abs

        Line with(Point with(x0t, y0t), Point with(x1t, y1t))
    )

    asString := method(
        "Line(#{x0},#{y0} -> #{x1},#{y1})" interpolate
    )
)
