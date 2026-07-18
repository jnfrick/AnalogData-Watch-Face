using Toybox.Graphics;
using Toybox.Math;

// Low-level drawing primitives: hand shapes, hour markers, ticks, bezel.
// Everything is defined in a hand-local coordinate system (across, out) that
// is rotated to a clock angle and translated to the dial centre, so the same
// code scales to any Fenix 6 screen size.
module Draw {

    // Hand styles
    enum {
        HAND_SWORD = 0,     // slim lumed sword / dauphine (MilSub)
        HAND_MERCEDES = 1,  // sword + Mercedes ring on the hour hand
        HAND_BROADSWORD = 2,// wide skeleton sword (Seamaster)
        HAND_BROADARROW = 3,// broad-arrow hour hand (Planet Ocean)
        HAND_SNOWFLAKE = 4  // square "snowflake" blocks (Tudor)
    }

    // Marker styles
    enum {
        MARK_CIRCLE = 0,
        MARK_SQUARE = 1
    }

    // Map a hand-local point (across = perpendicular, out = along the hand,
    // measured from the centre toward the tip) to a screen coordinate for a
    // clock angle "a" (radians, 0 at 12 o'clock, increasing clockwise).
    function pt(cx, cy, a, across, out) {
        var s = Math.sin(a);
        var c = Math.cos(a);
        var x = cx + out * s + across * c;
        var y = cy - out * c + across * s;
        return [x, y];
    }

    // A filled kite/dauphine shape - the basis of the sword hands.
    function kite(dc, cx, cy, a, len, halfW, tail, shoulder) {
        var p = [
            pt(cx, cy, a, 0, len),
            pt(cx, cy, a, halfW, len * shoulder),
            pt(cx, cy, a, 0, -tail),
            pt(cx, cy, a, -halfW, len * shoulder)
        ];
        dc.fillPolygon(p);
    }

    // A rectangle aligned to the hand axis, from out=o0 to out=o1, half-width w.
    function bar(dc, cx, cy, a, o0, o1, w) {
        var p = [
            pt(cx, cy, a, -w, o0),
            pt(cx, cy, a, w, o0),
            pt(cx, cy, a, w, o1),
            pt(cx, cy, a, -w, o1)
        ];
        dc.fillPolygon(p);
    }

    // ---- Hour / minute hands -------------------------------------------------

