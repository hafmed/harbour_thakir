import QtQuick 2.6
import Sailfish.Silica 1.0

Dialog {
    id: dialog
    allowedOrientations: Orientation.All

    readonly property bool isRtl: prayerManager.isArabicLanguage
    property int selectedSurah: 1
    property string searchQuery: ""
    property var allSurahs: []

    canAccept: true

    Component.onCompleted: {
        allSurahs = quranManager.getSurahs()
        filterList()
    }

    onSearchQueryChanged: filterList()

    function filterList() {
        surahsModel.clear()
        var list = allSurahs
        if (!list || list.length === 0) {
            list = quranManager.getSurahs()
            allSurahs = list
        }
        var query = searchQuery.trim().toLowerCase()
        for (var i = 0; i < list.length; ++i) {
            var s = list[i]
            var sNum = s.number ? s.number.toString() : ""
            var nameAr = s.name_ar || ""
            var nameEn = s.name_en || ""

            if (!query || sNum === query || nameAr.toLowerCase().indexOf(query) !== -1 || nameEn.toLowerCase().indexOf(query) !== -1) {
                surahsModel.append({
                    number: s.number,
                    nameAr: nameAr,
                    nameEn: nameEn,
                    revelationType: s.revelation_type || "",
                    totalVerses: s.total_verses || 0
                })
            }
        }
    }

    ListModel {
        id: surahsModel
    }

    SilicaListView {
        id: listView
        anchors.fill: parent
        model: surahsModel
        clip: true

        header: Column {
            width: listView.width

            DialogHeader {
                title: isRtl ? "اختر السورة" : qsTr("Select Surah")
                acceptText: isRtl ? "اختيار" : qsTr("Select")
                cancelText: isRtl ? "إلغاء" : qsTr("Cancel")
            }

            SearchField {
                width: parent.width
                placeholderText: isRtl ? "ابحث بالاسم أو الرقم..." : qsTr("Search by name or number...")
                text: dialog.searchQuery
                onTextChanged: dialog.searchQuery = text
            }
        }

        delegate: BackgroundItem {
            id: delegateItem
            width: listView.width
            height: Theme.itemSizeMedium

            readonly property bool isCurrent: model.number === dialog.selectedSurah

            Rectangle {
                anchors.fill: parent
                color: isCurrent ? Qt.rgba(46/255, 176/255, 228/255, 0.18) : (delegateItem.highlighted ? Theme.rgba(prayerManager.accentColor, 0.15) : "transparent")
                radius: 4
            }

            Row {
                anchors.fill: parent
                anchors.leftMargin: Theme.horizontalPageMargin
                anchors.rightMargin: Theme.horizontalPageMargin
                spacing: Theme.paddingMedium
                layoutDirection: isRtl ? Qt.RightToLeft : Qt.LeftToRight

                Rectangle {
                    width: Theme.itemSizeSmall
                    height: Theme.itemSizeSmall
                    radius: width / 2
                    color: isCurrent ? prayerManager.accentColor : Theme.rgba(prayerManager.accentColor, 0.2)
                    border.color: prayerManager.accentColor
                    border.width: 1
                    anchors.verticalCenter: parent.verticalCenter

                    Label {
                        font.family: prayerManager.arabicFontFamily.length > 0 ? prayerManager.arabicFontFamily : Theme.fontFamily
                        anchors.centerIn: parent
                        text: prayerManager.formatDigits(model.number.toString())
                        font.pixelSize: Math.round(Theme.fontSizeExtraSmall * prayerManager.fontScale)
                        font.bold: true
                        color: isCurrent ? "#000000" : Theme.primaryColor
                    }
                }

                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - Theme.itemSizeSmall - Theme.paddingMedium

                    Label {
                        font.family: prayerManager.arabicFontFamily.length > 0 ? prayerManager.arabicFontFamily : Theme.fontFamily
                        width: parent.width
                        text: isRtl ? model.nameAr : (model.nameEn + " (" + model.nameAr + ")")
                        font.pixelSize: Math.round(Theme.fontSizeMedium * prayerManager.fontScale)
                        font.bold: isCurrent
                        color: isCurrent ? prayerManager.accentColor : Theme.primaryColor
                        elide: Text.ElideRight
                    }

                    Label {
                        font.family: prayerManager.arabicFontFamily.length > 0 ? prayerManager.arabicFontFamily : Theme.fontFamily
                        width: parent.width
                        text: {
                            var rev = isRtl
                                  ? (model.revelationType === "Meccan" ? "مكية" : "مدنية")
                                  : model.revelationType
                            var versesStr = isRtl
                                  ? (prayerManager.formatDigits(model.totalVerses.toString()) + " آيات")
                                  : (model.totalVerses + " verses")
                            return rev + " • " + versesStr
                        }
                        font.pixelSize: Math.round(Theme.fontSizeExtraSmall * prayerManager.fontScale)
                        color: Theme.secondaryColor
                    }
                }
            }

            onClicked: {
                dialog.selectedSurah = model.number
                dialog.accept()
            }
        }

        VerticalScrollDecorator {}
    }
}
