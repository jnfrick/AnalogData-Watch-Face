using Toybox.WatchUi;
using Toybox.Graphics;
using Toybox.System;
using Toybox.Activity;
using Toybox.ActivityMonitor;
using Toybox.Application;
using Toybox.Time;
using Toybox.Time.Gregorian;
using Toybox.Math;
using Toybox.Weather;

// The watch face view. Renders whichever dive-watch style is selected, then the
// enabled data complications, then the hands. All geometry is derived from the
// dial radius so a single code path covers Fenix 6 / 6S / 6X.
class AnalogDataView extends WatchUi.WatchFace {

    private var mCx;
    private var mCy;
    private var mR;
    private var mAwake;

    // cached settings
    private var mFaceStyle;
    private var mAccent;
    private var mShowSeconds;
    private var mBottomMode;
    private var mShowWeather;
    private var mShowHR;
    private var mShowMoon;
    private var mShowDate;

    function initialize() {
        WatchFace.initialize();
        mAwake = true;
        loadSettings();
    }

    function onLayout(dc) {
        var w = dc.getWidth();
        var h = dc.getHeight();
        mCx = w / 2;
        mCy = h / 2;
        mR = (w < h ? w : h) / 2;
    }

    function loadSettings() {
        mFaceStyle   = getProp("FaceStyle", 0);
        mAccent      = getProp("AccentColor", 0);
        mShowSeconds = getProp("ShowSeconds", true);
        mBottomMode  = getProp("BottomMode", 0);
        mShowWeather = getProp("ShowWeatherTop", true);
        mShowHR      = getProp("ShowHR", true);
        mShowMoon    = getProp("ShowMoon", true);
        mShowDate    = getProp("ShowDate", false);
    }

    function getProp(key, def) {
        var v = Application.Properties.getValue(key);
        return (v == null) ? def : v;
    }

    function onSettingsChanged() {
        loadSettings();
        WatchUi.requestUpdate();
    }

    function onExitSleep()  { mAwake = true;  }
    function onEnterSleep() { mAwake = false; WatchUi.requestUpdate(); }

    // -------------------------------------------------------------------------

    function onUpdate(dc) {
        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }
        var theme = Theme.buildTheme(mFaceStyle, mAccent);
        var now = Time.now();

        // Dial background.
        dc.setColor(theme[:dial], theme[:dial]);
        dc.clear();

        // Dial furniture.
        Draw.diveBezel(dc, mCx, mCy, mR, theme[:bezel], theme[:accent]);
        Draw.minuteTicks(dc, mCx, mCy, mR, theme[:dim]);
        Draw.hourMarkers(dc, mCx, mCy, mR, theme[:markerStyle], theme[:lume], theme[:accent]);

        // Seamaster helium escape valve detail (10 o'clock).
        if (theme[:heliumValve]) {
            var a = 10 / 12.0 * Math.PI * 2;
            var hv = Draw.pt(mCx, mCy, a, 0, mR * 0.60);
            dc.setColor(theme[:accent], Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(2);
            dc.drawCircle(hv[0], hv[1], mR * 0.028);
            dc.setPenWidth(1);
        }

        // Data.
        var data = gather();
        drawComplications(dc, theme, now, data);

        // Hands.
        var t = System.getClockTime();
        var hour = t.hour % 12;
        var hourA = (hour + t.min / 60.0) / 12.0 * Math.PI * 2;
        var minA = (t.min + t.sec / 60.0) / 60.0 * Math.PI * 2;

        Draw.hourHand(dc, mCx, mCy, hourA, mR, theme[:handStyle], theme[:hand], theme[:dial], theme[:accent]);
        Draw.minuteHand(dc, mCx, mCy, minA, mR, theme[:handStyle], theme[:hand], theme[:dial], theme[:accent]);
        if (mAwake && mShowSeconds) {
            var secA = t.sec / 60.0 * Math.PI * 2;
            Draw.secondHand(dc, mCx, mCy, secA, mR, theme[:accent], theme[:lipTip]);
        }
        Draw.hub(dc, mCx, mCy, mR, theme[:hand], theme[:accent]);
    }

    // -------------------------------------------------------------------------

