using Toybox.Time;
using Toybox.Time.Gregorian;
using Toybox.Math;

// Sunrise / sunset using the "Almanac for Computers" algorithm (US Naval
// Observatory). Longitude is East-positive, latitude North-positive - the same
// convention Toybox.Position uses. Times are returned as Time.Moment objects in
// UTC; the view formats them with the device's local clock, so timezone and DST
// are handled automatically.
module SunCalc {

    const ZENITH = 90.833;   // official sunrise/sunset zenith (deg)
    const D2R = Math.PI / 180.0;
    const R2D = 180.0 / Math.PI;

    function sinD(x) { return Math.sin(x * D2R); }
    function cosD(x) { return Math.cos(x * D2R); }
    function tanD(x) { return Math.tan(x * D2R); }
    function asinD(x) { return Math.asin(x) * R2D; }
    function acosD(x) { return Math.acos(x) * R2D; }
    function atanD(x) { return Math.atan(x) * R2D; }

    function norm360(x) {
        x = x - 360.0 * Math.floor(x / 360.0);
        if (x < 0) { x += 360.0; }
        return x;
    }
    function norm24(x) {
        x = x - 24.0 * Math.floor(x / 24.0);
        if (x < 0) { x += 24.0; }
        return x;
    }

    function dayOfYear(y, m, d) {
        var n1 = (275 * m / 9).toNumber();
        var n2 = ((m + 9) / 12).toNumber();
        var n3 = (1 + (((y - 4 * (y / 4).toNumber() + 2) / 3).toNumber()));
        return n1 - (n2 * n3) + d - 30;
    }

    // Core solver. rising=true for sunrise, false for sunset.
    // Returns UT in hours [0,24), or null if the sun does not rise/set.
    function calcUT(N, latDeg, lonDeg, rising) {
        var lngHour = lonDeg / 15.0;
        var t = rising ? (N + (6 - lngHour) / 24.0) : (N + (18 - lngHour) / 24.0);

        var M = (0.9856 * t) - 3.289;                       // mean anomaly
        var L = M + (1.916 * sinD(M)) + (0.020 * sinD(2 * M)) + 282.634;
        L = norm360(L);                                     // true longitude

        var RA = atanD(0.91764 * tanD(L));
        RA = norm360(RA);
        // put RA in the same quadrant as L
        var Lq = Math.floor(L / 90.0) * 90.0;
        var RAq = Math.floor(RA / 90.0) * 90.0;
        RA = (RA + (Lq - RAq)) / 15.0;                      // hours

        var sinDec = 0.39782 * sinD(L);
        var cosDec = cosD(asinD(sinDec));

        var cosH = (cosD(ZENITH) - (sinDec * sinD(latDeg))) / (cosDec * cosD(latDeg));
        if (cosH > 1.0 || cosH < -1.0) { return null; }     // polar day/night

        var H = rising ? (360.0 - acosD(cosH)) : acosD(cosH);
        H = H / 15.0;

        var T = H + RA - (0.06571 * t) - 6.622;
        var UT = norm24(T - lngHour);
        return UT;
    }

    // Convert a UT-in-hours for "today" (UTC date of `now`) into a Moment.
    function utToMoment(now, utHours) {
        var g = Gregorian.utcInfo(now, Time.FORMAT_SHORT);
        var secsIntoUtcDay = g.hour * 3600 + g.min * 60 + g.sec;
        var utcMidnight = now.subtract(new Time.Duration(secsIntoUtcDay));
        return utcMidnight.add(new Time.Duration((utHours * 3600.0).toNumber()));
    }

    // Public: returns { :sunrise => Moment|null, :sunset => Moment|null }.
    function times(now, latDeg, lonDeg) {
        var g = Gregorian.utcInfo(now, Time.FORMAT_SHORT);
        var N = dayOfYear(g.year, g.month, g.day);
        var srUT = calcUT(N, latDeg, lonDeg, true);
        var ssUT = calcUT(N, latDeg, lonDeg, false);
        return {
            :sunrise => (srUT == null) ? null : utToMoment(now, srUT),
            :sunset  => (ssUT == null) ? null : utToMoment(now, ssUT)
        };
    }
}
