# Font.io - Font management and rasterization for fontdue
# The Font prototype stores glyph geometry, character-to-glyph mappings,
# and provides methods for rasterizing and measuring text.
# Includes a built-in "test font" with hand-crafted outlines for common characters.

Font := Object clone

# ---------------------------------------------------------------------------
# Glyph - stores compiled outline geometry for a single glyph
# ---------------------------------------------------------------------------
Glyph := Object clone do(
    vLines ::= List clone     # Vertical-ish line segments
    mLines ::= List clone     # Monotonic diagonal line segments
    advanceWidth ::= 0.0      # Horizontal advance (subpixels)
    advanceHeight ::= 0.0     # Vertical advance (subpixels)
    bounds ::= OutlineBounds clone  # Outline bounding box

    init := method(
        setVLines(List clone)
        setMLines(List clone)
        setAdvanceWidth(0.0)
        setAdvanceHeight(0.0)
        setBounds(OutlineBounds clone)
    )

    isEmpty := method(
        vLines size == 0 and mLines size == 0
    )
)

# ---------------------------------------------------------------------------
# FontSettings - configuration for font loading
# ---------------------------------------------------------------------------
FontSettings := Object clone do(
    collectionIndex ::= 0
    scale ::= 40.0
    loadSubstitutions ::= true

    init := method(
        setCollectionIndex(0)
        setScale(40.0)
        setLoadSubstitutions(true)
    )
)

