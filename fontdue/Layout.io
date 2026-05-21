# Layout.io - Text layout engine for fontdue
# Handles positioning of glyphs along a line, line wrapping, and alignment.
# Pure function of font data and layout settings -> positioned glyphs.
# Supports horizontal text layout with word/letter wrapping, alignment,
# and multi-font text styling.

Layout := Object clone

# ---------------------------------------------------------------------------
# Enums as prototype singletons
# ---------------------------------------------------------------------------
CoordinateSystem := Object clone do(
    PositiveYUp ::= 0
    PositiveYDown ::= 1
)

HorizontalAlign := Object clone do(
    Left ::= 0
    Center ::= 1
    Right ::= 2
)

VerticalAlign := Object clone do(
    Top ::= 0
    Middle ::= 1
    Bottom ::= 2
)

WrapStyle := Object clone do(
    Word ::= 0
    Letter ::= 1
)

# ---------------------------------------------------------------------------
# LayoutSettings - configuration for text layout
# ---------------------------------------------------------------------------
LayoutSettings := Object clone do(
    x ::= 0.0
    y ::= 0.0
    maxWidth ::= nil
    maxHeight ::= nil
    horizontalAlign ::= HorizontalAlign Left
    verticalAlign ::= VerticalAlign Top
    lineHeight ::= 1.0
    wrapStyle ::= WrapStyle Word
    wrapHardBreaks ::= true

    init := method(
        setX(0.0)
        setY(0.0)
        setMaxWidth(nil)
        setMaxHeight(nil)
        setHorizontalAlign(HorizontalAlign Left)
        setVerticalAlign(VerticalAlign Top)
        setLineHeight(1.0)
        setWrapStyle(WrapStyle Word)
        setWrapHardBreaks(true)
    )
)

# ---------------------------------------------------------------------------
# TextStyle - a segment of text with associated font and scale
# ---------------------------------------------------------------------------
TextStyle := Object clone do(
    text ::= ""
    px ::= 16.0
    fontIndex ::= 0
    userData ::= nil

    init := method(
        setText("")
        setPx(16.0)
        setFontIndex(0)
        setUserData(nil)
    )

    with := method(ntext, npx, nfontIndex,
        s := self clone
        s setText(ntext)
        s setPx(npx)
        s setFontIndex(nfontIndex)
        s setUserData(nil)
        s
    )

    withData := method(ntext, npx, nfontIndex, nuserData,
        s := self clone
        s setText(ntext)
        s setPx(npx)
        s setFontIndex(nfontIndex)
        s setUserData(nuserData)
        s
    )
)

# ---------------------------------------------------------------------------
# LinePosition - metrics about a positioned line
# ---------------------------------------------------------------------------
LinePosition := Object clone do(
    baselineY ::= 0.0
    padding ::= 0.0
    maxAscent ::= 0.0
    minDescent ::= 0.0
    maxLineGap ::= 0.0
    maxNewLineSize ::= 0.0
    glyphStart ::= 0
    glyphEnd ::= 0

    init := method(
        setBaselineY(0.0)
        setPadding(0.0)
        setMaxAscent(0.0)
        setMinDescent(0.0)
        setMaxLineGap(0.0)
        setMaxNewLineSize(0.0)
        setGlyphStart(0)
        setGlyphEnd(0)
    )
)

# ---------------------------------------------------------------------------
# CharClass - character classification for layout
# ---------------------------------------------------------------------------
CharClass := Object clone

CharClass classify := method(char,
    # char can be a number (codepoint) or an Io character
    cp := char
    if(cp type != "Number",
        cp = char asCharacter asNumber
    )

    # Space characters
    if(cp == 32 or cp == 9 or cp == 160,
        return "space"
    )

    # Hard breaks
    if(cp == 10 or cp == 13,
        return "hard_break"
    )

    # Word-breaking punctuation
    if(cp == 45, return "hyphen")    # -
    if(cp == 46, return "punct")     # .
    if(cp == 44, return "punct")     # ,
    if(cp == 33, return "punct")     # !
    if(cp == 63, return "punct")     # ?
    if(cp == 59, return "punct")     # ;
    if(cp == 58, return "punct")     # :

    "char"
)

CharClass isSpace := method(char,
    CharClass classify(char) == "space"
)

CharClass isHardBreak := method(char,
    CharClass classify(char) == "hard_break"
)

