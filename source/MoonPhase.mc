using Toybox.Time;
using Toybox.Time.Gregorian;
using Toybox.Math;
using Toybox.Graphics;

// Moon phase computation + a small drawn moon graphic with an accurate
// terminator. No bitmaps: the moon is filled scan-line by scan-line so it
// scales cleanly to any size.
module MoonPhase {

    const SYNODIC = 29.53058867;          // mean length of a lunar month (days)
    const REF_NEW_MOON_JD = 2451550.1d;   // known new moon: 2000-01-06 18:14 UTC

    // Julian Day from a UTC calendar date/time.
    function julianDay(y, m, d, hour, min) {
        var a = ((14 - m) / 12).toNumber();
        var yy = y + 4800 - a;
        var mm = m + 12 * a - 3;
        var jdn = d + (((153 * mm + 2) / 5).toNumber())
                  + 365 * yy + ((yy / 4).toNumber())
                  - ((yy / 100).toNumber()) + ((yy / 400).toNumber()) - 32045;
        return jdn + (hour - 12) / 24.0 + min / 1440.0;
    }

    // Returns phase in [0,1): 0 = new, 0.25 = first quarter, 0.5 = full, ...
    function phase(now) {
        var g = Gregorian.utcInfo(now, Time.FORMAT_SHORT);
        var jd = julianDay(g.year, g.month, g.day, g.hour, g.min);
        var p = (jd - REF_NEW_MOON_JD) / SYNODIC;
        p = p - Math.floor(p);
        if (p < 0) { p += 1.0; }
        return p;
    }

    // Illuminated fraction 0..1 for the given phase.
    function illumination(p) {
        return (1.0 - Math.cos(2 * Math.PI * p)) / 2.0;
    }

    // Short human label for the current phase.
    function name(p) {
        if (p < 0.03 || p >= 0.97) { return "New"; }
        else if (p < 0.22) { return "Waxing"; }
        else if (p < 0.28) { return "1st Qtr"; }
        else if (p < 0.47) { return "Waxing"; }
        else if (p < 0.53) { return "Full"; }
        else if (p < 0.72) { return "Waning"; }
        else if (p < 0.78) { return "3rd Qtr"; }
        else { return "Waning"; }
    }

    // Draw the moon disc centred at (cx,cy) with radius r.
    function draw(dc, cx, cy, r, litCol, shadowCol, outlineCol, p) {
        var waxing = (p < 0.5);
        var ct = Math.cos(2 * Math.PI * p);   // terminator scale, signed

        // Shadow base disc.
        dc.setColor(shadowCol, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(cx, cy, r);

        // Lit region, one scan line per row.
        dc.setColor(litCol, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(1);
        var ri = r.toNumber();
        for (var dy = -ri; dy <= ri; dy += 1) {
            var w = Math.sqrt((r * r) - (dy * dy));
            var xt = ct * w;
            var from;
            var to;
            if (waxing) { from = xt; to = w; }
            else { from = -w; to = -xt; }
            if (to > from) {
                dc.drawLine(cx + from, cy + dy, cx + to, cy + dy);
            }
        }

        // Rim.
        dc.setColor(outlineCol, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(1);
        dc.drawCircle(cx, cy, r);
    }
}
