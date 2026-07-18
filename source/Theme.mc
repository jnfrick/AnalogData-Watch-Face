using Toybox.Graphics;

// Theme = the visual identity of one dive-watch face. Given the selected
// FaceStyle (0-4) and an optional AccentColor override, buildTheme() returns a
// dictionary the view reads while rendering.
module Theme {

    // Accent override values (match resources/strings AccentColor list).
    const ACCENT_THEME  = 0;
    const ACCENT_WHITE  = 1;
    const ACCENT_RED    = 2;
    const ACCENT_ORANGE = 3;
    const ACCENT_BLUE   = 4;
    const ACCENT_GREEN  = 5;

    const LUME   = 0xE8E2CD; // warm vintage lume
    const WHITE  = 0xF2F2F2;
    const RED     = 0xC8202A;
    const ORANGE  = 0xE8641E;
    const BLUE     = 0x2E6FC4;
    const GREEN    = 0x0F7A43;
    const GREY     = 0x8A8A90;
    const DKGREY   = 0x4A4A50;

    function accentFromSetting(override, themeAccent) {
        switch (override) {
            case ACCENT_WHITE:  return WHITE;
            case ACCENT_RED:    return RED;
            case ACCENT_ORANGE: return ORANGE;
            case ACCENT_BLUE:   return BLUE;
            case ACCENT_GREEN:  return GREEN;
            default:            return themeAccent;
        }
    }

    function buildTheme(style, accentOverride) {
        var t;
        if (style == 1) {          // Submariner
            t = {
                :name => "Submariner",
                :dial => 0x08080B,
                :bezel => 0x17170C,       // faux aged bezel
                :lume => LUME,
                :hand => LUME,
                :text => WHITE,
                :dim => GREY,
                :accent => GREEN,
                :handStyle => Draw.HAND_MERCEDES,
                :markerStyle => Draw.MARK_CIRCLE,
                :lipTip => true,
                :heliumValve => false
            };
        } else if (style == 2) {   // Seamaster (modern Bond Omega)
            t = {
                :name => "Seamaster",
                :dial => 0x0A2140,
                :bezel => 0x0B1B33,
                :lume => 0xDCE6F0,
                :hand => 0xE6EEF6,
                :text => WHITE,
                :dim => 0x8FA6C4,
                :accent => RED,
                :handStyle => Draw.HAND_BROADSWORD,
                :markerStyle => Draw.MARK_CIRCLE,
                :lipTip => false,
                :heliumValve => true
            };
        } else if (style == 3) {   // Planet Ocean / No Time To Die
            t = {
                :name => "Planet Ocean",
                :dial => 0x070709,
                :bezel => 0x171719,
                :lume => LUME,
                :hand => LUME,
                :text => WHITE,
                :dim => GREY,
                :accent => ORANGE,
                :handStyle => Draw.HAND_BROADARROW,
                :markerStyle => Draw.MARK_CIRCLE,
                :lipTip => false,
                :heliumValve => false
            };
        } else if (style == 4) {   // Snowflake Diver (Tudor)
            t = {
                :name => "Snowflake",
                :dial => 0x090B10,
                :bezel => 0x161821,
                :lume => LUME,
                :hand => LUME,
                :text => WHITE,
                :dim => GREY,
                :accent => 0xF2B33A,
                :handStyle => Draw.HAND_SNOWFLAKE,
                :markerStyle => Draw.MARK_SQUARE,
                :lipTip => false,
                :heliumValve => false
            };
        } else {                   // 0 = MilSub (default hero)
            t = {
                :name => "MilSub",
                :dial => 0x060608,
                :bezel => 0x141416,
                :lume => LUME,
                :hand => LUME,
                :text => WHITE,
                :dim => GREY,
                :accent => RED,
                :handStyle => Draw.HAND_SWORD,
                :markerStyle => Draw.MARK_CIRCLE,
                :lipTip => true,
                :heliumValve => false
            };
        }
        t[:accent] = accentFromSetting(accentOverride, t[:accent]);
        return t;
    }
}
