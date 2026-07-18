using Toybox.Graphics;
using Toybox.Math;
using Toybox.Time;
using Toybox.Time.Gregorian;
using Toybox.System;

// The data complications. Each function draws one field at a fixed, eye-flow
// position. Values are gathered once by the view and passed in, so these stay
// pure drawing routines. Positions are fractions of the dial radius R, so they
// scale to every Fenix 6 screen size.
module Complications {

    const F_LABEL = Graphics.FONT_XTINY;
    const F_VALUE = Graphics.FONT_TINY;

    // --- small glyphs ---------------------------------------------------------

    function heart(dc, x, y, s, col) {
        dc.setColor(col, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x - s * 0.5, y - s * 0.15, s * 0.5);
        dc.fillCircle(x + s * 0.5, y - s * 0.15, s * 0.5);
        dc.fillPolygon([[x - s, y], [x + s, y], [x, y + s * 1.15]]);
    }

    // Half-sun over a horizon with an up/down arrow.
    function sunGlyph(dc, x, y, s, col, dialCol, rising) {
        dc.setColor(col, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x, y, s);
        dc.setColor(dialCol, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(x - s - 1, y + 1, 2 * s + 2, s + 2);
        dc.setColor(col, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(1);
        dc.drawLine(x - s * 1.5, y, x + s * 1.5, y);
        if (rising) {
            dc.fillPolygon([[x, y - s * 2.0], [x - s * 0.4, y - s * 1.5], [x + s * 0.4, y - s * 1.5]]);
        } else {
            dc.fillPolygon([[x, y + s * 1.9], [x - s * 0.4, y + s * 1.4], [x + s * 0.4, y + s * 1.4]]);
        }
    }

    // --- complications --------------------------------------------------------

    // Heart rate, right side (3 o'clock).
    function heartRate(dc, cx, cy, R, theme, hr) {
        var x = cx + R * 0.60;
        var y = cy;
        heart(dc, x, y - R * 0.12, R * 0.055, theme[:accent]);
        var str = (hr == null || hr == 0) ? "--" : hr.format("%d");
        dc.setColor(theme[:text], Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y - R * 0.02, F_VALUE, str, Graphics.TEXT_JUSTIFY_CENTER);
        dc.setColor(theme[:dim], Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y + R * 0.14, F_LABEL, "BPM", Graphics.TEXT_JUSTIFY_CENTER);
    }

    // Moon phase, left side (9 o'clock).
    function moon(dc, cx, cy, R, theme, now) {
        var x = cx - R * 0.60;
        var y = cy - R * 0.02;
        var p = MoonPhase.phase(now);
        MoonPhase.draw(dc, x, y, R * 0.14, theme[:lume], theme[:dial], theme[:dim], p);
        dc.setColor(theme[:dim], Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y + R * 0.16, F_LABEL, MoonPhase.name(p), Graphics.TEXT_JUSTIFY_CENTER);
    }

    // Current weather + today's hi/lo, top (12 o'clock).
    function weatherTop(dc, cx, cy, R, theme, cat, tempStr, hiStr, loStr) {
        var y = cy - R * 0.56;
        var ix = cx - R * 0.24;
        WeatherUtil.icon(dc, ix, y, R * 0.085, cat, theme[:lume], theme[:dim], theme[:accent]);
        dc.setColor(theme[:text], Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx + R * 0.02, y - R * 0.10, F_VALUE, tempStr, Graphics.TEXT_JUSTIFY_LEFT);
        dc.setColor(theme[:dim], Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx + R * 0.05, y + R * 0.06, F_LABEL, hiStr + "  " + loStr, Graphics.TEXT_JUSTIFY_LEFT);
    }

    // Sunrise / sunset, bottom corners.
    function sunTimes(dc, cx, cy, R, theme, sunriseStr, sunsetStr) {
        var y = cy + R * 0.52;
        var lx = cx - R * 0.42;
        var rx = cx + R * 0.42;
        sunGlyph(dc, lx - R * 0.12, y, R * 0.05, theme[:accent], theme[:dial], true);
        sunGlyph(dc, rx - R * 0.12, y, R * 0.05, theme[:dim], theme[:dial], false);
        dc.setColor(theme[:text], Graphics.COLOR_TRANSPARENT);
        dc.drawText(lx + R * 0.02, y - R * 0.10, F_LABEL, sunriseStr, Graphics.TEXT_JUSTIFY_LEFT);
        dc.drawText(rx + R * 0.02, y - R * 0.10, F_LABEL, sunsetStr, Graphics.TEXT_JUSTIFY_LEFT);
    }

    // Steps, inner bottom (above the sun row).
    function steps(dc, cx, cy, R, theme, count, goal) {
        var y = cy + R * 0.34;
        var str = (count == null) ? "--" : count.format("%d");
        var reached = (goal != null && goal > 0 && count != null && count >= goal);
        dc.setColor(reached ? theme[:accent] : theme[:text], Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, y, F_LABEL, str + " steps", Graphics.TEXT_JUSTIFY_CENTER);
    }

    // 5-day forecast row along the bottom: icon + high for each day.
    function forecast(dc, cx, cy, R, theme, days) {
        if (days == null || days.size() == 0) { return; }
        var n = days.size();
        if (n > 5) { n = 5; }
        var span = R * 1.30;
        var step = span / n;
        var x0 = cx - span / 2 + step / 2;
        var y = cy + R * 0.46;
        for (var i = 0; i < n; i += 1) {
            var d = days[i];
            var x = x0 + i * step;
            WeatherUtil.icon(dc, x, y, R * 0.05, d[:cat], theme[:lume], theme[:dim], theme[:accent]);
            dc.setColor(theme[:text], Graphics.COLOR_TRANSPARENT);
            var hs = (d[:hi] == null) ? "--" : d[:hi].format("%d");
            dc.drawText(x, y + R * 0.11, F_LABEL, hs, Graphics.TEXT_JUSTIFY_CENTER);
        }
    }

    // Optional compact date just below the centre.
    function date(dc, cx, cy, R, theme, now) {
        var info = Gregorian.info(now, Time.FORMAT_MEDIUM);
        var str = info.day_of_week.substring(0, 3) + " " + info.day.format("%d");
        dc.setColor(theme[:dim], Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, cy + R * 0.20, F_LABEL, str, Graphics.TEXT_JUSTIFY_CENTER);
    }
}