    function drawComplications(dc, theme, now, data) {
        if (mShowWeather && data[:cat] != null) {
            Complications.weatherTop(dc, mCx, mCy, mR, theme,
                data[:cat], data[:tempStr], data[:hiStr], data[:loStr]);
        }
        if (mShowHR) {
            Complications.heartRate(dc, mCx, mCy, mR, theme, data[:hr]);
        }
        if (mShowMoon) {
            Complications.moon(dc, mCx, mCy, mR, theme, now);
        }
        if (mShowDate) {
            Complications.date(dc, mCx, mCy, mR, theme, now);
        }

        if (mBottomMode == 0) {              // Sun + steps
            Complications.steps(dc, mCx, mCy, mR, theme, data[:steps], data[:stepGoal]);
            Complications.sunTimes(dc, mCx, mCy, mR, theme, data[:sunriseStr], data[:sunsetStr]);
        } else if (mBottomMode == 1) {       // 5-day forecast
            Complications.forecast(dc, mCx, mCy, mR, theme, data[:forecast]);
        }
    }

    // Gather all values once, pre-formatting display strings.
    function gather() {
        var d = {
            :hr => null, :steps => null, :stepGoal => null,
            :cat => null, :tempStr => "--", :hiStr => "--", :loStr => "--",
            :forecast => null, :sunriseStr => "--:--", :sunsetStr => "--:--"
        };

        var ds = System.getDeviceSettings();
        var statute = (ds.temperatureUnits == System.UNIT_STATUTE);
        var is24 = ds.is24Hour;

        var act = Activity.getActivityInfo();
        if (act != null && act.currentHeartRate != null) { d[:hr] = act.currentHeartRate; }

        var am = ActivityMonitor.getInfo();
        if (am != null) {
            d[:steps] = am.steps;
            d[:stepGoal] = am.stepGoal;
        }

        var lat = null;
        var lon = null;

        if (Toybox has :Weather) {
            var cc = Weather.getCurrentConditions();
            if (cc != null) {
                d[:cat] = WeatherUtil.categorize(cc.condition);
                var tc = cc.temperature;
                d[:tempStr] = fmtTemp(tc, statute);
                var hic = (cc has :highTemperature) ? cc.highTemperature : null;
                var loc = (cc has :lowTemperature) ? cc.lowTemperature : null;
                d[:hiStr] = "H " + fmtTemp(hic, statute);
                d[:loStr] = "L " + fmtTemp(loc, statute);
                if ((cc has :observationLocationPosition) && cc.observationLocationPosition != null) {
                    var deg = cc.observationLocationPosition.toDegrees();
                    lat = deg[0];
                    lon = deg[1];
                }
            }
            if (Weather has :getDailyForecast) {
                var fc = Weather.getDailyForecast();
                if (fc != null && fc.size() > 0) {
                    var list = [];
                    var n = fc.size() < 5 ? fc.size() : 5;
                    for (var i = 0; i < n; i += 1) {
                        var day = fc[i];
                        var hi = (day has :highTemperature) ? day.highTemperature : null;
                        list.add({
                            :cat => WeatherUtil.categorize(day.condition),
                            :hi => convTemp(hi, statute)
                        });
                    }
                    d[:forecast] = list;
                }
            }
        }

        // Location fallback + persistence so sun times work without weather.
        if (lat == null && act != null && act.currentLocation != null) {
            var deg2 = act.currentLocation.toDegrees();
            lat = deg2[0];
            lon = deg2[1];
        }
        if (lat != null && Application has :Storage) {
            Application.Storage.setValue("lat", lat);
            Application.Storage.setValue("lon", lon);
        } else if (lat == null && Application has :Storage) {
            lat = Application.Storage.getValue("lat");
            lon = Application.Storage.getValue("lon");
        }

        if (lat != null && lon != null) {
            var s = SunCalc.times(Time.now(), lat, lon);
            d[:sunriseStr] = fmtMoment(s[:sunrise], is24);
            d[:sunsetStr] = fmtMoment(s[:sunset], is24);
        }

        return d;
    }

    // --- formatting helpers ---------------------------------------------------

    function convTemp(c, statute) {
        if (c == null) { return null; }
        if (statute) { return (c * 9.0 / 5.0 + 32.0 + 0.5).toNumber(); }
        return c.toNumber();
    }

    function fmtTemp(c, statute) {
        var v = convTemp(c, statute);
        if (v == null) { return "--"; }
        return v.format("%d") + "°";
    }

    function fmtMoment(m, is24) {
        if (m == null) { return "--:--"; }
        var info = Gregorian.info(m, Time.FORMAT_SHORT);
        var h = info.hour;
        var min = info.min;
        if (is24) {
            return h.format("%02d") + ":" + min.format("%02d");
        }
        var ampm = (h < 12) ? "a" : "p";
        var h12 = h % 12;
        if (h12 == 0) { h12 = 12; }
        return h12.format("%d") + ":" + min.format("%02d") + ampm;
    }
}
