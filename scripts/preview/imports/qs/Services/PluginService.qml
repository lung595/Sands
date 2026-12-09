pragma Singleton
import QtQuick

// Preview stand-in: the scene puts its fake daemon here, where the widget
// looks for the real one.
QtObject {
    property var pluginDaemonInstances: ({})

    // Declared by every DMS, live launcher sections or not (an older one runs
    // the open search again when it fires)
    signal requestLauncherUpdate(string pluginId)

    // Plugin state, kept only when a test turns it on: a page left by one test
    // would otherwise send the next one back to its section
    property bool keepsState: false
    property var _state: ({})
    function loadPluginState(id, key, fallback) {
        const s = keepsState ? _state[id + "/" + key] : undefined;
        return s !== undefined ? s : fallback;
    }
    function savePluginState(id, key, value) {
        if (keepsState)
            _state[id + "/" + key] = value;
    }

    // No prefix set, like the default install
    function getPluginTrigger(id) {
        return "";
    }
}