# ---------------------------------------------------------------------------
# Font - the main font object
# ---------------------------------------------------------------------------
Font := Object clone do(
    name ::= ""
    unitsPerEm ::= 1000.0
    glyphs ::= List clone          # List of Glyph objects, indexed by glyph index
    horizontalLineMetrics ::= nil  # LineMetrics or nil
    verticalLineMetrics ::= nil    # LineMetrics or nil
    kernPairs ::= Map clone        # (left << 16 | right) -> kerning value
    settings ::= FontSettings clone
    fileHash ::= 0

    init := method(
        setName("")
        setUnitsPerEm(1000.0)
        setGlyphs(List clone)
        setHorizontalLineMetrics(nil)
        setVerticalLineMetrics(nil)
        setKernPairs(Map clone)
        setSettings(FontSettings clone)
        setFileHash(0)
    )

    # Calculate the scale factor for a given pixel size
    scaleFactor := method(px,
        px / unitsPerEm
    )

    # Get the glyph index for a character. Returns 0 (default glyph) if not found.
    # Uses direct lookup into the glyphs array since we pre-allocate all glyphs.
    lookupGlyphIndex := method(char,
        cp := if(char type == "Number", char, char asCharacter asNumber)
        if(cp >= 0 and cp < glyphs size,
            glyph := glyphs at(cp)
            if(glyph != nil,
                return cp
            )
        )
        0
    )

    # Check if the font has a glyph for the character
    hasGlyph := method(char,
        cp := if(char type == "Number", char, char asCharacter asNumber)
        if(cp >= 0 and cp < glyphs size,
            glyph := glyphs at(cp)
            glyph != nil and glyph isEmpty not
        ,
            false
        )
    )

    # Get horizontal line metrics scaled to the given pixel size
    getHorizontalLineMetrics := method(px,
        if(horizontalLineMetrics == nil, return nil)
        horizontalLineMetrics scale(scaleFactor(px))
    )

    # Get vertical line metrics scaled to the given pixel size
    getVerticalLineMetrics := method(px,
        if(verticalLineMetrics == nil, return nil)
        verticalLineMetrics scale(scaleFactor(px))
    )

    # Get kerning value for two adjacent characters at the given pixel size
    getKern := method(leftChar, rightChar, px,
        leftIdx := lookupGlyphIndex(leftChar)
        rightIdx := lookupGlyphIndex(rightChar)
        key := (leftIdx * 65536 + rightIdx) asString
        if(kernPairs hasKey(key) not, return 0.0)
        kernPairs at(key) * scaleFactor(px)
    )

    # Internal: compute raw metrics for a glyph at a given scale
    metricsRaw := method(glyph, scale,
        bounds := glyph bounds scale(scale)

        offsetX := (bounds xmin + 0.0) - (bounds xmin floor)
        offsetY := (1.0 - (1.0 - (bounds height - (bounds height floor)) - (bounds ymin - (bounds ymin floor))))

        if(offsetX < 0.0, offsetX = offsetX + 1.0)
        if(offsetY < 0.0, offsetY = offsetY + 1.0)

        m := GlyphMetrics clone
        m setXmin(bounds xmin floor)
        m setYmin(bounds ymin floor)
        m setWidth((bounds width + offsetX) ceil)
        m setHeight((bounds height + offsetY) ceil)
        m setAdvanceWidth(scale * glyph advanceWidth)
        m setAdvanceHeight(scale * glyph advanceHeight)
        m setBounds(bounds)

        # Return metrics, offsetX, offsetY as list
        list(m, offsetX, offsetY)
    )

    # Get layout metrics for a character at a given pixel size
    metrics := method(char, px,
        index := lookupGlyphIndex(char)
        metricsIndexed(index, px)
    )

    # Get layout metrics for a glyph index at a given pixel size
    metricsIndexed := method(index, px,
        if(px <= 0.0, return GlyphMetrics clone)
        glyph := glyphs at(index)
        if(glyph == nil, return GlyphMetrics clone)
        raw := metricsRaw(glyph, scaleFactor(px))
        raw at(0)
    )

    # Rasterize a character: returns (GlyphMetrics, bitmap sequence)
    rasterize := method(char, px,
        index := lookupGlyphIndex(char)
        rasterizeIndexed(index, px)
    )

    # Rasterize a glyph index: returns (GlyphMetrics, bitmap sequence)
    rasterizeIndexed := method(index, px,
        if(px <= 0.0, return list(GlyphMetrics clone, Sequence clone))
        glyph := glyphs at(index)
        if(glyph == nil or glyph isEmpty,
            return list(GlyphMetrics clone, Sequence clone)
        )

        scale := scaleFactor(px)
        raw := metricsRaw(glyph, scale)
        metrics := raw at(0)
        offsetX := raw at(1)
        offsetY := raw at(2)

        bitmap := GlyphRaster rasterize(
            glyph vLines, glyph mLines,
            metrics width, metrics height,
            scale, scale,
            offsetX, offsetY
        )

        list(metrics, bitmap)
    )

    # Rasterize with subpixel anti-aliasing (3x horizontal resolution)
    rasterizeSubpixel := method(char, px,
        index := lookupGlyphIndex(char)
        rasterizeIndexedSubpixel(index, px)
    )

    rasterizeIndexedSubpixel := method(index, px,
        if(px <= 0.0, return list(GlyphMetrics clone, Sequence clone))
        glyph := glyphs at(index)
        if(glyph == nil or glyph isEmpty,
            return list(GlyphMetrics clone, Sequence clone)
        )

        scale := scaleFactor(px)
        raw := metricsRaw(glyph, scale)
        metrics := raw at(0)
        offsetX := raw at(1)
        offsetY := raw at(2)

        bitmap := GlyphRaster rasterizeSubpixel(
            glyph vLines, glyph mLines,
            metrics width, metrics height,
            scale, offsetX, offsetY
        )

        list(metrics, bitmap)
    )

    # Get the total number of glyphs in the font
    glyphCount := method(
        glyphs size
    )

    asString := method(
        "Font('#{name}', #{glyphs size} glyphs, #{unitsPerEm} upem)" interpolate
    )
)

