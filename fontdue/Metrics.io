# Metrics.io - Layout and rendering metrics for fontdue
# OutlineBounds, Metrics, LineMetrics, GlyphRasterConfig, GlyphPosition

Metrics := Object clone

# ---------------------------------------------------------------------------
# OutlineBounds - bounding box of a glyph's outline in subpixels
# ---------------------------------------------------------------------------
OutlineBounds := Object clone do(
    xmin ::= 0.0
    ymin ::= 0.0
    width ::= 0.0
    height ::= 0.0

    init := method(
        setXmin(0.0)
        setYmin(0.0)
        setWidth(0.0)
        setHeight(0.0)
    )

    with := method(nxmin, nymin, nwidth, nheight,
        b := self clone
        b setXmin(nxmin)
        b setYmin(nymin)
        b setWidth(nwidth)
        b setHeight(nheight)
        b
    )

    scale := method(s,
        OutlineBounds with(xmin * s, ymin * s, width * s, height * s)
    )

    asString := method(
        "OutlineBounds(xmin=#{xmin}, ymin=#{ymin}, w=#{width}, h=#{height})" interpolate
    )
)

# ---------------------------------------------------------------------------
# GlyphMetrics - sizing and positioning metadata for a glyph at a fixed scale
# ---------------------------------------------------------------------------
GlyphMetrics := Object clone do(
    xmin ::= 0
    ymin ::= 0
    width ::= 0
    height ::= 0
    advanceWidth ::= 0.0
    advanceHeight ::= 0.0
    bounds ::= OutlineBounds clone

    init := method(
        setXmin(0)
        setYmin(0)
        setWidth(0)
        setHeight(0)
        setAdvanceWidth(0.0)
        setAdvanceHeight(0.0)
        setBounds(OutlineBounds clone)
    )

    with := method(nxmin, nymin, nwidth, nheight, nadvW, nadvH, nbounds,
        m := self clone
        m setXmin(nxmin)
        m setYmin(nymin)
        m setWidth(nwidth)
        m setHeight(nheight)
        m setAdvanceWidth(nadvW)
        m setAdvanceHeight(nadvH)
        m setBounds(nbounds)
        m
    )

    asString := method(
        "GlyphMetrics(xmin=#{xmin}, ymin=#{ymin}, w=#{width}, h=#{height}, adv=#{advanceWidth})" interpolate
    )
)

# ---------------------------------------------------------------------------
# LineMetrics - line positioning metrics (ascent, descent, line gap)
# ---------------------------------------------------------------------------
LineMetrics := Object clone do(
    ascent ::= 0.0
    descent ::= 0.0
    lineGap ::= 0.0
    newLineSize ::= 0.0

    init := method(
        setAscent(0.0)
        setDescent(0.0)
        setLineGap(0.0)
        setNewLineSize(0.0)
    )

    with := method(nascent, ndescent, nlineGap,
        m := self clone
        m setAscent(nascent)
        m setDescent(ndescent)
        m setLineGap(nlineGap)
        m setNewLineSize(nascent - ndescent + nlineGap)
        m
    )

    scale := method(s,
        LineMetrics with(ascent * s, descent * s, lineGap * s)
    )

    asString := method(
        "LineMetrics(asc=#{ascent}, desc=#{descent}, gap=#{lineGap}, newLine=#{newLineSize})" interpolate
    )
)

# ---------------------------------------------------------------------------
# GlyphRasterConfig - hashable key for rasterization caching
# ---------------------------------------------------------------------------
GlyphRasterConfig := Object clone do(
    glyphIndex ::= 0
    px ::= 0.0
    fontHash ::= 0

    init := method(
        setGlyphIndex(0)
        setPx(0.0)
        setFontHash(0)
    )

    with := method(nindex, npx, nhash,
        c := self clone
        c setGlyphIndex(nindex)
        c setPx(npx)
        c setFontHash(nhash)
        c
    )

    hash := method(
        glyphIndex * 31 + (px * 100) round + fontHash * 1103
    )

    equals := method(other,
        glyphIndex == (other glyphIndex) and px == (other px) and fontHash == (other fontHash)
    )

    asString := method(
        "GlyphRasterConfig(idx=#{glyphIndex}, px=#{px})" interpolate
    )
)

# ---------------------------------------------------------------------------
# GlyphPosition - a positioned, scaled glyph in layout space
# ---------------------------------------------------------------------------
GlyphPosition := Object clone do(
    key ::= GlyphRasterConfig clone
    fontIndex ::= 0
    parent ::= 32    # char code
    x ::= 0.0
    y ::= 0.0
    width ::= 0
    height ::= 0
    byteOffset ::= 0
    charData ::= 0    # character classification
    userData ::= nil

    init := method(
        setKey(GlyphRasterConfig clone)
        setFontIndex(0)
        setParent(32)
        setX(0.0)
        setY(0.0)
        setWidth(0)
        setHeight(0)
        setByteOffset(0)
        setCharData(0)
        setUserData(nil)
    )

    with := method(nkey, nfontIdx, nparent, nx, ny, nw, nh, nbyteOff, ncharData, nuserData,
        p := self clone
        p setKey(nkey)
        p setFontIndex(nfontIdx)
        p setParent(nparent)
        p setX(nx)
        p setY(ny)
        p setWidth(nw)
        p setHeight(nh)
        p setByteOffset(nbyteOff)
        p setCharData(ncharData)
        p setUserData(nuserData)
        p
    )

    asString := method(
        "GlyphPosition('#{(parent asCharacter)}' at #{x}, #{y} #{width}x#{height})" interpolate
    )
)
