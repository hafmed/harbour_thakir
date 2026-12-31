import QtQuick 2.6
import Sailfish.Silica 1.0
import QtPositioning 5.3
import QtLocation 5.3

Page {
    id: page
    objectName: "cityMapPage"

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
    property var tappedCoordinate: QtPositioning.coordinate(0, 0)
    property bool hasTapped: false
    property bool resolving: false
    property bool isOnline: (typeof prayerManager !== "undefined" && prayerManager) ? prayerManager.isOnline : true
    readonly property bool isOffline: !isOnline

    function handleResultsReady(results) {
        resolving = false
        if (!results || results.length === 0) {
            statusLabel.text = page.isRtl
                ? "لم يتم العثور على مدينة هناك. يرجى النقر بدقة أكبر على المدينة."
                : qsTr("No city found there. Try tapping more precisely on a city.")
            return
        }
        var best = results[0]
        prayerManager.selectCity(best.name, best.country, best.latitude,
                                   best.longitude, best.timezone, best.countryCode)
        pageStack.pop(pageStack.find(function(p) { return p.objectName === "mainPage" }))
    }

    function handleSearchFailed(error) {
        resolving = false
        if (isOffline || (error && error.indexOf("Network access is disabled") !== -1)) {
            page.isOnline = prayerManager.checkOnlineStatus()
            statusLabel.text = page.isRtl
                ? "الاتصال بالإنترنت معطّل. يرجى تفعيل الإنترنت لتحديد مدينة."
                : qsTr("Network access is disabled. Please connect to the internet to pick a city.")
        } else {
            statusLabel.text = (page.isRtl ? "تعذر التعرف على هذا الموقع: " : qsTr("Could not identify that location: ")) + (error || "")
        }
    }

    Connections {
        target: prayerManager.geocoder
        onResultsReady: page.handleResultsReady(results)
        onSearchFailed: page.handleSearchFailed(error)
        onOnlineStateChanged: page.isOnline = isOnline
    }

    Connections {
        target: prayerManager
        onGpsLocationReceived: {
            tappedCoordinate = QtPositioning.coordinate(latitude, longitude)
            hasTapped = true
            map.center = tappedCoordinate
            if (map.zoomLevel < 12) map.zoomLevel = 12
            statusLabel.text = page.isRtl
                ? "تم تحديد موقعك عبر GPS. اضغط «استخدام هذا الموقع» للتأكيد."
                : qsTr("Current GPS location found. Tap \u201cUse this location\u201d to confirm.")
        }
        onGpsLocationError: {
            if (errorCode === 3) {
                statusLabel.text = page.isRtl
                    ? "خدمات الموقع معطلة. يرجى تفعيل GPS في الهاتف."
                    : qsTr("Location services are disabled. Please enable GPS.")
            } else if (errorCode === 2) {
                statusLabel.text = page.isRtl
                    ? "تم رفض إذن الوصول إلى الموقع."
                    : qsTr("Location permission was denied.")
            } else if (errorCode === 4) {
                statusLabel.text = page.isRtl
                    ? "انتهت مهلة البحث عن إشارة GPS."
                    : qsTr("GPS search timed out.")
            } else {
                statusLabel.text = errorMessage || (page.isRtl ? "تعذر تحديد الموقع عبر GPS" : qsTr("GPS location failed"))
            }
        }
    }

    Component.onCompleted: {
        page.isOnline = prayerManager.checkOnlineStatus()
    }

    Item {
        anchors.fill: parent

        PageHeader {
            id: header
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            title: page.isRtl ? "تحديد مدينة على الخريطة" : qsTr("Tap a city on the map")
        }

        Rectangle {
            id: offlineBanner
            visible: isOffline
            anchors.top: header.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            height: visible ? (offlineRow.height + 2 * Theme.paddingMedium) : 0
            color: Qt.rgba(0.9, 0.15, 0.15, 0.2)
            border.color: "#e53935"
            border.width: 1
            z: 10

            Row {
                id: offlineRow
                anchors.centerIn: parent
                width: parent.width - 2 * Theme.horizontalPageMargin
                spacing: Theme.paddingSmall
                layoutDirection: page.isRtl ? Qt.RightToLeft : Qt.LeftToRight

                Text {
                    font.family: prayerManager.arabicFontFamily.length > 0 ? prayerManager.arabicFontFamily : Theme.fontFamily
                    text: "⚠️"
                    font.pixelSize: Math.round(Theme.fontSizeMedium * prayerManager.fontScale)
                    anchors.verticalCenter: parent.verticalCenter
                }

                Label {
                    font.family: prayerManager.arabicFontFamily.length > 0 ? prayerManager.arabicFontFamily : Theme.fontFamily
                    width: parent.width - Theme.fontSizeMedium - Theme.paddingMedium
                    anchors.verticalCenter: parent.verticalCenter
                    horizontalAlignment: page.isRtl ? Text.AlignRight : Text.AlignLeft
                    wrapMode: Text.Wrap
                    font.pixelSize: Math.round(Theme.fontSizeSmall * prayerManager.fontScale)
                    font.bold: true
                    color: "#ff5252"
                    text: page.isRtl
                          ? "الاتصال بالإنترنت معطّل. يرجى تفعيل الإنترنت لاستخدام الخريطة وتحديد مدينة."
                          : qsTr("Network access is disabled. Please connect to the internet to use the map and pick a city.")
                }
            }
        }

        Map {
            id: map
            anchors.top: offlineBanner.visible ? offlineBanner.bottom : header.bottom
            anchors.bottom: footer.top
            anchors.left: parent.left
            anchors.right: parent.right
            plugin: Plugin { name: "osm" }
            center: QtPositioning.coordinate(28.0, 2.0)
            zoomLevel: 5
            Component.onCompleted: {
                map.center = QtPositioning.coordinate(28.0, 2.0)
                map.zoomLevel = 5.0
            }

            MapQuickItem {
                visible: hasTapped
                coordinate: tappedCoordinate
                anchorPoint.x: pin.width / 2
                anchorPoint.y: pin.height
                sourceItem: Rectangle {
                    id: pin
                    width: Theme.iconSizeSmall
                    height: width
                    radius: width / 2
                    color: prayerManager.accentColor
                    border.color: "white"
                    border.width: 2
                }
            }

            MouseArea {
                anchors.fill: parent
                onClicked: {
                    if (isOffline) {
                        statusLabel.text = page.isRtl
                            ? "⚠️ الاتصال بالإنترنت معطّل. يرجى تفعيل الإنترنت لتحديد مدينة."
                            : qsTr("Network access is disabled. Please connect to the internet to pick a city.")
                        return
                    }
                    tappedCoordinate = map.toCoordinate(Qt.point(mouse.x, mouse.y))
                    hasTapped = true
                    statusLabel.text = page.isRtl
                        ? "تم تحديد الموقع - اضغط «استخدام هذا الموقع» للتأكيد"
                        : qsTr("Pinned - tap \u201cUse this location\u201d to confirm")
                }
            }
        }

        Rectangle {
            id: offlineMapOverlay
            visible: isOffline
            anchors.centerIn: map
            width: Math.min(parent.width - 2 * Theme.horizontalPageMargin, 480)
            height: offlineOverlayCol.height + 2 * Theme.paddingLarge
            radius: Theme.paddingMedium
            color: Qt.rgba(0.08, 0.08, 0.1, 0.94)
            border.color: "#e53935"
            border.width: 1.5
            z: 15

            Column {
                id: offlineOverlayCol
                anchors.centerIn: parent
                width: parent.width - 2 * Theme.paddingLarge
                spacing: Theme.paddingMedium

                Text {
                    font.family: prayerManager.arabicFontFamily.length > 0 ? prayerManager.arabicFontFamily : Theme.fontFamily
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "📡"
                    font.pixelSize: Math.round(Theme.fontSizeHuge * prayerManager.fontScale)
                }

                Label {
                    font.family: prayerManager.arabicFontFamily.length > 0 ? prayerManager.arabicFontFamily : Theme.fontFamily
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    font.pixelSize: Math.round(Theme.fontSizeMedium * prayerManager.fontScale)
                    font.bold: true
                    color: "#ff5252"
                    text: page.isRtl ? "يلزم الاتصال بالإنترنت" : qsTr("Internet Connection Required")
                }

                Label {
                    font.family: prayerManager.arabicFontFamily.length > 0 ? prayerManager.arabicFontFamily : Theme.fontFamily
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    font.pixelSize: Math.round(Theme.fontSizeSmall * prayerManager.fontScale)
                    color: Theme.primaryColor
                    text: page.isRtl
                          ? "لا يمكن تحميل الخريطة أو التعرف على المدينة بدون اتصال بالإنترنت. يرجى تفعيل Wi-Fi أو بيانات الهاتف."
                          : qsTr("Map tiles and city location lookup require an active internet connection. Please enable Wi-Fi or mobile data.")
                }

                Button {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: page.isRtl ? "إعادة المحاولة" : qsTr("Check connection")
                    onClicked: {
                        page.isOnline = prayerManager.checkOnlineStatus()
                    }
                }
            }
        }

        Column {
            id: footer
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottomMargin: Theme.paddingSmall
            spacing: Theme.paddingSmall

            Label {
                font.family: prayerManager.arabicFontFamily.length > 0 ? prayerManager.arabicFontFamily : Theme.fontFamily
                id: statusLabel
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin
                wrapMode: Text.Wrap
                horizontalAlignment: page.isRtl ? Text.AlignRight : Text.AlignLeft
                color: isOffline ? "#ff5252" : Theme.secondaryColor
                font.bold: isOffline
                text: isOffline
                      ? (page.isRtl ? "الاتصال بالإنترنت معطّل. يرجى تفعيل الإنترنت لتحديد مدينة." : qsTr("Network access is disabled. Please connect to the internet to pick a city."))
                      : (hasTapped ? (page.isRtl ? "تم تحديد الموقع - اضغط «استخدام هذا الموقع» للتأكيد" : qsTr("Pinned - tap \u201cUse this location\u201d to confirm"))
                                   : (page.isRtl ? "حرّك الخريطة وقرّبها، ثم انقر على المدينة" : qsTr("Pan and zoom, then tap a city")))
            }

            Row {
                id: mapFooterBtns
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin
                spacing: Theme.paddingSmall
                layoutDirection: page.isRtl ? Qt.RightToLeft : Qt.LeftToRight
                readonly property bool showGps: (typeof prayerManager !== "undefined" && prayerManager && prayerManager.hasGps)
                readonly property real btnHeight: Math.max(
                    Theme.itemSizeSmall,
                    useLocLbl.implicitHeight + Theme.paddingSmall * 1.6,
                    myGpsLbl.implicitHeight + Theme.paddingSmall * 1.6
                )

                BackgroundItem {
                    id: useLocBtn
                    width: mapFooterBtns.showGps ? (parent.width - parent.spacing) / 2 : parent.width
                    height: mapFooterBtns.btnHeight
                    enabled: !isOffline && hasTapped && !resolving
                    opacity: enabled ? 1.0 : 0.45
                    onClicked: {
                        if (isOffline) {
                            statusLabel.text = page.isRtl
                                ? "الاتصال بالإنترنت معطّل. يرجى تفعيل الإنترنت لتحديد مدينة."
                                : qsTr("Network access is disabled. Please connect to the internet to pick a city.")
                            return
                        }
                        resolving = true
                        statusLabel.text = page.isRtl ? "جارٍ التعرف على اسم المدينة…" : qsTr("Looking up city name\u2026")
                        prayerManager.geocoder.reverseSearch(tappedCoordinate.latitude, tappedCoordinate.longitude)
                    }

                    Rectangle {
                        anchors.fill: parent
                        radius: Theme.paddingSmall
                        color: useLocBtn.highlighted ? Theme.rgba(prayerManager.accentColor, 0.25) : Theme.rgba(Theme.primaryColor, 0.08)
                        border.color: Theme.rgba(Theme.secondaryColor, 0.35)
                        border.width: 1
                    }

                    Label {
                        id: useLocLbl
                        font.family: prayerManager.arabicFontFamily.length > 0 ? prayerManager.arabicFontFamily : Theme.fontFamily
                        anchors.centerIn: parent
                        width: Math.max(0, parent.width - Theme.paddingSmall * 2)
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                        maximumLineCount: 2
                        fontSizeMode: Text.HorizontalFit
                        minimumPixelSize: Theme.fontSizeTiny
                        font.pixelSize: Math.round(Theme.fontSizeSmall * prayerManager.fontScale)
                        color: Theme.primaryColor
                        text: isOffline
                              ? (page.isRtl ? "لا يوجد إنترنت" : qsTr("Network disabled"))
                              : (resolving ? (page.isRtl ? "جارٍ البحث…" : qsTr("Looking up\u2026"))
                                           : (page.isRtl ? "استخدام هذا الموقع" : qsTr("Use this location")))
                    }
                }

                BackgroundItem {
                    id: myGpsBtn
                    visible: mapFooterBtns.showGps
                    width: (parent.width - parent.spacing) / 2
                    height: mapFooterBtns.btnHeight
                    enabled: !(typeof prayerManager !== "undefined" && prayerManager && prayerManager.isGpsLocating)
                    opacity: enabled ? 1.0 : 0.5
                    onClicked: {
                        statusLabel.text = page.isRtl ? "جارٍ تحديد موقعك عبر GPS…" : qsTr("Acquiring GPS location…")
                        prayerManager.requestGpsLocation(false)
                    }

                    Rectangle {
                        anchors.fill: parent
                        radius: Theme.paddingSmall
                        color: myGpsBtn.highlighted ? Theme.rgba(prayerManager.accentColor, 0.28) : Theme.rgba(prayerManager.accentColor, 0.14)
                        border.color: prayerManager.accentColor
                        border.width: 1
                    }

                    Row {
                        id: myGpsRow
                        anchors {
                            left: parent.left
                            right: parent.right
                            leftMargin: Theme.paddingSmall
                            rightMargin: Theme.paddingSmall
                            verticalCenter: parent.verticalCenter
                        }
                        spacing: Theme.paddingSmall / 2
                        layoutDirection: page.isRtl ? Qt.RightToLeft : Qt.LeftToRight

                        Icon {
                            id: myGpsIcon
                            width: Theme.iconSizeSmall
                            height: Theme.iconSizeSmall
                            sourceSize: Qt.size(Theme.iconSizeSmall, Theme.iconSizeSmall)
                            source: Qt.resolvedUrl("../icons/ic_gps.svg")
                            color: prayerManager.accentColor
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        Label {
                            id: myGpsLbl
                            font.family: prayerManager.arabicFontFamily.length > 0 ? prayerManager.arabicFontFamily : Theme.fontFamily
                            width: Math.max(0, parent.width - myGpsIcon.width - parent.spacing)
                            horizontalAlignment: Text.AlignHCenter
                            wrapMode: Text.WordWrap
                            maximumLineCount: 2
                            fontSizeMode: Text.HorizontalFit
                            minimumPixelSize: Theme.fontSizeTiny
                            font.pixelSize: Math.round(Theme.fontSizeSmall * prayerManager.fontScale)
                            font.bold: true
                            color: prayerManager.accentColor
                            text: page.isRtl ? "موقعي عبر GPS" : qsTr("My GPS Location")
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }
                }
            }
        }
    }
}
