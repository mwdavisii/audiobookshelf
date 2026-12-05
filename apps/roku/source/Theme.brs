' Shared design tokens and cover-URL helper for the Audiobookshelf UI kit.
' Every component imports this file explicitly; source/ is not auto-imported.

' Returns the cached token table for the current component scope.
Function Theme() as Object
    if m <> invalid then
        cached = m.theme
        if cached <> invalid then return cached
    end if

    tokens = {
        colors: {
            ' Canonical DESIGN.md token names.
            "bg/base": "0x232323FF"
            "surface/0": "0x1E1E1EFF"
            "surface/1": "0x333333FF"
            "surface/2": "0x444444FF"
            "hairline": "0x444444FF"
            "accent": "0x1AD691FF"
            "accent/press": "0x16B780FF"
            "on/accent": "0x0D2119FF"
            "text/primary": "0xF2F2F2FF"
            "text/secondary": "0xBBBBBBFF"
            "text/disabled": "0x666666FF"
            "focus/ring": "0x1AD691FF"
            "success": "0x4CAF50FF"
            "error": "0xFF5252FF"
            "warning": "0xFB8C00FF"
            "info": "0x2196F3FF"
            "scrim": "0x000000B8"
            "scrim/soft": "0x00000073"

            ' Convenience aliases used by component code.
            base: "0x232323FF"
            bgBase: "0x232323FF"
            surface0: "0x1E1E1EFF"
            surface1: "0x333333FF"
            surface2: "0x444444FF"
            accentPress: "0x16B780FF"
            onAccent: "0x0D2119FF"
            textPrimary: "0xF2F2F2FF"
            textSecondary: "0xBBBBBBFF"
            textDisabled: "0x666666FF"
            focusRing: "0x1AD691FF"
            scrimSoft: "0x00000073"
        }
        sizes: {
            ' Type scale (used for layout math; system fonts render approximate sizes).
            display: 45.0
            h1: 39.0
            h2: 33.0
            h3: 27.0
            body: 27.0
            "body-s": 24.0
            bodyS: 24.0
            caption: 21.0

            ' Geometry.
            margin: 60.0
            titleSafe: 87.0
            navWidth: 240.0
            navItem: 108.0
            buttonHeight: 96.0
            buttonSmall: 72.0
            fieldHeight: 96.0
            listRow: 132.0
            headerHeight: 108.0
            card: 300.0
            cardHeight: 390.0
            cardWide: 480.0
            cardWideHeight: 240.0
            detailCover: 480.0
            playerCover: 420.0
            gutter: 24.0
            gridGutter: 30.0

            ' Icon sizes.
            iconSmall: 24.0
            icon: 48.0
            iconLarge: 60.0
            iconPlayer: 60.0
        }
        radii: {
            default: 0.0
            card: 0.0
            button: 8.0
            dialog: 8.0
        }
        spacing: {
            xs: 6.0
            s: 12.0
            m: 18.0
            l: 24.0
            xl: 36.0
            xxl: 48.0
            page: 60.0
            margin: 60.0
            titleSafeExtra: 27.0
            gutter: 24.0
            gridGutter: 30.0
        }
        fonts: {
            ' Roku system-font shortcuts are fixed-size; these are the closest matches.
            display: "font:ExtraLargeSystemFont"
            h1: "font:ExtraLargeSystemFont"
            h2: "font:LargeSystemFont"
            h3: "font:LargeSystemFont"
            body: "font:MediumSystemFont"
            "body-s": "font:MediumSystemFont"
            bodyS: "font:MediumSystemFont"
            caption: "font:SmallSystemFont"
        }
    }

    if m <> invalid then m.theme = tokens
    return tokens
End Function

' Returns a 0xRRGGBBAA color string. Falls back to text/primary.
Function ThemeColor(name as String) as String
    fallback = "0xF2F2F2FF"
    if name = invalid then return fallback
    colors = Theme().colors
    if colors.DoesExist(name) then
        value = colors[name]
        if value <> invalid then return value
    end if
    return fallback
End Function

' Returns a Roku system font shortcut for a DESIGN.md type style.
Function ThemeFont(style as String) as String
    fallback = "font:MediumSystemFont"
    if style = invalid then return fallback
    fonts = Theme().fonts
    if fonts.DoesExist(style) then
        value = fonts[style]
        if value <> invalid then return value
    end if
    return fallback
End Function

' Returns the intended size in FHD pixels for a DESIGN.md size token.
Function ThemeSize(name as String) as Float
    if name = invalid then return 0.0
    sizes = Theme().sizes
    if sizes.DoesExist(name) then
        value = sizes[name]
        if value <> invalid then return value
    end if

    ' Friendly aliases for hyphenated token names.
    if name = "title-safe" then return ThemeSize("titleSafe")
    if name = "nav-width" then return ThemeSize("navWidth")
    if name = "button-height" then return ThemeSize("buttonHeight")
    if name = "button-small" then return ThemeSize("buttonSmall")
    if name = "card-wide" then return ThemeSize("cardWide")
    if name = "card-wide-height" then return ThemeSize("cardWideHeight")
    if name = "detail-cover" then return ThemeSize("detailCover")
    if name = "player-cover" then return ThemeSize("playerCover")
    if name = "grid-gutter" then return ThemeSize("gridGutter")
    if name = "body-s" then return ThemeSize("bodyS")

    return 0.0
End Function

' Public cover URL. Roku cannot decode WebP, so always request JPEG at a
' bounded width. Covers are public and do not need an access token.
Function CoverUrl(config as Object, itemId as String, width as Integer) as String
    baseUrl = ""
    if config <> invalid then
        value = config.baseUrl
        if value <> invalid and Type(value) = "String" then baseUrl = value
    end if
    while baseUrl.Len() > 0 and baseUrl.Right(1) = "/"
        baseUrl = baseUrl.Left(baseUrl.Len() - 1)
    end while

    id = itemId
    if id = invalid then id = ""

    requestedWidth = width
    if requestedWidth = invalid or requestedWidth <= 0 then requestedWidth = 300

    return baseUrl + "/api/items/" + id + "/cover?format=jpeg&width=" + requestedWidth.ToStr()
End Function