# ---------------------------------------------------------------------------
# Built-in test font: a minimal sans-serif font with outlines for A-Z, a-z, 0-9
# and common punctuation. Each glyph is defined as a list of contours,
# where each contour is a list of (x, y) point pairs forming closed polygons.
# Coordinates are in font units (em = 1000).
# ---------------------------------------------------------------------------
TestFont := Object clone do(
    # Create the built-in test font with hand-crafted outlines
    create := method(
        font := Font clone
        font setName("io-fontdue-builtin")
        font setUnitsPerEm(1000.0)
        font setHorizontalLineMetrics(LineMetrics with(800.0, -200.0, 200.0))
        font setFileHash("io-fontdue-builtin" asUTF8 size)

        # Fill glyphs list with empty slots up to the max index we'll use
        maxIndex := 128
        glyphList := List clone
        for(i, 0, maxIndex, glyphList append(Glyph clone))
        font setGlyphs(glyphList)

        # Define glyphs for common characters
        # Each helper takes (char, advanceWidth, list of contours)
        # A contour is list(pairs) where pairs = list(x1, y1, x2, y2, x3, y3, ...)
        addGlyph := method(font, charCode, advance, contours,
            b := OutlineBuilder with(1.0, 1000.0)
            b setMaxArea(6.0)   # 3px * 2 * (1000/1000)

            contours foreach(contour,
                if(contour size < 4, continue)
                # First point: moveTo
                x0 := contour at(0)
                y0 := contour at(1)
                b moveTo(x0, y0)
                # Remaining points: lineTo pairs
                i := 2
                while(i < contour size,
                    b lineTo(contour at(i), contour at(i + 1))
                    i = i + 2
                )
                b closePath
            )

            result := b finalize
            glyph := Glyph clone
            glyph setVLines(result at(0))
            glyph setMLines(result at(1))
            glyph setBounds(OutlineBounds with(
                result at(2) xmin,
                result at(2) ymin,
                result at(2) width,
                result at(2) height
            ))
            glyph setAdvanceWidth(advance)

            if(charCode < font glyphs size,
                font glyphs atPut(charCode, glyph)
            )
        )

        # Helper to define a rectangular glyph
        rectOutline := method(x, y, w, h,
            list(x, y, x + w, y, x + w, y + h, x, y + h)
        )

        # Helper to define a simple triangle outline
        triOutline := method(x1, y1, x2, y2, x3, y3,
            list(x1, y1, x2, y2, x3, y3)
        )

        # A: /-\ with crossbar
        addGlyph(font, 65, 700, list(
            list(50, 0, 0, 700, 350, 700, 700, 700, 650, 0, 500, 0, 550, 380, 150, 380, 200, 0),
            list(170, 250, 530, 250, 530, 310, 170, 310)
        ))

        # B: vertical stem + two bowls
        addGlyph(font, 66, 650, list(
            list(50, 0, 50, 700, 400, 700, 550, 620, 550, 520, 450, 450, 550, 380, 550, 280, 400, 200, 450, 120, 120, 120, 50, 0),
            list(120, 200, 280, 200, 380, 250, 380, 350, 280, 400, 120, 400),
            list(120, 440, 320, 440, 420, 490, 420, 590, 320, 640, 120, 640)
        ))

        # C: simple semi-circle
        addGlyph(font, 67, 650, list(
            list(650, 100, 550, 0, 100, 0, 0, 100, 0, 600, 100, 700, 550, 700, 650, 600, 500, 600, 450, 640, 150, 640, 100, 600, 100, 100, 150, 60, 500, 60, 550, 100)
        ))

        # D: vertical stem + bowl
        addGlyph(font, 68, 700, list(
            list(50, 0, 50, 700, 300, 700, 600, 600, 650, 350, 600, 100, 300, 0),
            list(120, 60, 300, 60, 480, 130, 540, 350, 480, 570, 300, 640, 120, 640)
        ))

        # E: vertical stem + three bars
        addGlyph(font, 69, 600, list(
            list(600, 0, 50, 0, 50, 700, 600, 700, 600, 640, 120, 640, 120, 400, 500, 400, 500, 340, 120, 340, 120, 60, 600, 60)
        ))

        # F: vertical stem + two bars
        addGlyph(font, 70, 550, list(
            list(50, 0, 50, 700, 600, 700, 600, 640, 120, 640, 120, 400, 500, 400, 500, 340, 120, 340, 120, 60, 120, 0)
        ))

        # G: C with a crossbar
        addGlyph(font, 71, 700, list(
            list(650, 100, 550, 0, 100, 0, 0, 100, 0, 600, 100, 700, 550, 700, 650, 600, 500, 600, 450, 640, 150, 640, 100, 600, 100, 380, 400, 380, 400, 440, 550, 440, 550, 100, 500, 60, 150, 60, 100, 100)
        ))

        # H: two stems + crossbar
        addGlyph(font, 72, 700, list(
            list(50, 0, 50, 700, 120, 700, 120, 400, 580, 400, 580, 700, 650, 700, 650, 0, 580, 0, 580, 340, 120, 340, 120, 0)
        ))

        # I: simple stem
        addGlyph(font, 73, 300, list(
            list(100, 0, 100, 700, 200, 700, 200, 0)
        ))

        # J: stem with hook
        addGlyph(font, 74, 450, list(
            list(350, 700, 450, 700, 450, 200, 400, 60, 250, 0, 100, 0, 0, 60, 0, 150, 100, 150, 100, 100, 150, 60, 250, 60, 300, 100, 350, 200)
        ))

        # K: stem + two diagonals
        addGlyph(font, 75, 650, list(
            list(50, 0, 50, 700, 120, 700, 120, 420, 500, 700, 650, 700, 300, 450, 600, 0, 480, 0, 250, 350, 120, 230, 120, 0)
        ))

        # L: stem + bottom bar
        addGlyph(font, 76, 550, list(
            list(50, 0, 50, 700, 120, 700, 120, 60, 550, 60, 550, 0)
        ))

        # M: two diagonals
        addGlyph(font, 77, 850, list(
            list(50, 0, 50, 700, 150, 700, 425, 200, 700, 700, 800, 700, 800, 0, 730, 0, 730, 550, 450, 100, 400, 100, 120, 550, 120, 0)
        ))

        # N: two stems + diagonal
        addGlyph(font, 78, 750, list(
            list(50, 0, 50, 700, 120, 700, 120, 180, 600, 700, 700, 700, 700, 0, 630, 0, 630, 520, 150, 0)
        ))

        # O: ellipse
        addGlyph(font, 79, 750, list(
            list(375, 0, 100, 70, 0, 350, 100, 630, 375, 700, 650, 630, 750, 350, 650, 70),
            list(375, 60, 200, 110, 100, 350, 200, 590, 375, 640, 550, 590, 650, 350, 550, 110)
        ))

        # P: stem + top bowl
        addGlyph(font, 80, 650, list(
            list(50, 0, 50, 700, 400, 700, 580, 640, 650, 530, 580, 420, 400, 360, 120, 360, 120, 0),
            list(120, 420, 400, 420, 500, 470, 540, 530, 500, 590, 400, 640, 120, 640)
        ))

        # Q: O with tail
        addGlyph(font, 81, 750, list(
            list(375, 0, 100, 70, 0, 350, 100, 630, 375, 700, 650, 630, 750, 350, 650, 70),
            list(375, 60, 200, 110, 100, 350, 200, 590, 375, 640, 550, 590, 650, 350, 550, 110),
            list(500, 150, 750, -100, 650, -100, 520, 50)
        ))

        # R: P + leg
        addGlyph(font, 82, 650, list(
            list(50, 0, 50, 700, 400, 700, 580, 640, 650, 530, 580, 420, 400, 360, 120, 360, 120, 0),
            list(120, 420, 400, 420, 500, 470, 540, 530, 500, 590, 400, 640, 120, 640),
            list(350, 360, 650, 0, 530, -50, 280, 310)
        ))

        # S: curvy shape
        addGlyph(font, 83, 600, list(
            list(550, 100, 450, 0, 150, 0, 50, 100, 50, 200, 150, 300, 450, 350, 550, 400, 600, 500, 550, 600, 450, 700, 150, 700, 50, 600),
            list(100, 100, 150, 60, 450, 60, 500, 100, 500, 180, 400, 240, 100, 290, 0, 350, 0, 450, 100, 640, 450, 640, 500, 600, 500, 500, 400, 440, 100, 390, 50, 350, 50, 250)
        ))

        # T: top bar + stem
        addGlyph(font, 84, 650, list(
            list(0, 640, 0, 700, 650, 700, 650, 640, 380, 640, 380, 0, 270, 0, 270, 640)
        ))

        # U: two stems + bottom curve
        addGlyph(font, 85, 700, list(
            list(50, 700, 50, 250, 100, 70, 350, 0, 600, 70, 650, 250, 650, 700, 580, 700, 580, 250, 540, 120, 350, 60, 160, 120, 120, 250, 120, 700)
        ))

        # V: two diagonals
        addGlyph(font, 86, 700, list(
            list(0, 700, 100, 700, 350, 100, 600, 700, 700, 700, 380, 0, 320, 0)
        ))

        # W: four diagonals
        addGlyph(font, 87, 950, list(
            list(0, 700, 100, 700, 240, 100, 350, 500, 475, 100, 600, 500, 710, 700, 810, 700, 630, 0, 560, 0, 475, 380, 390, 0, 320, 0)
        ))

        # X: two crossed diagonals
        addGlyph(font, 88, 650, list(
            list(0, 700, 120, 700, 325, 420, 530, 700, 650, 700, 370, 350, 650, 0, 530, 0, 325, 280, 120, 0, 0, 0, 280, 350)
        ))

        # Y: top V + stem
        addGlyph(font, 89, 650, list(
            list(0, 700, 120, 700, 325, 420, 530, 700, 650, 700, 380, 300, 380, 0, 270, 0, 270, 300)
        ))

        # Z: two bars + diagonal
        addGlyph(font, 90, 600, list(
            list(0, 700, 600, 700, 600, 640, 120, 640, 600, 60, 600, 0, 0, 0, 0, 60, 480, 60, 0, 640)
        ))

        # a-z (lowercase at ASCII 97-122)
        # a: bowl + stem
        addGlyph(font, 97, 550, list(
            list(500, 0, 500, 500, 450, 440, 350, 420, 200, 420, 100, 460, 50, 540, 50, 620, 150, 700, 450, 700, 550, 640, 550, 560, 500, 500),
            list(100, 540, 150, 480, 250, 480, 500, 560, 500, 560, 480, 600, 200, 600, 100, 580, 100, 560, 100, 540)
        ))

        # b: stem + bowl
        addGlyph(font, 98, 600, list(
            list(50, 0, 50, 700, 120, 700, 120, 500, 250, 500),
            list(250, 500, 200, 420, 150, 400, 550, 400, 550, 640, 450, 700, 150, 700, 50, 640, 50, 560, 150, 500),
            list(120, 460, 200, 460, 450, 460, 450, 600, 150, 600, 120, 580)
        ))

        # c: open bowl
        addGlyph(font, 99, 500, list(
            list(500, 440, 450, 400, 250, 400, 100, 460, 50, 540, 100, 620, 250, 680, 450, 680, 500, 640),
            list(100, 540, 150, 480, 250, 480, 450, 520, 450, 600, 250, 600, 150, 580, 100, 540)
        ))

        # d: bowl + stem
        addGlyph(font, 100, 600, list(
            list(550, 0, 550, 700, 480, 700, 480, 500, 350, 500),
            list(350, 500, 400, 420, 450, 400, 50, 400, 50, 640, 150, 700, 450, 700, 550, 640, 550, 560, 450, 500),
            list(480, 460, 400, 460, 150, 460, 150, 600, 450, 600, 480, 580)
        ))

        # e: bowl with bar
        addGlyph(font, 101, 550, list(
            list(500, 400, 500, 540, 100, 540, 150, 560, 100, 560, 50, 560, 50, 640, 150, 700, 450, 700, 550, 640, 550, 460, 400, 400),
            list(500, 440, 450, 400, 250, 400, 100, 480, 100, 560),
            list(100, 520, 500, 520, 450, 600, 250, 600, 100, 580, 100, 540)
        ))

        # f: top curve + stem
        addGlyph(font, 102, 350, list(
            list(300, 700, 350, 700, 350, 680, 350, 500, 400, 500, 400, 440, 350, 440, 350, 0, 250, 0, 250, 440, 50, 440, 50, 500, 250, 500, 250, 680, 200, 700),
            list(100, 700, 130, 740, 200, 760, 300, 760, 370, 700)
        ))

        # g: bowl + descender
        addGlyph(font, 103, 550, list(
            list(500, 400, 100, 400, 50, 560, 100, 700, 250, 700, 500, 640, 500, 400, 500, 100, 400, -200, 150, -250, 50, -200, 100, -150, 150, -190, 400, -140, 450, -50, 450, 100),
            list(100, 540, 150, 480, 250, 480, 450, 560, 450, 640, 200, 640, 100, 600, 100, 540)
        ))

        # h: stem + shoulder
        addGlyph(font, 104, 600, list(
            list(50, 0, 50, 700, 120, 700, 120, 500, 250, 500),
            list(250, 500, 200, 420, 150, 400, 550, 400, 550, 0, 480, 0, 480, 460, 150, 460, 120, 420)
        ))

        # i: dot + stem
        addGlyph(font, 105, 300, list(
            list(100, 0, 100, 500, 200, 500, 200, 0),
            list(100, 650, 100, 750, 200, 750, 200, 650)
        ))

        # j: dot + stem + hook
        addGlyph(font, 106, 300, list(
            list(100, -200, 100, 500, 200, 500, 200, -150, 150, -200, 50, -200, 0, -150, 50, -150, 100, -100),
            list(100, 650, 100, 750, 200, 750, 200, 650)
        ))

        # k: stem + diagonal
        addGlyph(font, 107, 550, list(
            list(50, 0, 50, 700, 120, 700, 120, 320, 400, 500, 550, 500, 320, 330, 500, 0, 400, 0, 250, 260, 120, 160, 120, 0)
        ))

        # l: simple stem
        addGlyph(font, 108, 300, list(
            list(100, 0, 100, 700, 200, 700, 200, 0)
        ))

        # m: two shoulders
        addGlyph(font, 109, 900, list(
            list(50, 0, 50, 500, 120, 500, 120, 460, 250, 460),
            list(250, 460, 200, 420, 150, 400, 400, 400, 450, 460),
            list(450, 460, 450, 0, 520, 0, 520, 460, 650, 460),
            list(650, 460, 600, 420, 550, 400, 850, 400, 850, 0, 780, 0, 780, 420, 520, 420),
            list(120, 420, 200, 420, 400, 420, 400, 460, 200, 460)
        ))

        # n: single shoulder
        addGlyph(font, 110, 600, list(
            list(50, 0, 50, 500, 120, 500, 120, 460, 250, 460),
            list(250, 460, 200, 420, 150, 400, 550, 400, 550, 0, 480, 0, 480, 460, 150, 460, 120, 420)
        ))

        # o: bowl
        addGlyph(font, 111, 550, list(
            list(275, 400, 100, 460, 50, 540, 100, 620, 275, 680, 450, 620, 500, 540, 450, 460),
            list(275, 460, 200, 480, 100, 540, 200, 600, 275, 620, 350, 600, 450, 540, 350, 480)
        ))

        # p: stem + descender bowl
        addGlyph(font, 112, 600, list(
            list(50, -200, 50, 500, 200, 500),
            list(250, 500, 200, 420, 150, 400, 550, 400, 550, 640, 450, 700, 150, 700, 50, 640, 50, 560, 150, 500),
            list(120, 460, 200, 460, 450, 460, 450, 600, 150, 600, 120, 580)
        ))

        # q: stem + descender bowl
        addGlyph(font, 113, 600, list(
            list(550, -200, 550, 500, 400, 500),
            list(350, 500, 400, 420, 450, 400, 50, 400, 50, 640, 150, 700, 450, 700, 550, 640, 550, 560, 450, 500),
            list(480, 460, 400, 460, 150, 460, 150, 600, 450, 600, 480, 580)
        ))

        # r: stem + shoulder flag
        addGlyph(font, 114, 400, list(
            list(50, 0, 50, 500, 120, 500, 120, 460, 250, 460),
            list(250, 460, 200, 420, 150, 400, 350, 400, 400, 440, 400, 460, 120, 420, 120, 460)
        ))

        # s: curvy
        addGlyph(font, 115, 500, list(
            list(450, 440, 350, 400, 150, 400, 50, 440, 50, 520, 150, 580, 350, 580, 450, 620, 500, 680, 400, 680, 100, 680, 50, 640),
            list(100, 520, 150, 460, 350, 460, 400, 500, 400, 540, 350, 560, 150, 560, 100, 580, 100, 600, 150, 640, 400, 640, 450, 620, 450, 580, 400, 540)
        ))

        # t: cross + stem
        addGlyph(font, 116, 350, list(
            list(120, 100, 120, 640, 50, 640, 50, 700, 350, 700, 350, 640, 280, 640, 280, 100, 350, 100, 350, 40, 280, 40, 120, 40, 50, 40, 50, 100)
        ))

        # u: two stems + bottom curve
        addGlyph(font, 117, 600, list(
            list(50, 500, 50, 250, 100, 70, 250, 0, 450, 70, 550, 250, 550, 500, 480, 500, 480, 250, 450, 120, 250, 60, 120, 120, 120, 500)
        ))

        # v: two diagonals
        addGlyph(font, 118, 550, list(
            list(0, 500, 100, 500, 275, 100, 450, 500, 550, 500, 310, 0, 240, 0)
        ))

        # w: four small diagonals
        addGlyph(font, 119, 800, list(
            list(0, 500, 80, 500, 190, 100, 270, 400, 400, 100, 530, 400, 610, 500, 690, 500, 550, 0, 480, 0, 400, 280, 320, 0, 250, 0)
        ))

        # x: crossed diagonals
        addGlyph(font, 120, 550, list(
            list(0, 500, 100, 500, 275, 300, 450, 500, 550, 500, 310, 250, 550, 0, 450, 0, 275, 200, 100, 0, 0, 0, 240, 250)
        ))

        # y: two diagonals + descender
        addGlyph(font, 121, 550, list(
            list(0, 500, 100, 500, 275, 200, 450, 500, 550, 500, 310, 0, 240, 0, 275, -200, 150, -250, 50, -200, 100, -150, 150, -190, 240, -50),
            list(100, -150, 150, -160, 200, -120, 200, -100)
        ))

        # z: two bars + diagonal
        addGlyph(font, 122, 500, list(
            list(0, 500, 500, 500, 500, 440, 100, 440, 500, 60, 500, 0, 0, 0, 0, 60, 400, 60, 0, 440)
        ))

        # Digits 0-9 (ASCII 48-57)
        # 0
        addGlyph(font, 48, 650, list(
            list(325, 0, 100, 50, 0, 350, 100, 650, 325, 700, 550, 650, 650, 350, 550, 50),
            list(325, 60, 200, 100, 100, 350, 200, 600, 325, 640, 450, 600, 550, 350, 450, 100)
        ))

        # 1
        addGlyph(font, 49, 650, list(
            list(150, 600, 250, 640, 350, 640, 350, 0, 150, 0, 150, 60, 250, 60, 250, 580, 150, 560)
        ))

        # 2
        addGlyph(font, 50, 650, list(
            list(50, 600, 150, 700, 500, 700, 600, 600, 600, 520, 300, 250, 50, 250, 50, 310, 250, 310, 300, 370, 550, 550, 550, 640, 150, 640, 100, 600),
            list(10, 0, 10, 60, 640, 60, 640, 0)
        ))

        # 3
        addGlyph(font, 51, 650, list(
            list(50, 600, 150, 700, 500, 700, 600, 600, 600, 520, 500, 450, 350, 400, 500, 350, 600, 280, 600, 100, 500, 0, 150, 0, 50, 100, 50, 160, 150, 100, 200, 60, 500, 60, 540, 120, 500, 200, 350, 250, 200, 300, 50, 380, 50, 480, 150, 550, 350, 550, 500, 500, 520, 600, 150, 600, 100, 560)
        ))

        # 4
        addGlyph(font, 52, 650, list(
            list(400, 0, 400, 250, 0, 250, 0, 310, 420, 700, 520, 700, 550, 310, 650, 310, 650, 250, 550, 250, 550, 0),
            list(450, 310, 450, 250, 100, 250, 450, 620)
        ))

        # 5
        addGlyph(font, 53, 650, list(
            list(580, 640, 580, 700, 20, 700, 20, 640, 55, 640, 100, 380, 200, 450, 350, 450, 500, 370, 580, 270, 600, 100, 500, 0, 150, 0, 50, 100, 50, 160, 150, 100, 200, 60, 500, 60, 540, 130, 500, 280, 350, 380, 200, 380, 70, 380)
        ))

        # 6
        addGlyph(font, 54, 650, list(
            list(550, 600, 600, 500, 550, 400, 100, 380, 100, 140, 200, 0, 500, 0, 600, 100, 600, 160, 500, 100, 400, 60, 200, 60, 100, 200, 100, 480),
            list(325, 0, 100, 50, 0, 350, 100, 550, 325, 600, 500, 550, 600, 450, 550, 380, 100, 380, 100, 440, 550, 440, 550, 600),
            list(325, 60, 200, 100, 100, 350, 200, 500, 325, 540, 450, 500, 500, 440, 500, 380, 100, 380, 100, 350)
        ))

        # 7
        addGlyph(font, 55, 650, list(
            list(0, 640, 0, 700, 650, 700, 650, 640, 200, 0, 100, 0, 480, 550, 100, 550, 100, 610, 530, 610)
        ))

        # 8
        addGlyph(font, 56, 650, list(
            list(325, 0, 100, 70, 0, 200, 100, 320, 200, 380, 100, 430, 0, 550, 100, 630, 325, 700, 550, 630, 650, 550, 550, 430, 450, 380, 550, 320, 650, 200, 550, 70),
            list(325, 60, 200, 110, 100, 200, 200, 280, 325, 320, 450, 280, 550, 200, 450, 110),
            list(325, 380, 200, 430, 100, 550, 200, 600, 325, 640, 450, 600, 550, 550, 450, 430)
        ))

        # 9
        addGlyph(font, 57, 650, list(
            list(100, 100, 50, 200, 100, 300, 550, 320, 550, 560, 450, 700, 150, 700, 50, 600, 50, 540, 150, 600, 250, 640, 450, 640, 550, 500, 550, 220),
            list(325, 700, 550, 650, 650, 350, 550, 150, 325, 100, 150, 150, 50, 250, 100, 320, 550, 320, 550, 260, 100, 260, 100, 100),
            list(325, 640, 450, 600, 550, 350, 450, 200, 325, 160, 200, 200, 150, 260, 150, 320, 550, 320, 550, 350)
        ))

        # Space
        addGlyph(font, 32, 300, list())

        # Period
        addGlyph(font, 46, 300, list(
            list(100, 0, 100, 100, 200, 100, 200, 0)
        ))

        # Comma
        addGlyph(font, 44, 300, list(
            list(100, -100, 50, -200, 150, -200, 200, -100, 200, 0, 100, 0)
        ))

        # Exclamation
        addGlyph(font, 33, 300, list(
            list(100, 0, 100, 100, 200, 100, 200, 0),
            list(100, 250, 100, 700, 200, 700, 200, 250)
        ))

        # Question mark
        addGlyph(font, 63, 600, list(
            list(250, 700, 400, 700, 550, 600, 550, 480, 350, 380, 300, 300, 300, 200, 300, 160, 350, 120, 500, 120, 500, 60, 300, 60, 250, 100, 150, 200, 150, 340, 350, 500, 450, 560, 450, 620, 300, 640),
            list(250, 0, 250, 100, 350, 100, 350, 0)
        ))

        # Dash/hyphen
        addGlyph(font, 45, 400, list(
            list(50, 280, 50, 340, 350, 340, 350, 280)
        ))

        # Newline (control, no visible glyph)
        addGlyph(font, 10, 0, list())

        font
    )
)