# ---------------------------------------------------------------------------
# TextLayout - the main layout engine
# Builds glyph positions from text + fonts + settings.
# Immutable-style: layout() returns new result data.
# ---------------------------------------------------------------------------
TextLayout := Object clone do(
    fonts ::= List clone
    glyphs ::= List clone        # Intermediate glyph positions
    output ::= List clone        # Final positioned glyphs
    lines ::= List clone         # Line metrics
    settings ::= LayoutSettings clone
    flip ::= false               # PositiveYDown if true
    currentX ::= 0.0
    currentAscent ::= 0.0
    currentDescent ::= 0.0
    currentLineGap ::= 0.0
    currentNewLine ::= 0.0
    lineStartX ::= 0.0
    totalHeight ::= 0.0

    init := method(
        setFonts(List clone)
        setGlyphs(List clone)
        setOutput(List clone)
        setLines(List clone)
        setSettings(LayoutSettings clone)
        setFlip(false)
        setCurrentX(0.0)
        setCurrentAscent(0.0)
        setCurrentDescent(0.0)
        setCurrentLineGap(0.0)
        setCurrentNewLine(0.0)
        setLineStartX(0.0)
        setTotalHeight(0.0)
    )

    with := method(coordinateSystem,
        tl := self clone
        if(coordinateSystem == CoordinateSystem PositiveYDown,
            tl setFlip(true)
        )
        tl
    )

    # Reset the layout with new settings, clearing previous text
    reset := method(newSettings,
        setSettings(newSettings)
        setCurrentX(newSettings x)
        setLineStartX(newSettings x)
        setGlyphs(List clone)
        setOutput(List clone)
        setLines(List clone)
        lines append(LinePosition clone)
        self
    )

    # Append a text segment to the layout
    append := method(style,
        if(style text == "" or style text == nil, return self)

        font := fonts at(style fontIndex)
        if(font == nil, return self)

        # Update current line metrics from font's line metrics
        lm := font getHorizontalLineMetrics(style px)
        if(lm != nil,
            setCurrentAscent(lm ascent ceil)
            setCurrentDescent(lm descent ceil)
            setCurrentLineGap(lm lineGap ceil)
            setCurrentNewLine(lm newLineSize ceil)

            lastLine := lines at(lines size - 1)
            if(currentAscent > lastLine maxAscent,
                lastLine setMaxAscent(currentAscent)
            )
            if(currentDescent < lastLine minDescent,
                lastLine setMinDescent(currentDescent)
            )
            if(currentLineGap > lastLine maxLineGap,
                lastLine setMaxLineGap(currentLineGap)
            )
            if(currentNewLine > lastLine maxNewLineSize,
                lastLine setMaxNewLineSize(currentNewLine)
            )
        )

        maxW := if(settings maxWidth == nil, 1.0e30, settings maxWidth)
        byteOff := 0
        text := style text

        while(byteOff < text size,
            # Read one character (handle UTF-8 multi-byte)
            charByte := text at(byteOff)
            charCode := charByte asNumber
            charWide := 1

            # Simple UTF-8 decoding
            if(charCode >= 0xC0 and charCode < 0xE0,
                # 2-byte sequence
                charCode = ((charCode & 0x1F) << 6) | ((text at(byteOff + 1) asNumber) & 0x3F)
                charWide = 2
            ,
            if(charCode >= 0xE0 and charCode < 0xF0,
                # 3-byte sequence
                charCode = ((charCode & 0x0F) << 12) | (((text at(byteOff + 1) asNumber) & 0x3F) << 6) | ((text at(byteOff + 2) asNumber) & 0x3F)
                charWide = 3
            ,
            if(charCode >= 0xF0,
                # 4-byte sequence
                charCode = ((charCode & 0x07) << 18) | (((text at(byteOff + 1) asNumber) & 0x3F) << 12) | (((text at(byteOff + 2) asNumber) & 0x3F) << 6) | ((text at(byteOff + 3) asNumber) & 0x3F)
                charWide = 4
            )))

            prevByteOff := byteOff
            byteOff = byteOff + charWide

            cls := CharClass classify(charCode)

            # Handle hard newlines
            if(cls == "hard_break" and settings wrapHardBreaks,
                self finishLine
                self startNewLine
                continue
            )

            # Handle spaces
            if(cls == "space",
                metrics := font metricsIndexed(0, style px)
                advance := metrics advanceWidth ceil
                currentX = currentX + advance
                continue
            )

            glyphIndex := font lookupGlyphIndex(charCode)
            metrics := font metricsIndexed(glyphIndex, style px)
            advance := metrics advanceWidth ceil

            # Check if we need to wrap
            if((currentX - lineStartX + advance) > maxW and (glyphs size > 0),
                self finishLine
                self startNewLine
                # Reset: if word-wrap and at space boundary, fine
                # If letter-wrap, just continue
            )

            yPos := if(flip,
                (-(metrics bounds height) - (metrics bounds ymin)) floor
            ,
                metrics bounds ymin floor
            )

            key := GlyphRasterConfig with(glyphIndex, style px, font fileHash)
            gp := GlyphPosition clone
            gp setKey(key)
            gp setFontIndex(style fontIndex)
            gp setParent(charCode)
            gp setX((currentX + metrics bounds xmin) floor)
            gp setY(yPos)
            gp setWidth(metrics width)
            gp setHeight(metrics height)
            gp setByteOffset(prevByteOff)
            gp setCharData(0)
            gp setUserData(style userData)

            glyphs append(gp)
            currentX = currentX + advance
        )

        # Update last line's end glyph index
        lastLine := lines at(lines size - 1)
        if(glyphs size > 0,
            lastLine setGlyphEnd(glyphs size - 1)
        )
        lastLine setPadding(maxW - (currentX - lineStartX))

        self finalizePositions
    )

    # Finalize line: record padding
    finishLine := method(
        maxW := if(settings maxWidth == nil, 1.0e30, settings maxWidth)
        lastLine := lines at(lines size - 1)
        if(glyphs size > 0,
            lastLine setGlyphEnd(glyphs size - 1)
        )
        lastLine setPadding(maxW - (currentX - lineStartX))
        totalHeight = totalHeight + lastLine maxNewLineSize * settings lineHeight
        self
    )

    # Start a new line
    startNewLine := method(
        setCurrentX(lineStartX)
        newLine := LinePosition clone
        newLine setMaxAscent(currentAscent)
        newLine setMinDescent(currentDescent)
        newLine setMaxLineGap(currentLineGap)
        newLine setMaxNewLineSize(currentNewLine)
        newLine setGlyphStart(glyphs size)
        newLine setGlyphEnd(0)
        lines append(newLine)
        self
    )

    # Second pass: compute final positions with alignment
    finalizePositions := method(
        if(glyphs size == 0, return self)

        setOutput(List clone)
        dir := if(flip, -1.0, 1.0)
        maxH := if(settings maxHeight == nil, 0.0, settings maxHeight)

        # Vertical alignment factor
        vAlign := 0.0
        if(settings maxHeight != nil,
            if(settings verticalAlign == VerticalAlign Middle, vAlign = 0.5)
            if(settings verticalAlign == VerticalAlign Bottom, vAlign = 1.0)
        )

        baselineY := settings y - dir * ((maxH - totalHeight) * vAlign) floor
        idx := 0

        lines foreach(line,
            # Horizontal alignment factor
            hAlign := 0.0
            if(settings maxWidth != nil,
                if(settings horizontalAlign == HorizontalAlign Center, hAlign = 0.5)
                if(settings horizontalAlign == HorizontalAlign Right, hAlign = 1.0)
            )

            xPadding := settings x - lineStartX + (line padding * hAlign) floor
            baselineY = baselineY - dir * line maxAscent
            line setBaselineY(baselineY)

            while(idx <= line glyphEnd and idx < glyphs size,
                gp := glyphs at(idx)
                newX := gp x + xPadding
                newY := gp y + baselineY
                gp setX(newX)
                gp setY(newY)
                output append(gp)
                idx = idx + 1
            )

            baselineY = baselineY - dir * (line maxNewLineSize * settings lineHeight - line maxAscent)
        )

        self
    )

    # Get the currently laid out glyphs
    getGlyphs := method(
        output
    )

    # Get the currently computed lines
    getLines := method(
        if(glyphs size == 0, return nil)
        lines
    )

    # Get the current height of all laid out text
    height := method(
        if(lines size > 0,
            totalHeight + (lines at(lines size - 1) maxNewLineSize * settings lineHeight)
        ,
            0.0
        )
    )

    # Get the current layout settings
    getSettings := method(
        settings
    )
)
