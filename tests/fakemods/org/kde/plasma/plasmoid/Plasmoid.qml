// Test stub for org.kde.plasma.plasmoid: exposes only Plasmoid.configuration
// with the wheel settings used by MouseHandler.qml, so the real MouseHandler
// can be instantiated and triggered with real Qt wheel events in isolation.
pragma Singleton
import QtQml

QtObject {
    property QtObject configuration: QtObject {
        property int wheelEnabled: 1
        property bool wheelSkipMinimized: false
        property bool wheelWrapAround: true
    }
}
