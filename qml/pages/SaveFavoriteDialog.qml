import QtQuick 2.6
import Sailfish.Silica 1.0

Dialog {
    id: dialog
    readonly property bool isRtl: (prayerManager && prayerManager.isArabicLanguage)
    property string title: isRtl ? "حفظ في المفضلة" : qsTr("Save as favorite")
    property alias name: nameField.text

    canAccept: nameField.text.trim().length > 0

    Column {
        width: parent.width
        spacing: Theme.paddingMedium

        DialogHeader {
            title: dialog.title
            acceptText: isRtl ? "حفظ" : qsTr("Save")
            cancelText: isRtl ? "إلغاء" : qsTr("Cancel")
        }

        TextField {
            id: nameField
            width: parent.width
            label: isRtl ? "اسم الموقع المفضل" : qsTr("Favorite name")
            placeholderText: isRtl ? "مثال: المنزل، العمل، السفر" : qsTr("e.g. Home, Work, Travel")
            focus: true
            EnterKey.iconSource: "image://theme/icon-m-enter-accept"
            EnterKey.enabled: text.trim().length > 0
            EnterKey.onClicked: dialog.accept()
        }

        Item {
            width: parent.width
            height: Theme.paddingLarge
        }

        Button {
            anchors.horizontalCenter: parent.horizontalCenter
            text: isRtl ? "حفظ" : qsTr("Save")
            enabled: dialog.canAccept
            preferredWidth: Theme.buttonWidthMedium
            onClicked: dialog.accept()
        }
    }
}
