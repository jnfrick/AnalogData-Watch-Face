using Toybox.Application;
using Toybox.WatchUi;

// Application entry point. A watch face app simply supplies its view; the
// heavy lifting lives in AnalogDataView.
class AnalogDataApp extends Application.AppBase {

    private var mView;

    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() {
        mView = new AnalogDataView();
        return [ mView ];
    }

    // Re-read Garmin Connect settings when the user changes them.
    function onSettingsChanged() {
        if (mView != null) {
            mView.onSettingsChanged();
        } else {
            WatchUi.requestUpdate();
        }
    }
}