    function hourHand(dc, cx, cy, a, R, style, handCol, dialCol, accentCol) {
        var len = R * 0.52;
        var w = R * 0.052;
        var tail = R * 0.16;

        if (style == HAND_MERCEDES) {
            dc.setColor(handCol, Graphics.COLOR_TRANSPARENT);
            kite(dc, cx, cy, a, len, w, tail, 0.30);
            // Mercedes ring near the tip
            var o = len * 0.66;
            var rc = pt(cx, cy, a, 0, o);
            var rr = R * 0.055;
            dc.fillCircle(rc[0], rc[1], rr);
            dc.setColor(dialCol, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(rc[0], rc[1], rr * 0.55);
        } else if (style == HAND_BROADARROW) {
            dc.setColor(handCol, Graphics.COLOR_TRANSPARENT);
            bar(dc, cx, cy, a, -tail, len * 0.60, w * 0.55);
            var head = [
                pt(cx, cy, a, 0, len),
                pt(cx, cy, a, w * 2.2, len * 0.58),
                pt(cx, cy, a, -w * 2.2, len * 0.58)
            ];
            dc.fillPolygon(head);
        } else if (style == HAND_SNOWFLAKE) {
            dc.setColor(handCol, Graphics.COLOR_TRANSPARENT);
            bar(dc, cx, cy, a, -tail, len * 0.42, w * 0.42);
            var s = R * 0.085;
            var oc = len * 0.62;
            var blk = [
                pt(cx, cy, a, -s, oc + s),
                pt(cx, cy, a, s, oc + s),
                pt(cx, cy, a, s, oc - s),
                pt(cx, cy, a, -s, oc - s)
            ];
            dc.fillPolygon(blk);
        } else if (style == HAND_BROADSWORD) {
            dc.setColor(handCol, Graphics.COLOR_TRANSPARENT);
            kite(dc, cx, cy, a, len, w * 1.5, tail, 0.34);
            // skeleton centre line
            dc.setColor(dialCol, Graphics.COLOR_TRANSPARENT);
            bar(dc, cx, cy, a, len * 0.05, len * 0.80, w * 0.42);
        } else { // HAND_SWORD
            dc.setColor(handCol, Graphics.COLOR_TRANSPARENT);
            kite(dc, cx, cy, a, len, w, tail, 0.28);
        }
    }

    function minuteHand(dc, cx, cy, a, R, style, handCol, dialCol, accentCol) {
        var len = R * 0.80;
        var w = R * 0.044;
        var tail = R * 0.16;

        if (style == HAND_SNOWFLAKE) {
            dc.setColor(handCol, Graphics.COLOR_TRANSPARENT);
            bar(dc, cx, cy, a, -tail, len * 0.86, w * 0.42);
            var s = R * 0.058;
            var oc = len * 0.90;
            var blk = [
                pt(cx, cy, a, -s, oc + s),
                pt(cx, cy, a, s, oc + s),
                pt(cx, cy, a, s, len),
                pt(cx, cy, a, -s, len)
            ];
            dc.fillPolygon(blk);
        } else if (style == HAND_BROADSWORD) {
            dc.setColor(handCol, Graphics.COLOR_TRANSPARENT);
            kite(dc, cx, cy, a, len, w * 1.35, tail, 0.20);
            dc.setColor(dialCol, Graphics.COLOR_TRANSPARENT);
            bar(dc, cx, cy, a, len * 0.05, len * 0.86, w * 0.36);
        } else {
            dc.setColor(handCol, Graphics.COLOR_TRANSPARENT);
            kite(dc, cx, cy, a, len, w, tail, 0.22);
        }
    }

    // Thin second hand with counterweight and a lume tip pip.
    function secondHand(dc, cx, cy, a, R, accentCol, lipTip) {
        var len = R * 0.86;
        var tail = R * 0.22;
        dc.setColor(accentCol, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(2);
        var a0 = pt(cx, cy, a, 0, -tail);
        var a1 = pt(cx, cy, a, 0, len);
        dc.drawLine(a0[0], a0[1], a1[0], a1[1]);
        // counterweight
        var cw = pt(cx, cy, a, 0, -tail * 0.55);
        dc.fillCircle(cw[0], cw[1], R * 0.028);
        if (lipTip) {
            var lp = pt(cx, cy, a, 0, len * 0.86);
            dc.fillCircle(lp[0], lp[1], R * 0.035);
        }
        dc.setPenWidth(1);
    }

    function hub(dc, cx, cy, R, handCol, accentCol) {
        dc.setColor(handCol, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(cx, cy, R * 0.036);
        dc.setColor(accentCol, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(cx, cy, R * 0.016);
    }

    // ---- Dial furniture ------------------------------------------------------

    // Minute ticks around the outer chapter ring.
    function minuteTicks(dc, cx, cy, R, col) {
        dc.setColor(col, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(1);
        for (var i = 0; i < 60; i += 1) {
            if (i % 5 == 0) { continue; }
            var a = i / 60.0 * Math.PI * 2;
            var o0 = pt(cx, cy, a, 0, R * 0.90);
            var o1 = pt(cx, cy, a, 0, R * 0.94);
            dc.drawLine(o0[0], o0[1], o1[0], o1[1]);
        }
    }

    // Circular / square hour markers with a triangle at 12.
    function hourMarkers(dc, cx, cy, R, markerStyle, lumeCol, accentCol) {
        var mr = R * 0.80;
        for (var i = 0; i < 12; i += 1) {
            var a = i / 12.0 * Math.PI * 2;
            var c = pt(cx, cy, a, 0, mr);
            if (i == 0) {
                // Inverted triangle at 12 (accent-ringed lume).
                var tw = R * 0.075;
                var th = R * 0.13;
                var tip = pt(cx, cy, a, 0, mr - th * 0.5);
                var bl = pt(cx, cy, a, -tw, mr + th * 0.5);
                var br = pt(cx, cy, a, tw, mr + th * 0.5);
                dc.setColor(accentCol, Graphics.COLOR_TRANSPARENT);
                dc.fillPolygon([
                    pt(cx, cy, a, 0, mr - th * 0.5 - R * 0.012),
                    pt(cx, cy, a, -tw - R * 0.012, mr + th * 0.5 + R * 0.008),
                    pt(cx, cy, a, tw + R * 0.012, mr + th * 0.5 + R * 0.008)
                ]);
                dc.setColor(lumeCol, Graphics.COLOR_TRANSPARENT);
                dc.fillPolygon([tip, bl, br]);
            } else {
                var big = (i == 3 || i == 6 || i == 9);
                dc.setColor(lumeCol, Graphics.COLOR_TRANSPARENT);
                if (markerStyle == MARK_SQUARE) {
                    var s = big ? R * 0.055 : R * 0.042;
                    var sq = [
                        pt(cx, cy, a, -s, mr + s),
                        pt(cx, cy, a, s, mr + s),
                        pt(cx, cy, a, s, mr - s),
                        pt(cx, cy, a, -s, mr - s)
                    ];
                    dc.fillPolygon(sq);
                } else {
                    dc.fillCircle(c[0], c[1], big ? R * 0.050 : R * 0.038);
                }
            }
        }
    }

    // Dive bezel: thin ring, lumed pip at 12, quarter graduations.
    function diveBezel(dc, cx, cy, R, bezelCol, pipCol) {
        dc.setColor(bezelCol, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(Math.round(R * 0.05));
        dc.drawCircle(cx, cy, R * 0.955);
        dc.setPenWidth(1);
        // lumed pip at 12
        var top = pt(cx, cy, 0, 0, R * 0.955);
        dc.setColor(pipCol, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(top[0], top[1], R * 0.028);
    }
}
