using Toybox.Graphics;
using Toybox.Math;

// Weather condition -> icon category, plus vector weather glyphs drawn in code
// (no bitmaps, so they scale with screen size). Condition codes are compared as
// integers to stay robust across SDK versions.
module WeatherUtil {

    enum {
        CAT_SUN = 0,
        CAT_PARTLY = 1,
        CAT_CLOUD = 2,
        CAT_RAIN = 3,
        CAT_SNOW = 4,
        CAT_STORM = 5,
        CAT_FOG = 6,
        CAT_WIND = 7
    }

    function categorize(cond) {
        if (cond == null) { return CAT_CLOUD; }
        switch (cond) {
            case 0:   // CLEAR
            case 40:  // FAIR
                return CAT_SUN;
            case 1:   // PARTLY_CLOUDY
            case 22:  // PARTLY_CLEAR
            case 23:  // MOSTLY_CLEAR
                return CAT_PARTLY;
            case 2:   // MOSTLY_CLOUDY
            case 20:  // CLOUDY
                return CAT_CLOUD;
            case 3:   // RAIN
            case 11:  // SCATTERED_SHOWERS
            case 14:  // LIGHT_RAIN
            case 15:  // HEAVY_RAIN
            case 24:  // LIGHT_SHOWERS
            case 25:  // SHOWERS
            case 26:  // HEAVY_SHOWERS
            case 27:  // CHANCE_OF_SHOWERS
            case 31:  // DRIZZLE
                return CAT_RAIN;
            case 4:   // SNOW
            case 7:   // WINTRY_MIX
            case 16:  // LIGHT_SNOW
            case 17:  // HEAVY_SNOW
            case 18:  // LIGHT_RAIN_SNOW
            case 19:  // HEAVY_RAIN_SNOW
            case 21:  // RAIN_SNOW
            case 34:  // ICE
                return CAT_SNOW;
            case 6:   // THUNDERSTORMS
            case 12:  // SCATTERED_THUNDERSTORMS
            case 28:  // CHANCE_OF_THUNDERSTORMS
            case 41:  // HURRICANE
            case 42:  // TROPICAL_STORM
                return CAT_STORM;
            case 8:   // FOG
            case 9:   // HAZY
            case 29:  // MIST
            case 33:  // SMOKE
            case 39:  // HAZE
                return CAT_FOG;
            case 5:   // WINDY
            case 36:  // SQUALL
                return CAT_WIND;
            default:
                return CAT_CLOUD;
        }
    }

    // A soft cloud made from three lobes and a base bar.
    function cloud(dc, cx, cy, s, col) {
        dc.setColor(col, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(cx - s * 0.55, cy + s * 0.10, s * 0.45);
        dc.fillCircle(cx + s * 0.55, cy + s * 0.10, s * 0.45);
        dc.fillCircle(cx, cy - s * 0.25, s * 0.55);
        dc.fillRectangle(cx - s * 0.95, cy + s * 0.05, s * 1.9, s * 0.55);
    }

    function sun(dc, cx, cy, s, col) {
        dc.setColor(col, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(Math.round(s * 0.16) < 1 ? 1 : Math.round(s * 0.16));
        for (var i = 0; i < 8; i += 1) {
            var a = i / 8.0 * Math.PI * 2;
            var x0 = cx + Math.sin(a) * s * 0.9;
            var y0 = cy - Math.cos(a) * s * 0.9;
            var x1 = cx + Math.sin(a) * s * 1.35;
            var y1 = cy - Math.cos(a) * s * 1.35;
            dc.drawLine(x0, y0, x1, y1);
        }
        dc.setPenWidth(1);
        dc.fillCircle(cx, cy, s * 0.72);
    }

    // Draw a weather icon for `cat` centred at (cx,cy). `s` is the base radius.
    function icon(dc, cx, cy, s, cat, sunCol, cloudCol, accentCol) {
        if (cat == CAT_SUN) {
            sun(dc, cx, cy, s, sunCol);
            return;
        }
        if (cat == CAT_PARTLY) {
            sun(dc, cx - s * 0.5, cy - s * 0.45, s * 0.62, sunCol);
            cloud(dc, cx + s * 0.25, cy + s * 0.25, s * 0.85, cloudCol);
            return;
        }
        if (cat == CAT_FOG) {
            cloud(dc, cx, cy - s * 0.25, s * 0.85, cloudCol);
            dc.setColor(cloudCol, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(Math.round(s * 0.18) < 1 ? 1 : Math.round(s * 0.18));
            for (var i = 0; i < 3; i += 1) {
                var yy = cy + s * (0.55 + i * 0.34);
                dc.drawLine(cx - s * 0.9, yy, cx + s * 0.9, yy);
            }
            dc.setPenWidth(1);
            return;
        }
        if (cat == CAT_WIND) {
            dc.setColor(cloudCol, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(Math.round(s * 0.22) < 1 ? 1 : Math.round(s * 0.22));
            for (var i = 0; i < 3; i += 1) {
                var yy = cy - s * 0.5 + i * s * 0.6;
                dc.drawLine(cx - s * 1.1, yy, cx + s * 0.7, yy);
                dc.drawLine(cx + s * 0.7, yy, cx + s * 1.0, yy - s * 0.35);
            }
            dc.setPenWidth(1);
            return;
        }

        // Cloud-based categories share the cloud, differ underneath.
        cloud(dc, cx, cy - s * 0.2, s * 0.9, cloudCol);
        if (cat == CAT_RAIN) {
            dc.setColor(accentCol, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(Math.round(s * 0.16) < 1 ? 1 : Math.round(s * 0.16));
            for (var i = 0; i < 3; i += 1) {
                var x = cx - s * 0.6 + i * s * 0.6;
                dc.drawLine(x, cy + s * 0.55, x - s * 0.2, cy + s * 1.15);
            }
            dc.setPenWidth(1);
        } else if (cat == CAT_SNOW) {
            dc.setColor(sunCol, Graphics.COLOR_TRANSPARENT);
            for (var i = 0; i < 3; i += 1) {
                var x = cx - s * 0.6 + i * s * 0.6;
                dc.fillCircle(x, cy + s * 0.8, s * 0.14);
            }
        } else if (cat == CAT_STORM) {
            dc.setColor(accentCol, Graphics.COLOR_TRANSPARENT);
            var bolt = [
                [cx, cy + s * 0.4],
                [cx + s * 0.45, cy + s * 0.4],
                [cx + s * 0.05, cy + s * 1.25],
                [cx + s * 0.25, cy + s * 0.75],
                [cx - s * 0.15, cy + s * 0.75]
            ];
            dc.fillPolygon(bolt);
        }
    }
}
