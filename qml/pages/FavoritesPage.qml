import QtQuick 2.6
import Sailfish.Silica 1.0

Page {
    id: page
    objectName: "favoritesPage"

    readonly property bool isRtl: (prayerManager && prayerManager.isArabicLanguage)

    function saveCurrentFavorite() {
        if (!prayerManager.hasCity) return
        var dialog = pageStack.push(Qt.resolvedUrl("SaveFavoriteDialog.qml"), {
            title: isRtl ? "حفظ في المفضلة" : qsTr("Save as favorite"),
            name: prayerManager.cityName
        })
        dialog.accepted.connect(function() {
            prayerManager.saveCurrentAsFavorite(dialog.name)
        })
    }

    SilicaListView {
        id: listView
        anchors.fill: parent
        model: prayerManager.favorites

        PullDownMenu {
            MenuItem {
                text: qsTr("Save current settings as favorite")
                enabled: prayerManager.hasCity
                onClicked: page.saveCurrentFavorite()
            }
        }

        header: PageHeader {
            title: qsTr("Favorites")
        }

        Item {
            anchors.centerIn: parent
            width: parent.width - 2 * Theme.horizontalPageMargin
            height: emptyStateCol.height
            visible: listView.count === 0

            Column {
                id: emptyStateCol
                anchors.centerIn: parent
                width: parent.width
                spacing: Theme.paddingLarge

                Text {
                    font.family: prayerManager.arabicFontFamily.length > 0 ? prayerManager.arabicFontFamily : Theme.fontFamily
                    width: parent.width
                    text: qsTr("No favorites saved yet")
                    color: prayerManager.accentColor
                    font.pixelSize: Math.round(Theme.fontSizeLarge * prayerManager.fontScale)
                    font.bold: true
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                }

                Text {
                    font.family: prayerManager.arabicFontFamily.length > 0 ? prayerManager.arabicFontFamily : Theme.fontFamily
                    width: parent.width
                    text: prayerManager.hasCity
                          ? (isRtl ? "احفظ مدينتك الحالية وإعداداتها للوصول السريع." : qsTr("Save your current city and settings as a quick favorite."))
                          : (isRtl ? "اختر مدينة أولاً ثم احفظها في المفضلة." : qsTr("First select a city, then save it as a favorite."))
                    color: Theme.secondaryColor
                    font.pixelSize: Math.round(Theme.fontSizeMedium * prayerManager.fontScale)
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                }

                Button {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "+ " + (isRtl ? "حفظ في المفضلة" : qsTr("Save as favorite"))
                    visible: prayerManager.hasCity
                    onClicked: page.saveCurrentFavorite()
                }
            }
        }

        footer: Item {
            width: listView.width
            height: Theme.itemSizeLarge + Theme.paddingLarge
            visible: listView.count > 0 && prayerManager.hasCity

            Button {
                anchors.centerIn: parent
                text: "+ " + (isRtl ? "حفظ في المفضلة" : qsTr("Save as favorite"))
                onClicked: page.saveCurrentFavorite()
            }
        }

        delegate: ListItem {
            id: listItem
            contentHeight: Math.max(Theme.itemSizeLarge, contentCol.implicitHeight + Theme.paddingMedium * 2)

            function openRenameDialog() {
                var dialog = pageStack.push(Qt.resolvedUrl("SaveFavoriteDialog.qml"), {
                    title: page.isRtl ? "إعادة تسمية المفضلة" : qsTr("Rename favorite"),
                    name: modelData.name
                })
                dialog.accepted.connect(function() {
                    prayerManager.renameFavorite(modelData.id, dialog.name)
                })
            }

            Item {
                anchors {
                    left: parent.left
                    right: parent.right
                    verticalCenter: parent.verticalCenter
                    leftMargin: Theme.horizontalPageMargin
                    rightMargin: Theme.horizontalPageMargin
                }
                height: contentCol.height

                Image {
                    id: favIcon
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    source: "image://theme/icon-m-favorite"
                    visible: modelData.isActive
                }

                Column {
                    id: contentCol
                    anchors {
                        left: favIcon.visible ? favIcon.right : parent.left
                        leftMargin: favIcon.visible ? Theme.paddingMedium : 0
                        right: parent.right
                        verticalCenter: parent.verticalCenter
                    }
                    spacing: 2

                    Label {
                        font.family: prayerManager.arabicFontFamily.length > 0 ? prayerManager.arabicFontFamily : Theme.fontFamily
                        width: parent.width
                        text: modelData.name
                        wrapMode: Text.Wrap
                        font.pixelSize: Math.round(Theme.fontSizeMedium * prayerManager.fontScale)
                        font.bold: modelData.isActive
                        horizontalAlignment: page.isRtl ? Text.AlignRight : Text.AlignLeft
                        color: modelData.isActive ? prayerManager.accentColor : Theme.primaryColor
                    }

                    Label {
                        font.family: prayerManager.arabicFontFamily.length > 0 ? prayerManager.arabicFontFamily : Theme.fontFamily
                        width: parent.width
                        text: {
                            var details = modelData.cityName + (modelData.countryName ? (", " + modelData.countryName) : "")
                                          + " • " + prayerManager.methodName(modelData.method)
                                          + " • " + prayerManager.madhabName(modelData.madhab)
                            return prayerManager ? prayerManager.formatDigits(details) : details
                        }
                        wrapMode: Text.Wrap
                        font.pixelSize: Math.round(Theme.fontSizeExtraSmall * prayerManager.fontScale)
                        horizontalAlignment: page.isRtl ? Text.AlignRight : Text.AlignLeft
                        color: Theme.secondaryColor
                    }
                }
            }

            onClicked: {
                prayerManager.applyFavorite(modelData.id)
                pageStack.pop(pageStack.find(function(p) { return p.objectName === "mainPage" }))
            }

            menu: ContextMenu {
                MenuItem {
                    text: qsTr("Set as active")
                    visible: !modelData.isActive
                    onClicked: prayerManager.applyFavorite(modelData.id)
                }

                MenuItem {
                    text: qsTr("Update with current settings")
                    onClicked: prayerManager.updateFavorite(modelData.id)
                }

                MenuItem {
                    text: qsTr("Rename")
                    onClicked: listItem.openRenameDialog()
                }

                MenuItem {
                    text: qsTr("Delete")
                    onClicked: listItem.remorseDelete(function() {
                        prayerManager.deleteFavorite(modelData.id)
                    })
                }
            }
        }
    }
}
