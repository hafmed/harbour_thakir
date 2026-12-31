import QtQuick 2.6
import QtMultimedia 5.6
import Sailfish.Silica 1.0

Page {
    id: page
    objectName: "fortyNawawiPage"

    readonly property bool isRtl: Qt.application.layoutDirection === Qt.RightToLeft || prayerManager.isArabicLanguage

    property var allHadiths: []
    property var filteredHadiths: []
    property string searchQuery: ""
    property int selectedIndex: -1   // -1 = list mode, >= 0 = detail mode (index in allHadiths)
    property bool showExplanation: true
    property bool isPlayingAudio: false
    property string audioErrorText: ""

    // Intercept Back key when in detail view so it returns to the list first
    backNavigation: selectedIndex < 0
    Keys.onReleased: {
        if (event.key === Qt.Key_Back && selectedIndex >= 0) {
            stopAudio()
            selectedIndex = -1
            event.accepted = true
        }
    }

    function applyFilter() {
        var q = searchQuery.trim()
        if (q.length === 0) {
            filteredHadiths = allHadiths
            return
        }
        var lower = q.toLowerCase()
        var res = []
        for (var i = 0; i < allHadiths.length; i++) {
            var item = allHadiths[i]
            if ((item.title && item.title.toLowerCase().indexOf(lower) !== -1) ||
                (item.text && item.text.toLowerCase().indexOf(lower) !== -1) ||
                (item.index && item.index.toString() === q)) {
                res.push(item)
            }
        }
        filteredHadiths = res
    }

    function formatAudioSource(p) {
        if (!p) return ""
        if (p.indexOf("://") !== -1) return p
        if (p.charAt(0) === "/") return "file://" + p
        return "file:///" + p
    }

    function openHadith(idxInAll) {
        stopAudio()
        hadithPlayer.source = ""
        audioErrorText = ""
        selectedIndex = idxInAll
        showExplanation = true
        detailFlickable.contentY = 0
    }

    function playCurrentHadith() {
        if (selectedIndex < 0 || selectedIndex >= allHadiths.length) return
        audioErrorText = ""
        if (hadithPlayer.playbackState === Audio.PausedState) {
            isPlayingAudio = true
            hadithPlayer.play()
            return
        }
        if (hadithPlayer.playbackState === Audio.PlayingState) {
            return
        }
        var item = allHadiths[selectedIndex]
        if (!item || !item.soundRelPath) {
            audioErrorText = isRtl ? "ملف الصوت غير متوفر" : qsTr("Audio file unavailable")
            return
        }
        var resolved = prayerManager.resolveAthkarPath(item.soundRelPath)
        var targetUrl = formatAudioSource(resolved)
        if (hadithPlayer.source.toString() !== targetUrl) {
            hadithPlayer.source = targetUrl
        }
        isPlayingAudio = true
        hadithPlayer.play()
    }

    function pauseAudio() {
        if (hadithPlayer.playbackState === Audio.PlayingState) {
            hadithPlayer.pause()
        }
        isPlayingAudio = false
    }

    function stopAudio() {
        isPlayingAudio = false
        hadithPlayer.stop()
    }

    function formatMs(ms) {
        if (!ms || ms <= 0) return prayerManager.formatDigits("00:00")
        var totalSec = Math.floor(ms / 1000)
        var m = Math.floor(totalSec / 60)
        var s = totalSec % 60
        var mStr = (m < 10 ? "0" : "") + m
        var sStr = (s < 10 ? "0" : "") + s
        return prayerManager.formatDigits(mStr + ":" + sStr)
    }

    Audio {
        id: hadithPlayer
        onStatusChanged: {
            if (status === Audio.EndOfMedia) {
                stopAudio()
            } else if (status === Audio.InvalidMedia) {
                isPlayingAudio = false
                if (audioErrorText.length === 0) {
                    audioErrorText = isRtl ? "تعذر تشغيل ملف الصوت" : qsTr("Unable to play audio file")
                }
            } else if (status === Audio.Loaded) {
                if (isPlayingAudio && playbackState !== Audio.PlayingState) {
                    play()
                }
            }
        }
        onError: {
            console.warn("[FortyNawawi] Audio error:", error, errorString, "source:", source)
            isPlayingAudio = false
            audioErrorText = errorString && errorString.length > 0
                             ? errorString
                             : (isRtl ? "تعذر تشغيل ملف الصوت" : qsTr("Unable to play audio file"))
        }
        onPlaybackStateChanged: {
            if (playbackState === Audio.StoppedState) {
                isPlayingAudio = false
            }
        }
    }

    Component.onCompleted: {
        allHadiths = prayerManager.getFortyNawawiList()
        filteredHadiths = allHadiths
    }

    Component.onDestruction: {
        stopAudio()
    }

    // =========================================================
    // VIEW 1: 42 Hadiths Index List
    // =========================================================
    Item {
        anchors.fill: parent
        visible: selectedIndex < 0

        Column {
            anchors.fill: parent

            PageHeader {
                id: listHeader
                title: isRtl ? "الأربعون النووية" : qsTr("Forty Nawawi")
                description: isRtl
                             ? (prayerManager.formatDigits(allHadiths.length.toString()) + " حديثاً نبوياً مع الشرح والصوت")
                             : qsTr("%1 Prophetic Hadiths with Explanation & Audio").arg(allHadiths.length)
            }

            SearchField {
                id: searchField
                width: parent.width
                placeholderText: isRtl ? "ابحث في الأحاديث النووية..." : qsTr("Search Forty Nawawi...")
                onTextChanged: {
                    searchQuery = text
                    applyFilter()
                }
            }

            SilicaListView {
                id: hadithsListView
                width: parent.width
                height: parent.height - listHeader.height - searchField.height
                clip: true
                model: filteredHadiths
                spacing: Theme.paddingSmall

                VerticalScrollDecorator {}

                delegate: BackgroundItem {
                    id: hadithDelegate
                    width: hadithsListView.width
                    height: Math.max(Theme.itemSizeLarge, cardRow.implicitHeight + Theme.paddingMedium * 2)

                    Rectangle {
                        anchors {
                            fill: parent
                            leftMargin: Theme.horizontalPageMargin
                            rightMargin: Theme.horizontalPageMargin
                        }
                        radius: Theme.paddingSmall
                        color: hadithDelegate.highlighted
                               ? Theme.rgba(prayerManager.accentColor, 0.25)
                               : Theme.rgba(Theme.primaryColor, 0.06)
                        border.color: Theme.rgba(prayerManager.accentColor, 0.28)
                        border.width: 1

                        Row {
                            id: cardRow
                            anchors {
                                left: parent.left
                                right: parent.right
                                verticalCenter: parent.verticalCenter
                                margins: Theme.paddingMedium
                            }
                            spacing: Theme.paddingMedium
                            layoutDirection: isRtl ? Qt.RightToLeft : Qt.LeftToRight

                            Rectangle {
                                width: Math.max(36, Theme.iconSizeSmall * 1.15)
                                height: width
                                radius: width / 2
                                anchors.verticalCenter: parent.verticalCenter
                                color: Theme.rgba(prayerManager.accentColor, 0.18)
                                border.color: Theme.rgba(prayerManager.accentColor, 0.5)
                                border.width: 1

                                Label {
                                    font.family: prayerManager.arabicFontFamily.length > 0 ? prayerManager.arabicFontFamily : Theme.fontFamily
                                    anchors.centerIn: parent
                                    text: prayerManager.formatDigits(modelData.index.toString())
                                    font.pixelSize: Math.round(Theme.fontSizeSmall * prayerManager.fontScale)
                                    font.bold: true
                                    color: prayerManager.accentColor
                                }
                            }

                            Column {
                                width: parent.width - Math.max(36, Theme.iconSizeSmall * 1.15) - parent.spacing
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 4

                                Label {
                                    font.family: prayerManager.arabicFontFamily.length > 0 ? prayerManager.arabicFontFamily : Theme.fontFamily
                                    width: parent.width
                                    text: modelData.title
                                    font.pixelSize: Math.round(Theme.fontSizeMedium * prayerManager.fontScale)
                                    font.bold: true
                                    color: Theme.primaryColor
                                    wrapMode: Text.Wrap
                                    horizontalAlignment: Text.AlignRight
                                }

                                Label {
                                    font.family: prayerManager.arabicFontFamily.length > 0 ? prayerManager.arabicFontFamily : Theme.fontFamily
                                    width: parent.width
                                    text: modelData.text
                                    font.pixelSize: Math.round(Theme.fontSizeExtraSmall * prayerManager.fontScale)
                                    color: Theme.secondaryColor
                                    maximumLineCount: 2
                                    elide: Text.ElideRight
                                    wrapMode: Text.Wrap
                                    horizontalAlignment: Text.AlignRight
                                }
                            }
                        }
                    }

                    onClicked: {
                        var targetIdx = -1
                        for (var i = 0; i < allHadiths.length; i++) {
                            if (allHadiths[i].index === modelData.index) {
                                targetIdx = i
                                break
                            }
                        }
                        if (targetIdx >= 0) {
                            openHadith(targetIdx)
                        }
                    }
                }
            }
        }
    }

    // =========================================================
    // VIEW 2: Hadith Reader, Audio Player & Explanation
    // =========================================================
    Item {
        id: detailContainer
        anchors.fill: parent
        visible: selectedIndex >= 0
        readonly property var currentHadith: (selectedIndex >= 0 && selectedIndex < allHadiths.length)
                                             ? allHadiths[selectedIndex]
                                             : ({ index: 0, title: "", text: "", explanation: "", soundRelPath: "" })

        Column {
            anchors.fill: parent

            // Top bar with Back-to-list + Prev/Next
            Item {
                id: detailTopBar
                width: parent.width
                height: Math.max(Theme.itemSizeMedium, detailTitleLbl.implicitHeight + Theme.paddingMedium)

                Rectangle {
                    anchors.fill: parent
                    color: Theme.rgba("#06101c", 0.85)
                }

                IconButton {
                    id: backToListBtn
                    anchors {
                        left: isRtl ? undefined : parent.left
                        right: isRtl ? parent.right : undefined
                        leftMargin: Theme.paddingSmall
                        rightMargin: Theme.paddingSmall
                        verticalCenter: parent.verticalCenter
                    }
                    icon.source: isRtl ? "image://theme/icon-m-right" : "image://theme/icon-m-left"
                    onClicked: {
                        stopAudio()
                        selectedIndex = -1
                    }
                }

                Label {
                    font.family: prayerManager.arabicFontFamily.length > 0 ? prayerManager.arabicFontFamily : Theme.fontFamily
                    id: detailTitleLbl
                    anchors {
                        left: isRtl ? nextHadithBtn.right : backToListBtn.right
                        right: isRtl ? backToListBtn.left : nextHadithBtn.left
                        leftMargin: Theme.paddingSmall
                        rightMargin: Theme.paddingSmall
                        verticalCenter: parent.verticalCenter
                    }
                    text: detailContainer.currentHadith.title
                    font.pixelSize: Math.round(Theme.fontSizeMedium * prayerManager.fontScale)
                    font.bold: true
                    color: prayerManager.accentColor
                    wrapMode: Text.Wrap
                    horizontalAlignment: Text.AlignHCenter
                }

                Row {
                    id: nextHadithBtn
                    anchors {
                        right: isRtl ? undefined : parent.right
                        left: isRtl ? parent.left : undefined
                        rightMargin: Theme.paddingSmall
                        leftMargin: Theme.paddingSmall
                        verticalCenter: parent.verticalCenter
                    }
                    spacing: 2

                    IconButton {
                        icon.source: isRtl ? "image://theme/icon-m-next" : "image://theme/icon-m-previous"
                        enabled: selectedIndex > 0
                        opacity: enabled ? 1.0 : 0.35
                        onClicked: {
                            if (selectedIndex > 0) openHadith(selectedIndex - 1)
                        }
                    }

                    IconButton {
                        icon.source: isRtl ? "image://theme/icon-m-previous" : "image://theme/icon-m-next"
                        enabled: selectedIndex < allHadiths.length - 1
                        opacity: enabled ? 1.0 : 0.35
                        onClicked: {
                            if (selectedIndex < allHadiths.length - 1) openHadith(selectedIndex + 1)
                        }
                    }
                }
            }

            SilicaFlickable {
                id: detailFlickable
                width: parent.width
                height: parent.height - detailTopBar.height
                contentHeight: detailCol.height + Theme.paddingLarge * 2
                clip: true

                VerticalScrollDecorator {}

                Column {
                    id: detailCol
                    width: parent.width
                    spacing: Theme.paddingMedium

                    Item { width: 1; height: Theme.paddingSmall }

                    // Audio Player Card
                    Rectangle {
                        x: Theme.horizontalPageMargin
                        width: parent.width - 2 * Theme.horizontalPageMargin
                        height: audioCol.implicitHeight + Theme.paddingMedium * 2
                        radius: Theme.paddingSmall
                        color: Theme.rgba(prayerManager.accentColor, 0.14)
                        border.color: Theme.rgba(prayerManager.accentColor, 0.40)
                        border.width: 1

                        Column {
                            id: audioCol
                            anchors {
                                left: parent.left
                                right: parent.right
                                verticalCenter: parent.verticalCenter
                                margins: Theme.paddingMedium
                            }
                            spacing: Theme.paddingSmall

                            Row {
                                id: audioControlsRow
                                width: parent.width
                                spacing: Theme.paddingSmall
                                layoutDirection: isRtl ? Qt.RightToLeft : Qt.LeftToRight

                                IconButton {
                                    id: playBtn
                                    anchors.verticalCenter: parent.verticalCenter
                                    icon.source: isPlayingAudio ? "image://theme/icon-m-pause" : "image://theme/icon-m-play"
                                    onClicked: {
                                        if (isPlayingAudio) pauseAudio()
                                        else playCurrentHadith()
                                    }
                                }

                                IconButton {
                                    id: stopBtn
                                    anchors.verticalCenter: parent.verticalCenter
                                    icon.source: "image://theme/icon-m-clear"
                                    enabled: isPlayingAudio || hadithPlayer.playbackState !== Audio.StoppedState
                                    opacity: enabled ? 1.0 : 0.4
                                    onClicked: stopAudio()
                                }

                                Column {
                                    width: Math.max(0, audioControlsRow.width - playBtn.width - stopBtn.width - audioControlsRow.spacing * 2)
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 2

                                    Label {
                                        font.family: prayerManager.arabicFontFamily.length > 0 ? prayerManager.arabicFontFamily : Theme.fontFamily
                                        width: parent.width
                                        text: isRtl ? "الاستماع للحديث" : qsTr("Listen to Hadith")
                                        font.pixelSize: Math.round(Theme.fontSizeSmall * prayerManager.fontScale)
                                        font.bold: true
                                        color: Theme.primaryColor
                                        horizontalAlignment: isRtl ? Text.AlignRight : Text.AlignLeft
                                    }

                                    Label {
                                        font.family: prayerManager.arabicFontFamily.length > 0 ? prayerManager.arabicFontFamily : Theme.fontFamily
                                        width: parent.width
                                        text: formatMs(hadithPlayer.position) + " / " + formatMs(hadithPlayer.duration)
                                        font.pixelSize: Math.round(Theme.fontSizeExtraSmall * prayerManager.fontScale)
                                        color: Theme.secondaryColor
                                        horizontalAlignment: isRtl ? Text.AlignRight : Text.AlignLeft
                                    }
                                }
                            }

                            ProgressBar {
                                width: parent.width
                                minimumValue: 0
                                maximumValue: hadithPlayer.duration > 0 ? hadithPlayer.duration : 100
                                value: hadithPlayer.duration > 0 ? hadithPlayer.position : 0
                            }

                            Label {
                                font.family: prayerManager.arabicFontFamily.length > 0 ? prayerManager.arabicFontFamily : Theme.fontFamily
                                visible: audioErrorText.length > 0
                                width: parent.width
                                text: audioErrorText
                                font.pixelSize: Math.round(Theme.fontSizeExtraSmall * prayerManager.fontScale)
                                color: "#ff8a80"
                                wrapMode: Text.Wrap
                                horizontalAlignment: isRtl ? Text.AlignRight : Text.AlignLeft
                            }
                        }
                    }

                    // Hadith Text Card
                    Rectangle {
                        x: Theme.horizontalPageMargin
                        width: parent.width - 2 * Theme.horizontalPageMargin
                        height: hadithTextCol.implicitHeight + Theme.paddingMedium * 2
                        radius: Theme.paddingSmall
                        color: Theme.rgba(Theme.primaryColor, 0.06)
                        border.color: Theme.rgba(Theme.secondaryColor, 0.28)
                        border.width: 1

                        Column {
                            id: hadithTextCol
                            anchors {
                                left: parent.left
                                right: parent.right
                                verticalCenter: parent.verticalCenter
                                margins: Theme.paddingMedium
                            }
                            spacing: Theme.paddingSmall

                            Label {
                                font.family: prayerManager.arabicFontFamily.length > 0 ? prayerManager.arabicFontFamily : Theme.fontFamily
                                width: parent.width
                                text: isRtl ? "نص الحديث" : qsTr("Hadith Text")
                                font.pixelSize: Math.round(Theme.fontSizeSmall * prayerManager.fontScale)
                                font.bold: true
                                color: prayerManager.accentColor
                                horizontalAlignment: Text.AlignRight
                            }

                            Label {
                                width: parent.width
                                text: detailContainer.currentHadith.text
                                font.pixelSize: Math.round(Theme.fontSizeMedium * prayerManager.fontScale)
                                font.family: prayerManager.arabicFontFamily.length > 0 ? prayerManager.arabicFontFamily : Theme.fontFamily
                                lineHeight: 1.15
                                color: Theme.primaryColor
                                wrapMode: Text.Wrap
                                horizontalAlignment: Text.AlignRight
                            }

                            Row {
                                anchors.right: parent.right
                                spacing: Theme.paddingSmall

                                Button {
                                    preferredWidth: Theme.buttonWidthSmall
                                    text: isRtl ? "نسخ" : qsTr("Copy")
                                    onClicked: {
                                        var h = detailContainer.currentHadith
                                        var content = h.title + "\n\n" + h.text + "\n\n(تطبيق ذاكر • Thakir)"
                                        quranManager.copyToClipboard(content)
                                    }
                                }
                            }
                        }
                    }

                    // Explanation Card (شرح الحديث)
                    Rectangle {
                        x: Theme.horizontalPageMargin
                        width: parent.width - 2 * Theme.horizontalPageMargin
                        visible: detailContainer.currentHadith.explanation && detailContainer.currentHadith.explanation.length > 0
                        height: expCol.implicitHeight + Theme.paddingMedium * 2
                        radius: Theme.paddingSmall
                        color: Theme.rgba(Theme.primaryColor, 0.04)
                        border.color: Theme.rgba(prayerManager.accentColor, 0.25)
                        border.width: 1

                        Column {
                            id: expCol
                            anchors {
                                left: parent.left
                                right: parent.right
                                verticalCenter: parent.verticalCenter
                                margins: Theme.paddingMedium
                            }
                            spacing: Theme.paddingSmall

                            BackgroundItem {
                                width: parent.width
                                height: Math.max(Theme.itemSizeSmall, expHeaderRow.implicitHeight + Theme.paddingSmall)
                                onClicked: showExplanation = !showExplanation

                                Row {
                                    id: expHeaderRow
                                    anchors {
                                        left: parent.left
                                        right: parent.right
                                        verticalCenter: parent.verticalCenter
                                    }
                                    layoutDirection: isRtl ? Qt.RightToLeft : Qt.LeftToRight
                                    spacing: Theme.paddingSmall

                                    Label {
                                        font.family: prayerManager.arabicFontFamily.length > 0 ? prayerManager.arabicFontFamily : Theme.fontFamily
                                        width: parent.width - expArrow.width - parent.spacing
                                        text: isRtl ? "شرح الحديث وفوائده" : qsTr("Explanation & Benefits")
                                        font.pixelSize: Math.round(Theme.fontSizeSmall * prayerManager.fontScale)
                                        font.bold: true
                                        color: prayerManager.accentColor
                                        horizontalAlignment: Text.AlignRight
                                        anchors.verticalCenter: parent.verticalCenter
                                    }

                                    Image {
                                        id: expArrow
                                        source: (showExplanation ? "image://theme/icon-m-up?" : "image://theme/icon-m-down?") + Theme.secondaryColor
                                        width: 18
                                        height: 18
                                        sourceSize: Qt.size(18, 18)
                                        anchors.verticalCenter: parent.verticalCenter
                                    }
                                }
                            }

                            Label {
                                font.family: prayerManager.arabicFontFamily.length > 0 ? prayerManager.arabicFontFamily : Theme.fontFamily
                                visible: showExplanation
                                width: parent.width
                                text: detailContainer.currentHadith.explanation
                                font.pixelSize: Math.round(Theme.fontSizeSmall * prayerManager.fontScale)
                                lineHeight: 1.25
                                color: Theme.primaryColor
                                wrapMode: Text.Wrap
                                horizontalAlignment: Text.AlignRight
                            }
                        }
                    }
                }
            }
        }
    }
}
