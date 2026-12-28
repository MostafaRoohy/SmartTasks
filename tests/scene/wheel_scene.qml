import QtQuick
import org.kde.plasma.plasmoid
import "../../package/contents/ui" as UI

// Hosts the real MouseHandler.qml with a tiny mock task list and model.
Item {
    id: tasks
    width: 300
    height: 60

    signal dragSourceChanged()

    property alias taskList: taskList
    property alias tasksModel: mockModel
    property int activeTask: 0
    property var activated: []
    property bool wrapAround: true

    function reset(active, wrap) {
        activeTask = active;
        wrapAround = wrap;
        activated = [];
    }

    function activationString() {
        return activated.join(",");
    }

    onWrapAroundChanged: Plasmoid.configuration.wheelWrapAround = wrapAround

    Component.onCompleted: {
        Plasmoid.configuration.wheelEnabled = 1;
        Plasmoid.configuration.wheelSkipMinimized = false;
        Plasmoid.configuration.wheelWrapAround = wrapAround;
    }

    QtObject {
        id: mockModel
        property int activeTask: tasks.activeTask
        function requestActivate(idx) {
            tasks.activated.push(idx);
            tasks.activeTask = idx;
        }
    }

    UI.MouseHandler {
        anchors.fill: parent
        target: taskList
    }

    Item {
        id: taskList
        anchors.fill: parent

        Item {
            x: 0; width: 50; height: 60
            property int index: 0
            property var model: ({ IsLauncher: false, IsStartup: false, IsGroupParent: false, IsHidden: false })
            function modelIndex() { return 0; }
        }
        Item {
            x: 50; width: 50; height: 60
            property int index: 1
            property var model: ({ IsLauncher: false, IsStartup: false, IsGroupParent: false, IsHidden: false })
            function modelIndex() { return 1; }
        }
        Item {
            x: 100; width: 50; height: 60
            property int index: 2
            property var model: ({ IsLauncher: false, IsStartup: false, IsGroupParent: false, IsHidden: false })
            function modelIndex() { return 2; }
        }

        Item { width: 1; height: 1 } // spacer that TaskTools excludes
    }
}
