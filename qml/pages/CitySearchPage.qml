import QtQuick 2.6
import Sailfish.Silica 1.0

Page {
    id: page
    objectName: "citySearchPage"

    onStatusChanged: {
        if (status === PageStatus.Deactivating || status === PageStatus.Inactive) {
            if (typeof prayerManager !== "undefined" && prayerManager && prayerManager.isGpsLocating) {
                prayerManager.cancelGpsLocation()
            }
        }
    }

    Component.onDestruction: {
        if (typeof prayerManager !== "undefined" && prayerManager && prayerManager.isGpsLocating) {
            prayerManager.cancelGpsLocation()
        }
    }

    readonly property bool isRtl: (typeof prayerManager !== "undefined" && prayerManager) ? prayerManager.isArabicLanguage : false
    property string queryText: ""
    property string lastSearchedQuery: ""
    property string statusMessage: ""
    property color statusColor: Theme.secondaryColor
    property bool isSearching: false
    property bool isOnline: (typeof prayerManager !== "undefined" && prayerManager) ? prayerManager.isOnline : true
    readonly property bool isOffline: !isOnline
    property bool locatingViaGps: false

    ListModel { id: resultsModel }

    Timer {
        id: searchDebounceTimer
        interval: 700
        repeat: false
        onTriggered: page.performSearch()
    }

    function performSearch() {
        searchDebounceTimer.stop()
        var clean = page.queryText ? page.queryText.trim().replace(/\s+/g, " ") : ""
        if (clean.length < 2) {
            resultsModel.clear()
            page.statusMessage = ""
            page.lastSearchedQuery = ""
            page.isSearching = false
            return
        }
        if (clean === page.lastSearchedQuery && resultsModel.count > 0) {
            page.statusMessage = ""
            page.isSearching = false
            return
        }
        page.lastSearchedQuery = clean
        if (page.isOffline) {
            page.statusMessage = page.isRtl
                ? "الاتصال بالإنترنت معطّل. يرجى تفعيل الإنترنت للبحث عن مدينة."
                : qsTr("Network access is disabled. Please connect to the internet to search.")
            page.statusColor = "#ff5555"
            page.isSearching = false
        } else {
            page.isSearching = true
            page.statusMessage = page.isRtl ? "جارٍ البحث عن المدينة…" : qsTr("Searching for city\u2026")
            page.statusColor = Theme.secondaryColor
            prayerManager.searchCity(clean)
        }
    }

    function handleResults(results) {
        page.isSearching = false
        searchDebounceTimer.stop()
        resultsModel.clear()
        if (results && results.length > 0) {
            for (var i = 0; i < results.length; i++) {
                var r = results[i]
                resultsModel.append({
                    name: (r && r.name) ? String(r.name) : "",
                    country: (r && r.country) ? String(r.country) : "",
                    countryCode: (r && r.countryCode) ? String(r.countryCode) : "",
                    admin1: (r && r.admin1) ? String(r.admin1) : "",
                    latitude: (r && r.latitude) ? Number(r.latitude) : 0.0,
                    longitude: (r && r.longitude) ? Number(r.longitude) : 0.0,
                    timezone: (r && r.timezone) ? String(r.timezone) : ""
                })
            }
            page.statusMessage = ""
        } else {
            page.statusMessage = page.isRtl
                ? "لم يتم العثور على نتائج. جرب كتابة الاسم بطريقة أخرى أو تأكد من تشغيل الإنترنت."
                : qsTr("No matches found. Try a different spelling or check your connection.")
            page.statusColor = Theme.secondaryColor
        }
    }

    function handleSearchFailed(error) {
        page.isSearching = false
        searchDebounceTimer.stop()
        if (page.isOffline || (error && error.indexOf("Network access is disabled") !== -1)) {
            page.isOnline = prayerManager.checkOnlineStatus()
            page.statusMessage = page.isRtl
                ? "الاتصال بالإنترنت معطّل. يرجى تفعيل الإنترنت للبحث عن مدينة."
                : qsTr("Network access is disabled. Please connect to the internet to search.")
            page.statusColor = "#ff5555"
        } else {
            page.statusMessage = page.isRtl
                ? ("تعذر البحث (" + (error || "خطأ في الشبكة") + "). تأكد من تشغيل الإنترنت.")
                : (qsTr("Search failed: ") + (error || qsTr("Network error")))
            page.statusColor = "#ff5555"
        }
    }

    Connections {
        target: prayerManager.geocoder
        onResultsReady: page.handleResults(results)
        onSearchFailed: page.handleSearchFailed(error)
        onOnlineStateChanged: page.isOnline = isOnline
    }

    Connections {
        target: prayerManager
        onGpsLocationReceived: {
            if (page.locatingViaGps) {
                page.locatingViaGps = false
                page.isSearching = false
                page.statusMessage = page.isRtl ? "تم حفظ الموقع بنجاح" : qsTr("Location saved successfully")
                page.statusColor = prayerManager.accentColor
                pageStack.pop()
            }
        }
        onGpsLocationError: {
            if (page.locatingViaGps) {
                page.locatingViaGps = false
                page.isSearching = false
                if (errorCode === 3) {
                    page.statusMessage = page.isRtl
                        ? "خدمات الموقع معطلة. يرجى تفعيل GPS في الهاتف."
                        : qsTr("Location services are disabled. Please enable GPS.")
                } else if (errorCode === 2) {
                    page.statusMessage = page.isRtl
                        ? "تم رفض إذن الوصول إلى الموقع."
                        : qsTr("Location permission was denied.")
                } else if (errorCode === 4) {
                    page.statusMessage = page.isRtl
                        ? "انتهت مهلة البحث عن إشارة GPS. يرجى المحاولة في مكان مفتوح."
                        : qsTr("GPS search timed out. Please try outdoors.")
                } else {
                    page.statusMessage = errorMessage || (page.isRtl ? "فشل تحديد الموقع عبر GPS" : qsTr("GPS location failed"))
                }
                page.statusColor = "#ff5555"
            }
        }
    }

    Component.onCompleted: {
        page.isOnline = prayerManager.checkOnlineStatus()
    }

    Column {
        id: topBar
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        z: 2

        PageHeader {
            id: header
            title: page.isRtl ? "البحث عن مدينة" : qsTr("Find a city")
        }

        Rectangle {
            id: offlineBanner
            visible: page.isOffline
            width: parent.width
            height: visible ? (offlineLabel.paintedHeight + 2 * Theme.paddingMedium) : 0
            color: Qt.rgba(0.9, 0.15, 0.15, 0.2)
            border.color: "#e53935"
            border.width: 1

            Label {
                font.family: prayerManager.arabicFontFamily.length > 0 ? prayerManager.arabicFontFamily : Theme.fontFamily
                id: offlineLabel
                anchors.centerIn: parent
                width: parent.width - 2 * Theme.horizontalPageMargin
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                font.pixelSize: Math.round(Theme.fontSizeSmall * prayerManager.fontScale)
                font.bold: true
                color: "#ff5252"
                text: page.isRtl
                      ? "الاتصال بالإنترنت معطّل. يرجى تفعيل الإنترنت للبحث عن مدينة."
                      : qsTr("Network access is disabled. Please connect to the internet to search for a city.")
            }
        }

        Row {
            id: searchRow
            width: parent.width - 2 * Theme.horizontalPageMargin
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Theme.paddingSmall
            layoutDirection: page.isRtl ? Qt.RightToLeft : Qt.LeftToRight

            SearchField {
                id: searchField
                width: parent.width - searchBtn.width - Theme.paddingSmall
                placeholderText: page.isRtl ? "اكتب اسم المدينة بالكامل..." : qsTr("Type full city name...")
                EnterKey.iconSource: "image://theme/icon-m-enter-search"
                EnterKey.onClicked: {
                    Qt.inputMethod.hide()
                    page.performSearch()
                }
                onTextChanged: {
                    var clean = text ? text.trim().replace(/\s+/g, " ") : ""
                    page.queryText = clean
                    if (clean.length < 2) {
                        searchDebounceTimer.stop()
                        page.lastSearchedQuery = ""
                        resultsModel.clear()
                        page.statusMessage = ""
                        page.isSearching = false
                        return
                    }
                    if (clean === page.lastSearchedQuery) {
                        return
                    }
                    searchDebounceTimer.restart()
                }
            }

            Button {
                id: searchBtn
                anchors.verticalCenter: parent.verticalCenter
                text: page.isRtl ? "بحث" : qsTr("Search")
                preferredWidth: Theme.buttonWidthExtraSmall
                onClicked: {
                    Qt.inputMethod.hide()
                    page.performSearch()
                }
            }
        }

        Item {
            width: parent.width
            height: Theme.paddingSmall
            visible: gpsSearchBtn.visible
        }

        BackgroundItem {
            id: gpsSearchBtn
            anchors.horizontalCenter: parent.horizontalCenter
            width: parent.width - 2 * Theme.horizontalPageMargin
            height: Math.max(Theme.itemSizeSmall, gpsSearchRow.implicitHeight + Theme.paddingMedium * 1.4)
            visible: (typeof prayerManager !== "undefined" && prayerManager && prayerManager.hasGps)
            enabled: !(typeof prayerManager !== "undefined" && prayerManager && prayerManager.isGpsLocating)
            opacity: enabled ? 1.0 : 0.55
            onClicked: {
                Qt.inputMethod.hide()
                page.locatingViaGps = true
                page.isSearching = true
                page.statusMessage = page.isRtl ? "جارٍ تحديد موقعك عبر GPS…" : qsTr("Acquiring GPS location…")
                page.statusColor = prayerManager.accentColor
                prayerManager.requestGpsLocation(true)
            }

            Rectangle {
                anchors.fill: parent
                radius: Theme.paddingSmall
                color: gpsSearchBtn.highlighted ? Theme.rgba(prayerManager.accentColor, 0.28) : Theme.rgba(prayerManager.accentColor, 0.14)
                border.color: prayerManager.accentColor
                border.width: 1
            }

            Row {
                id: gpsSearchRow
                anchors {
                    left: parent.left
                    right: parent.right
                    leftMargin: Theme.paddingMedium
                    rightMargin: Theme.paddingMedium
                    verticalCenter: parent.verticalCenter
                }
                spacing: Theme.paddingSmall
                layoutDirection: page.isRtl ? Qt.RightToLeft : Qt.LeftToRight

                Icon {
                    id: gpsSearchIcon
                    width: Theme.iconSizeSmall
                    height: Theme.iconSizeSmall
                    sourceSize: Qt.size(Theme.iconSizeSmall, Theme.iconSizeSmall)
                    source: Qt.resolvedUrl("../icons/ic_gps.svg")
                    color: prayerManager.accentColor
                    anchors.verticalCenter: parent.verticalCenter
                }

                Label {
                    font.family: prayerManager.arabicFontFamily.length > 0 ? prayerManager.arabicFontFamily : Theme.fontFamily
                    width: Math.max(0, parent.width - gpsSearchIcon.width - parent.spacing)
                    horizontalAlignment: Text.AlignHCenter
                    text: page.isRtl ? "استخدام موقعي الحالي (GPS)" : qsTr("Use current GPS location")
                    font.pixelSize: Math.round(Theme.fontSizeSmall * prayerManager.fontScale)
                    font.bold: true
                    color: prayerManager.accentColor
                    maximumLineCount: 1
                    fontSizeMode: Text.HorizontalFit
                    minimumPixelSize: Theme.fontSizeTiny
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
        }

        Column {
            id: statusArea
            width: parent.width
            spacing: Theme.paddingSmall
            visible: page.isSearching || page.statusMessage.length > 0

            Item { width: parent.width; height: Theme.paddingSmall }

            BusyIndicator {
                anchors.horizontalCenter: parent.horizontalCenter
                running: page.isSearching
                visible: page.isSearching
                size: BusyIndicatorSize.Medium
            }

            Label {
                font.family: prayerManager.arabicFontFamily.length > 0 ? prayerManager.arabicFontFamily : Theme.fontFamily
                anchors.horizontalCenter: parent.horizontalCenter
                width: parent.width - 2 * Theme.horizontalPageMargin
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                color: page.statusColor
                font.pixelSize: Math.round(Theme.fontSizeSmall * prayerManager.fontScale)
                text: page.statusMessage
                visible: text.length > 0
            }

            Item { width: parent.width; height: Theme.paddingSmall }
        }
    }

    SilicaListView {
        id: listView
        anchors.top: topBar.bottom
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        clip: true
        model: resultsModel

        PullDownMenu {
            MenuItem {
                text: page.isRtl ? "تحديد على الخريطة" : qsTr("Pick on map instead")
                onClicked: pageStack.push(Qt.resolvedUrl("CityMapPage.qml"))
            }
        }

        delegate: ListItem {
            id: listItem
            width: listView.width
            contentHeight: Theme.itemSizeMedium

            Column {
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: Theme.horizontalPageMargin
                anchors.rightMargin: Theme.horizontalPageMargin

                Label {
                    font.family: prayerManager.arabicFontFamily.length > 0 ? prayerManager.arabicFontFamily : Theme.fontFamily
                    width: parent.width
                    text: name + (admin1 ? (", " + admin1) : "")
                    color: listItem.highlighted ? prayerManager.accentColor : Theme.primaryColor
                    horizontalAlignment: page.isRtl ? Text.AlignRight : Text.AlignLeft
                    truncationMode: TruncationMode.Fade
                }
                Label {
                    font.family: prayerManager.arabicFontFamily.length > 0 ? prayerManager.arabicFontFamily : Theme.fontFamily
                    width: parent.width
                    text: country + (timezone ? ("  \u00b7  " + timezone) : "")
                    font.pixelSize: Math.round(Theme.fontSizeExtraSmall * prayerManager.fontScale)
                    color: Theme.secondaryColor
                    horizontalAlignment: page.isRtl ? Text.AlignRight : Text.AlignLeft
                    truncationMode: TruncationMode.Fade
                }
            }
            onClicked: {
                prayerManager.selectCity(name, country, latitude, longitude, timezone, countryCode)
                pageStack.pop()
            }
        }
        VerticalScrollDecorator {}
    }
}
