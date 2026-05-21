# Raster.io - Scanline coverage rasterizer for fontdue
# Converts glyph line geometry into an 8-bit grayscale coverage bitmap.
# Uses an accumulation buffer with subpixel precision and produces
# a Vec<u8> of coverage values (0 = no coverage, 255 = full coverage).

Raster := Object clone

# ---------------------------------------------------------------------------
# Helper math: floor and fract from a float
# ---------------------------------------------------------------------------
intPart := method(v, v floor)

fracPart := method(v, v - (v floor))

sign := method(v, if(v > 0, 1, -1))

# ---------------------------------------------------------------------------
# FrameBuffer - the rasterization canvas
# a: accumulation buffer of f32 values, w*h elements
# w: width in pixels, h: height in pixels
# ---------------------------------------------------------------------------
FrameBuffer := Object clone do(
    width ::= 0
    height ::= 0
    buffer ::= List clone
    size ::= 0

    init := method(
        setWidth(0)
        setHeight(0)
        setBuffer(List clone)
        setSize(0)
    )

    with := method(w, h,
        fb := self clone
        fb setWidth(w)
        fb setHeight(h)
        fb setSize(w * h)
        buf := List clone
        i := 0
        while(i < fb size, buf append(0.0); i = i + 1)
        fb setBuffer(buf)
        fb
    )

    # Add coverage contribution to a pixel pair (current and next column)
    # height: vertical coverage amount, midX: horizontal subpixel position (0..1)
    addCoverage := method(index, height, midX,
        i := index floor
        if(i < 0 or i >= size, return)
        m := height * midX
        buffer atPut(i, buffer at(i) + height - m)
        if(i + 1 < size,
            buffer atPut(i + 1, buffer at(i + 1) + m)
        )
    )

    # Render a vertical-ish line segment using the scanline algorithm
    vLine := method(line, scaleX, scaleY, offsetX, offsetY,
        # Apply scale and offset to coordinates
        x0 := line x0 * scaleX + offsetX
        y0 := line y0 * scaleY + offsetY
        x1 := line x1 * scaleX + offsetX
        y1 := line y1 * scaleY + offsetY

        # Truncate to integer pixel coordinates with nudge
        startX := (x0 - line startNudgeX) floor
        startY := (y0 - line startNudgeY) floor
        endX := (x1 - line endNudgeX) floor
        endY := (y1 - line endNudgeY) floor

        # The adjusted first target y (nudged up by firstAdjY)
        startYAdj := if(line startNudgeY == 0,
            (y0 - line startNudgeY) floor,
            (y0 - line startNudgeY) floor + 1.0
        )

        sy := if(y1 > y0, 1, -1)
        yPrev := y0
        targetY := startYAdj

        index := startX + (startY * width)
        indexYInc := width * sy
        dist := (startY - endY) abs

        midX := x0 - (x0 floor)   # Fractional part

        while(dist > 0,
            dist = dist - 1
            addCoverage(index, yPrev - targetY, midX)
            index = index + indexYInc
            yPrev = targetY
            targetY = targetY + sy
        )

        addCoverage(endX + endY * width, yPrev - y1, midX)
    )

    # Render a monotonic (diagonal) line segment
    mLine := method(line, scaleX, scaleY, offsetX, offsetY,
        x0 := line x0 * scaleX + offsetX
        y0 := line y0 * scaleY + offsetY
        x1 := line x1 * scaleX + offsetX
        y1 := line y1 * scaleY + offsetY

        startX := (x0 - line startNudgeX) floor
        startY := (y0 - line startNudgeY) floor
        endX := (x1 - line endNudgeX) floor
        endY := (y1 - line endNudgeY) floor

        # Adjusted first target
        startXAdj := if(line startNudgeX == 0,
            (x0 - line startNudgeX) floor,
            (x0 - line startNudgeX) floor + 1.0
        )
        startYAdj := if(line startNudgeY == 0,
            (y0 - line startNudgeY) floor,
            (y0 - line startNudgeY) floor + 1.0
        )

        sx := if(line dx > 0, 1, -1)
        sy := if(line dy > 0, 1, -1)

        # Parametric distances to first grid crossing
        tmx := line invDx * (startXAdj - x0)
        tmy := line invDy * (startYAdj - y0)

        targetX := startXAdj
        targetY := startYAdj

        xPrev := x0
        yPrev := y0

        index := startX + (startY * width)
        indexXInc := sx
        indexYInc := width * sy

        dist := (startX - endX) abs + (startY - endY) abs

        while(dist > 0,
            dist = dist - 1

            prevIndex := index
            yNext := 0.0
            xNext := 0.0

            if(tmx < tmy,
                yNext = tmx * line dy + y0
                xNext = targetX
                tmx = tmx + (line invDx abs)
                targetX = targetX + sx
                index = index + indexXInc
            ,
                yNext = targetY
                xNext = tmy * line dx + x0
                tmy = tmy + (line invDy abs)
                targetY = targetY + sy
                index = index + indexYInc
            )

            addCoverage(prevIndex, yPrev - yNext,
                ((xPrev + xNext) / 2.0) - (((xPrev + xNext) / 2.0) floor))
            xPrev = xNext
            yPrev = yNext
        )

        addCoverage(endX + endY * width, yPrev - y1,
            ((xPrev + x1) / 2.0) - (((xPrev + x1) / 2.0) floor))
    )

    # Convert accumulation buffer to 8-bit coverage bitmap
    # Clamps values to [0.0, 1.0], scales to [0, 255]
    getBitmap := method(
        bitmap := Sequence clone
        for(i, 0, size - 1,
            v := buffer at(i)
            # Clamp to [0.0, 1.0]
            if(v < 0.0, v = 0.0)
            if(v > 1.0, v = 1.0)
            # Scale to 0-255 and append as byte value
            b := (v * 255.0) round
            bitmap append(b)
        )
        bitmap
    )
)

# ---------------------------------------------------------------------------
# GlyphRaster - main rasterization entry point
# ---------------------------------------------------------------------------
GlyphRaster := Object clone do(
    # Rasterize a glyph's line geometry and return (GlyphMetrics, bitmap)
    rasterize := method(vLines, mLines, w, h, scaleX, scaleY, offsetX, offsetY,
        fb := FrameBuffer with(w, h)

        for(i, 0, vLines size - 1,
            fb vLine(vLines at(i), scaleX, scaleY, offsetX, offsetY)
        )

        for(i, 0, mLines size - 1,
            fb mLine(mLines at(i), scaleX, scaleY, offsetX, offsetY)
        )

        fb getBitmap
    )

    # Rasterize with subpixel sampling (3x horizontal resolution)
    rasterizeSubpixel := method(vLines, mLines, w, h, scale, offsetX, offsetY,
        rasterize(vLines, mLines, w * 3, h, scale * 3.0, scale, offsetX, offsetY)
    )
)
