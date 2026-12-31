import QtQuick 2.6
import Sailfish.Silica 1.0

Page {
    id: page
    objectName: "quranWirdPage"

    readonly property bool isRtl: Qt.application.layoutDirection === Qt.RightToLeft || prayerManager.isArabicLanguage

    property bool showSetup: !quranManager.khatmahActive
    property int selectedUnit: quranManager.khatmahUnit // 0 = Juz, 1 = Rub
    property int selectedDays: quranManager.khatmahDurationDays > 0 ? quranManager.khatmahDurationDays : 30

    property var planList: []
    property var nextWird: ({})

    function isWholeNumber(val) {
        return (typeof val === "number") && isFinite(val) && Math.floor(val) === val
    }

    function refreshPlan() {
        if (quranManager.khatmahActive) {
            planList = quranManager.getKhatmahPlan()
            nextWird = quranManager.getNextPendingWird()
        } else {
            planList = []
            nextWird = ({})
        }
    }

    function openWirdInReader(wirdItem) {
        if (!wirdItem || !wirdItem.startSurah) return
        var targetPage = wirdItem.startPage > 0 ? wirdItem.startPage : 1
        var targetSurah = wirdItem.startSurah
        var targetAyah = wirdItem.startAyah > 0 ? wirdItem.startAyah : 1

        if (nextWird && wirdItem.dayIndex === nextWird.dayIndex && quranManager.khatmahCurrentWirdProgress > 0) {
            var resumedPage = (quranManager.khatmahCurrentWirdLastPage >= wirdItem.startPage && quranManager.khatmahCurrentWirdLastPage <= wirdItem.endPage)
                              ? quranManager.khatmahCurrentWirdLastPage
                              : quranManager.khatmahCurrentWirdMaxPage
            if (resumedPage >= wirdItem.startPage && resumedPage <= wirdItem.endPage) {
                targetPage = resumedPage
                var ayahs = quranManager.getAyahsForPage(targetPage)
                if (ayahs && ayahs.length > 0) {
                    targetSurah = ayahs[0].surah_number
                    targetAyah = ayahs[0].ayah_number
                }
            }
        }

        pageStack.push(Qt.resolvedUrl("QuranReaderPage.qml"), {
            surahNumber: targetSurah,
            startAyah: targetAyah,
            initialPage: targetPage,
            currentPage: targetPage,
            highlightTargetAyah: true,
            targetHighlightAyah: targetAyah,
            isWirdReading: true
        })
    }

    function formatWirdRange(w) {
        if (!w || !w.startSurah) return ""
        var sName = isRtl ? w.startSurahAr : w.startSurahEn
        var eName = isRtl ? w.endSurahAr : w.endSurahEn
        var sa = prayerManager.formatDigits(w.startAyah.toString())
        var ea = prayerManager.formatDigits(w.endAyah.toString())
        var sp = prayerManager.formatDigits(w.startPage.toString())
        var ep = prayerManager.formatDigits(w.endPage.toString())
        if (isRtl) {
            return "من " + sName + " (" + sa + ") إلى " + eName + " (" + ea + ") • ص " + sp + " - " + ep
        } else {
            return sName + " (" + sa + ") → " + eName + " (" + ea + ") • p. " + sp + "-" + ep
        }
    }

    function formatRubCountText(rubs) {
        if (isWholeNumber(rubs) && rubs >= 4 && rubs % 4 === 0) {
            var h = rubs / 4
            if (isRtl) {
                if (h === 1) return "حزب واحد"
                if (h === 2) return "حزبان"
                if (h <= 10) return prayerManager.formatDigits(h.toString()) + " أحزاب"
                return prayerManager.formatDigits(h.toString()) + " حزباً"
            } else {
                return h === 1 ? "1 Hizb" : (h + " Hizbs")
            }
        }
        var rStr = isWholeNumber(rubs) ? rubs.toString() : rubs.toFixed(1)
        if (isRtl) {
            if (rubs === 1) return "ربع حزب"
            if (rubs === 2) return "ربعان"
            if (rubs === 3) return prayerManager.formatDigits("3") + " أرباع"
            if (isWholeNumber(rubs) && rubs <= 10) return prayerManager.formatDigits(rStr) + " أرباع"
            return prayerManager.formatDigits(rStr) + " ربع حزب"
        } else {
            return rStr + " Rub'"
        }
    }

    function formatUnitBadge(w) {
        if (!w || !w.dayIndex) return ""
        if (quranManager.khatmahUnit === 0 && quranManager.khatmahDurationDays <= 30) {
            if (w.startJuz === w.endJuz) {
                return isRtl
                       ? ("الجزء " + prayerManager.formatDigits(w.startJuz.toString()))
                       : ("Juz' " + w.startJuz)
            } else {
                return isRtl
                       ? ("الأجزاء " + prayerManager.formatDigits(w.startJuz.toString()) + " - " + prayerManager.formatDigits(w.endJuz.toString()))
                       : ("Juz' " + w.startJuz + "-" + w.endJuz)
            }
        } else {
            var amountTxt = formatRubCountText(w.rubCount)
            var sh = prayerManager.formatDigits(w.startHizb.toString())
            var eh = prayerManager.formatDigits(w.endHizb.toString())
            if (isRtl) {
                return amountTxt + " • حزب " + sh + (w.endHizb !== w.startHizb ? (" - " + eh) : "")
            } else {
                return amountTxt + " • Hizb " + sh + (w.endHizb !== w.startHizb ? ("-" + eh) : "")
            }
        }
    }

    function dailySummaryText() {
        var totalRubs = 240
        var rubsPerDay = totalRubs / Math.max(1, selectedDays)
        if (selectedUnit === 0 && selectedDays <= 30) {
            var juzPerDay = 30 / Math.max(1, selectedDays)
            var juzStr = isWholeNumber(juzPerDay) ? juzPerDay.toString() : juzPerDay.toFixed(1)
            return isRtl
                   ? ("الورد اليومي: حوالي " + prayerManager.formatDigits(juzStr) + " جزء يومياً (" + formatRubCountText(Math.round(rubsPerDay)) + ")")
                   : qsTr("Daily Wird: ~%1 Juz'/day (%2)").arg(juzStr).arg(formatRubCountText(Math.round(rubsPerDay)))
        } else {
            var isExact = isWholeNumber(rubsPerDay)
            var amt = formatRubCountText(rubsPerDay)
            return isRtl
                   ? ("الورد اليومي: " + (isExact ? "" : "حوالي ") + amt + " يومياً")
                   : (isExact ? qsTr("Daily Wird: %1/day").arg(amt) : qsTr("Daily Wird: ~%1/day").arg(amt))
        }
    }

    Connections {
        target: quranManager
        onKhatmahChanged: refreshPlan()
        onRiwayahChanged: refreshPlan()
    }

    Component.onCompleted: {
        refreshPlan()
    }

    // =========================================================
    // VIEW 1: Khatmah Setup
    // =========================================================
    SilicaFlickable {
        anchors.fill: parent
        visible: showSetup
        contentHeight: setupCol.height + Theme.paddingLarge * 2
        clip: true

        VerticalScrollDecorator {}

        Column {
            id: setupCol
            width: page.width
            spacing: Theme.paddingMedium

            PageHeader {
                title: isRtl ? "إعداد الورد اليومي والختمة" : qsTr("Daily Wird & Khatmah Setup")
            }

            SectionHeader {
                text: isRtl ? "نوع الورد اليومي" : qsTr("Wird Unit")
            }

            Row {
                width: parent.width - 2 * Theme.horizontalPageMargin
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: Theme.paddingMedium
                layoutDirection: isRtl ? Qt.RightToLeft : Qt.LeftToRight

                Repeater {
                    model: [
                        { unit: 0, title: isRtl ? "بالأجزاء" : qsTr("By Juz'"), sub: isRtl ? "30 جزءاً" : qsTr("30 Juz'") },
                        { unit: 1, title: isRtl ? "بالأرباع" : qsTr("By Rub'"), sub: isRtl ? "240 ربع حزب" : qsTr("240 Quarters") }
                    ]
                    delegate: BackgroundItem {
                        width: (parent.width - Theme.paddingMedium) / 2
                        height: Math.max(Theme.itemSizeLarge, unitCol.implicitHeight + Theme.paddingMedium)
                        property bool isSel: selectedUnit === modelData.unit

                        Rectangle {
                            anchors.fill: parent
                            radius: Theme.paddingSmall
                            color: isSel ? Theme.rgba(prayerManager.accentColor, 0.20) : Theme.rgba(Theme.primaryColor, 0.06)
                            border.color: isSel ? prayerManager.accentColor : Theme.rgba(Theme.secondaryColor, 0.28)
                            border.width: isSel ? 2 : 1

                            Column {
                                id: unitCol
                                anchors.centerIn: parent
                                width: parent.width - Theme.paddingMedium
                                spacing: 2

                                Label {
                                    font.family: prayerManager.arabicFontFamily.length > 0 ? prayerManager.arabicFontFamily : Theme.fontFamily
                                    width: parent.width
                                    horizontalAlignment: Text.AlignHCenter
                                    text: modelData.title
                                    font.pixelSize: Math.round(Theme.fontSizeMedium * prayerManager.fontScale)
                                    font.bold: isSel
                                    color: isSel ? prayerManager.accentColor : Theme.primaryColor
                                }

                                Label {
                                    font.family: prayerManager.arabicFontFamily.length > 0 ? prayerManager.arabicFontFamily : Theme.fontFamily
                                    width: parent.width
                                    horizontalAlignment: Text.AlignHCenter
                                    text: modelData.sub
                                    font.pixelSize: Math.round(Theme.fontSizeExtraSmall * prayerManager.fontScale)
                                    color: Theme.secondaryColor
                                }
                            }
                        }

                        onClicked: {
                            selectedUnit = modelData.unit
                            if (selectedUnit === 0 && selectedDays > 30) {
                                selectedDays = 30
                            }
                        }
                    }
                }
            }

            SectionHeader {
                text: isRtl ? "مدة ختم القرآن الكريم كاملاً" : qsTr("Khatmah Duration")
            }

            Grid {
                width: parent.width - 2 * Theme.horizontalPageMargin
                anchors.horizontalCenter: parent.horizontalCenter
                columns: 3
                spacing: Theme.paddingSmall

                Repeater {
                    model: selectedUnit === 0 ? [
                        { days: 7, label: isRtl ? "7 أيام" : qsTr("7 Days") },
                        { days: 10, label: isRtl ? "10 أيام" : qsTr("10 Days") },
                        { days: 15, label: isRtl ? "15 يوماً" : qsTr("15 Days") },
                        { days: 20, label: isRtl ? "20 يوماً" : qsTr("20 Days") },
                        { days: 30, label: isRtl ? "30 يوماً" : qsTr("30 Days") },
                        { days: 60, label: isRtl ? "60 يوماً" : qsTr("60 Days") }
                    ] : [
                        { days: 15, label: isRtl ? "15 يوماً" : qsTr("15 Days") },
                        { days: 30, label: isRtl ? "30 يوماً" : qsTr("30 Days") },
                        { days: 60, label: isRtl ? "60 يوماً" : qsTr("60 Days") },
                        { days: 80, label: isRtl ? "80 يوماً" : qsTr("80 Days") },
                        { days: 120, label: isRtl ? "120 يوماً" : qsTr("120 Days") },
                        { days: 240, label: isRtl ? "240 يوماً" : qsTr("240 Days") }
                    ]

                    delegate: BackgroundItem {
                        width: (parent.width - 2 * Theme.paddingSmall) / 3
                        height: Math.max(Theme.itemSizeSmall, presetDayLbl.implicitHeight + Theme.paddingMedium)
                        property bool isSel: selectedDays === modelData.days

                        Rectangle {
                            anchors.fill: parent
                            radius: Theme.paddingSmall
                            color: isSel ? Theme.rgba(prayerManager.accentColor, 0.22) : Theme.rgba(Theme.primaryColor, 0.06)
                            border.color: isSel ? prayerManager.accentColor : Theme.rgba(Theme.secondaryColor, 0.25)
                            border.width: isSel ? 2 : 1

                            Label {
                                font.family: prayerManager.arabicFontFamily.length > 0 ? prayerManager.arabicFontFamily : Theme.fontFamily
                                id: presetDayLbl
                                anchors.centerIn: parent
                                width: parent.width - 8
                                horizontalAlignment: Text.AlignHCenter
                                text: prayerManager.formatDigits(modelData.label)
                                font.pixelSize: Math.round(Theme.fontSizeSmall * prayerManager.fontScale)
                                font.bold: isSel
                                color: isSel ? prayerManager.accentColor : Theme.primaryColor
                            }
                        }

                        onClicked: selectedDays = modelData.days
                    }
                }
            }

            Row {
                width: parent.width - 2 * Theme.horizontalPageMargin
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: Theme.paddingSmall

                IconButton {
                    anchors.verticalCenter: parent.verticalCenter
                    icon.source: "image://theme/icon-m-remove"
                    enabled: selectedDays > 1
                    onClicked: if (selectedDays > 1) selectedDays--
                }

                Slider {
                    width: parent.width - 2 * (Theme.iconSizeMedium + Theme.paddingSmall) - Theme.paddingSmall
                    anchors.verticalCenter: parent.verticalCenter
                    label: isRtl ? "تخصيص عدد الأيام" : qsTr("Custom Days")
                    minimumValue: 1
                    maximumValue: 240
                    stepSize: 1
                    value: selectedDays
                    valueText: prayerManager.formatDigits(Math.round(value).toString()) + (isRtl ? " يوم" : " d")
                    onValueChanged: selectedDays = Math.round(value)
                }

                IconButton {
                    anchors.verticalCenter: parent.verticalCenter
                    icon.source: "image://theme/icon-m-add"
                    enabled: selectedDays < 240
                    onClicked: if (selectedDays < 240) selectedDays++
                }
            }

            Rectangle {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin
                height: summaryLbl.implicitHeight + Theme.paddingMedium * 2
                radius: Theme.paddingSmall
                color: Theme.rgba(prayerManager.accentColor, 0.14)
                border.color: Theme.rgba(prayerManager.accentColor, 0.40)
                border.width: 1

                Label {
                    font.family: prayerManager.arabicFontFamily.length > 0 ? prayerManager.arabicFontFamily : Theme.fontFamily
                    id: summaryLbl
                    anchors {
                        left: parent.left
                        right: parent.right
                        verticalCenter: parent.verticalCenter
                        margins: Theme.paddingMedium
                    }
                    wrapMode: Text.Wrap
                    horizontalAlignment: Text.AlignHCenter
                    font.pixelSize: Math.round(Theme.fontSizeSmall * prayerManager.fontScale)
                    font.bold: true
                    color: prayerManager.accentColor
                    text: dailySummaryText()
                }
            }

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: Theme.paddingMedium

                Button {
                    visible: quranManager.khatmahActive
                    preferredWidth: Theme.buttonWidthSmall
                    text: isRtl ? "إلغاء" : qsTr("Cancel")
                    onClicked: showSetup = false
                }

                Button {
                    preferredWidth: Theme.buttonWidthMedium
                    text: isRtl ? "ابدأ الختمة" : qsTr("Start Khatmah")
                    color: prayerManager.accentColor
                    onClicked: {
                        quranManager.startKhatmah(selectedUnit, selectedDays)
                        showSetup = false
                    }
                }
            }
        }
    }

    // =========================================================
    // VIEW 2: Active Khatmah Progress & Daily Wird Schedule
    // =========================================================
    Item {
        anchors.fill: parent
        visible: !showSetup

        Column {
            anchors.fill: parent

            PageHeader {
                id: trackerHeader
                title: isRtl ? "الورد اليومي والختمة" : qsTr("Daily Wird & Khatmah")
                description: isRtl
                             ? ("تم إتمام " + prayerManager.formatDigits(quranManager.khatmahCompletedDays.toString()) + " من " + prayerManager.formatDigits(quranManager.khatmahDurationDays.toString()) + " ورداً")
                             : qsTr("%1 of %2 Wirds completed").arg(quranManager.khatmahCompletedDays).arg(quranManager.khatmahDurationDays)
            }

            Rectangle {
                id: topSummaryCard
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin
                height: topSummaryCol.implicitHeight + Theme.paddingMedium * 2
                radius: Theme.paddingSmall
                color: Theme.rgba(prayerManager.accentColor, 0.14)
                border.color: Theme.rgba(prayerManager.accentColor, 0.45)
                border.width: 1

                readonly property bool isAllDone: quranManager.khatmahCompletedDays >= quranManager.khatmahDurationDays && quranManager.khatmahDurationDays > 0

                Column {
                    id: topSummaryCol
                    anchors {
                        left: parent.left
                        right: parent.right
                        verticalCenter: parent.verticalCenter
                        margins: Theme.paddingMedium
                    }
                    spacing: Theme.paddingSmall

                    Row {
                        width: parent.width
                        layoutDirection: isRtl ? Qt.RightToLeft : Qt.LeftToRight
                        spacing: Theme.paddingSmall

                        Label {
                            font.family: prayerManager.arabicFontFamily.length > 0 ? prayerManager.arabicFontFamily : Theme.fontFamily
                            width: parent.width - pctLbl.width - parent.spacing
                            text: topSummaryCard.isAllDone
                                  ? (isRtl ? "ما شاء الله! أتممت الختمة المباركة" : qsTr("MashaAllah! Khatmah Completed!"))
                                  : (isRtl
                                     ? ("الورد القادم: اليوم " + prayerManager.formatDigits((nextWird.dayIndex || 1).toString()) + " (" + formatUnitBadge(nextWird) + ")")
                                     : qsTr("Next Wird: Day %1 (%2)").arg(nextWird.dayIndex || 1).arg(formatUnitBadge(nextWird)))
                            font.pixelSize: Math.round(Theme.fontSizeSmall * prayerManager.fontScale)
                            font.bold: true
                            color: prayerManager.accentColor
                            wrapMode: Text.Wrap
                            horizontalAlignment: isRtl ? Text.AlignRight : Text.AlignLeft
                        }

                        Label {
                            font.family: prayerManager.arabicFontFamily.length > 0 ? prayerManager.arabicFontFamily : Theme.fontFamily
                            id: pctLbl
                            property real rawPct: quranManager.khatmahOverallProgress * 100
                            property string pctStr: rawPct > 0 && rawPct < 10
                                                    ? (Math.round(rawPct * 10) / 10).toString()
                                                    : Math.round(rawPct).toString()
                            text: prayerManager.formatDigits(pctStr) + "%"
                            font.pixelSize: Math.round(Theme.fontSizeMedium * prayerManager.fontScale)
                            font.bold: true
                            color: prayerManager.accentColor
                        }
                    }

                    ProgressBar {
                        width: parent.width
                        minimumValue: 0
                        maximumValue: 100
                        value: Math.round(quranManager.khatmahOverallProgress * 1000) / 10
                    }

                    Label {
                        font.family: prayerManager.arabicFontFamily.length > 0 ? prayerManager.arabicFontFamily : Theme.fontFamily
                        visible: !topSummaryCard.isAllDone && nextWird.startSurah > 0
                        width: parent.width
                        text: formatWirdRange(nextWird)
                        font.pixelSize: Math.round(Theme.fontSizeExtraSmall * prayerManager.fontScale)
                        color: Theme.primaryColor
                        wrapMode: Text.Wrap
                        horizontalAlignment: isRtl ? Text.AlignRight : Text.AlignLeft
                    }

                    Column {
                        visible: !topSummaryCard.isAllDone && quranManager.khatmahCurrentWirdProgress > 0
                        width: parent.width
                        spacing: Theme.paddingSmall / 2

                        Row {
                            width: parent.width
                            layoutDirection: isRtl ? Qt.RightToLeft : Qt.LeftToRight
                            spacing: Theme.paddingSmall

                            Label {
                                font.family: prayerManager.arabicFontFamily.length > 0 ? prayerManager.arabicFontFamily : Theme.fontFamily
                                width: parent.width - curWirdPctLbl.width - Theme.paddingSmall
                                text: isRtl ? "تقدم الورد الحالي" : qsTr("Current Wird progress")
                                font.pixelSize: Math.round(Theme.fontSizeExtraSmall * prayerManager.fontScale)
                                color: Theme.secondaryColor
                                horizontalAlignment: isRtl ? Text.AlignRight : Text.AlignLeft
                                elide: Text.ElideRight
                            }

                            Label {
                                font.family: prayerManager.arabicFontFamily.length > 0 ? prayerManager.arabicFontFamily : Theme.fontFamily
                                id: curWirdPctLbl
                                property int curPct: Math.round(quranManager.khatmahCurrentWirdProgress * 100)
                                text: prayerManager.formatDigits(curPct.toString()) + "%"
                                font.pixelSize: Math.round(Theme.fontSizeExtraSmall * prayerManager.fontScale)
                                font.bold: true
                                color: prayerManager.accentColor
                            }
                        }

                        ProgressBar {
                            width: parent.width
                            minimumValue: 0
                            maximumValue: 100
                            value: Math.round(quranManager.khatmahCurrentWirdProgress * 100)
                        }
                    }

                    Label {
                        font.family: prayerManager.arabicFontFamily.length > 0 ? prayerManager.arabicFontFamily : Theme.fontFamily
                        visible: quranManager.khatmahFinishedCount > 0
                        width: parent.width
                        text: isRtl
                              ? ("عدد الختمات المكتملة: " + prayerManager.formatDigits(quranManager.khatmahFinishedCount.toString()))
                              : qsTr("Completed Khatmahs: %1").arg(quranManager.khatmahFinishedCount)
                        font.pixelSize: Math.round(Theme.fontSizeExtraSmall * prayerManager.fontScale)
                        color: Theme.secondaryColor
                        horizontalAlignment: isRtl ? Text.AlignRight : Text.AlignLeft
                    }

                    Row {
                        id: wirdActionRow
                        width: parent.width
                        spacing: Theme.paddingSmall
                        layoutDirection: isRtl ? Qt.RightToLeft : Qt.LeftToRight
                        readonly property real btnHeight: Math.max(
                            Math.round(Theme.itemSizeExtraSmall * 0.82),
                            continueBtnLbl.implicitHeight + Theme.paddingSmall * 1.5,
                            markDoneBtnLbl.implicitHeight + Theme.paddingSmall * 1.5,
                            planBtnLbl.implicitHeight + Theme.paddingSmall * 1.5
                        )

                        BackgroundItem {
                            id: continueWirdBtn
                            visible: !topSummaryCard.isAllDone
                            width: Math.floor((parent.width - Theme.paddingSmall * 2) * 0.41)
                            height: wirdActionRow.btnHeight
                            onClicked: openWirdInReader(nextWird)

                            Rectangle {
                                anchors.fill: parent
                                radius: Theme.paddingSmall
                                color: continueWirdBtn.highlighted ? Theme.rgba(prayerManager.accentColor, 0.30) : Theme.rgba(prayerManager.accentColor, 0.16)
                                border.color: prayerManager.accentColor
                                border.width: 1
                            }

                            Label {
                                id: continueBtnLbl
                                font.family: prayerManager.arabicFontFamily.length > 0 ? prayerManager.arabicFontFamily : Theme.fontFamily
                                anchors.centerIn: parent
                                width: Math.max(0, parent.width - Theme.paddingSmall * 2)
                                text: quranManager.khatmahCurrentWirdProgress > 0
                                      ? (isRtl ? "أتمم القراءة" : qsTr("Continue Reading"))
                                      : (isRtl ? "اقرأ الآن" : qsTr("Read Now"))
                                font.pixelSize: Math.round(Theme.fontSizeExtraSmall * prayerManager.fontScale)
                                font.bold: true
                                color: prayerManager.accentColor
                                wrapMode: Text.WordWrap
                                maximumLineCount: 2
                                fontSizeMode: Text.Fit
                                minimumPixelSize: Theme.fontSizeTiny
                                horizontalAlignment: Text.AlignHCenter
                            }
                        }

                        BackgroundItem {
                            id: markDoneWirdBtn
                            visible: !topSummaryCard.isAllDone
                            width: Math.floor((parent.width - Theme.paddingSmall * 2) * 0.36)
                            height: wirdActionRow.btnHeight
                            onClicked: quranManager.markWirdCompleted(nextWird.dayIndex, true)

                            Rectangle {
                                anchors.fill: parent
                                radius: Theme.paddingSmall
                                color: markDoneWirdBtn.highlighted ? Theme.rgba(prayerManager.accentColor, 0.20) : Theme.rgba(Theme.primaryColor, 0.10)
                                border.color: Theme.rgba(Theme.secondaryColor, 0.35)
                                border.width: 1
                            }

                            Label {
                                id: markDoneBtnLbl
                                font.family: prayerManager.arabicFontFamily.length > 0 ? prayerManager.arabicFontFamily : Theme.fontFamily
                                anchors.centerIn: parent
                                width: Math.max(0, parent.width - Theme.paddingSmall * 2)
                                text: isRtl ? "تمت القراءة" : qsTr("Mark Done")
                                font.pixelSize: Math.round(Theme.fontSizeExtraSmall * prayerManager.fontScale)
                                color: Theme.primaryColor
                                wrapMode: Text.WordWrap
                                maximumLineCount: 2
                                fontSizeMode: Text.Fit
                                minimumPixelSize: Theme.fontSizeTiny
                                horizontalAlignment: Text.AlignHCenter
                            }
                        }

                        BackgroundItem {
                            id: planWirdBtn
                            width: topSummaryCard.isAllDone
                                   ? parent.width
                                   : Math.max(0, parent.width - Theme.paddingSmall * 2 - continueWirdBtn.width - markDoneWirdBtn.width)
                            height: wirdActionRow.btnHeight
                            onClicked: showSetup = true

                            Rectangle {
                                anchors.fill: parent
                                radius: Theme.paddingSmall
                                color: planWirdBtn.highlighted ? Theme.rgba(prayerManager.accentColor, 0.20) : Theme.rgba(Theme.primaryColor, 0.10)
                                border.color: Theme.rgba(Theme.secondaryColor, 0.35)
                                border.width: 1
                            }

                            Label {
                                id: planBtnLbl
                                font.family: prayerManager.arabicFontFamily.length > 0 ? prayerManager.arabicFontFamily : Theme.fontFamily
                                anchors.centerIn: parent
                                width: Math.max(0, parent.width - Theme.paddingSmall * 2)
                                text: topSummaryCard.isAllDone ? (isRtl ? "بدء ختمة جديدة" : qsTr("New Khatmah")) : (isRtl ? "خطة" : qsTr("Plan"))
                                font.pixelSize: Math.round(Theme.fontSizeExtraSmall * prayerManager.fontScale)
                                color: Theme.primaryColor
                                wrapMode: Text.WordWrap
                                maximumLineCount: 2
                                fontSizeMode: Text.Fit
                                minimumPixelSize: Theme.fontSizeTiny
                                horizontalAlignment: Text.AlignHCenter
                            }
                        }
                    }
                }
            }

            Item { width: 1; height: Theme.paddingSmall }

            SilicaListView {
                id: wirdListView
                width: parent.width
                height: parent.height - trackerHeader.height - topSummaryCard.height - Theme.paddingSmall
                clip: true
                model: planList
                spacing: Theme.paddingSmall

                VerticalScrollDecorator {}

                delegate: BackgroundItem {
                    id: wirdRowItem
                    width: wirdListView.width
                    height: Math.max(Theme.itemSizeMedium, rowContent.implicitHeight + Theme.paddingMedium * 1.5)

                    Rectangle {
                        anchors {
                            fill: parent
                            leftMargin: Theme.horizontalPageMargin
                            rightMargin: Theme.horizontalPageMargin
                        }
                        radius: Theme.paddingSmall
                        color: modelData.completed
                               ? Theme.rgba(prayerManager.accentColor, 0.14)
                               : (modelData.dayIndex === nextWird.dayIndex
                                  ? Theme.rgba(prayerManager.accentColor, 0.18)
                                  : Theme.rgba(Theme.primaryColor, 0.05))
                        border.color: modelData.completed || modelData.dayIndex === nextWird.dayIndex
                                      ? Theme.rgba(prayerManager.accentColor, 0.45)
                                      : Theme.rgba(Theme.secondaryColor, 0.22)
                        border.width: modelData.dayIndex === nextWird.dayIndex ? 2 : 1

                        Row {
                            id: rowContent
                            anchors {
                                left: parent.left
                                right: parent.right
                                verticalCenter: parent.verticalCenter
                                margins: Theme.paddingMedium
                            }
                            spacing: Theme.paddingMedium
                            layoutDirection: isRtl ? Qt.RightToLeft : Qt.LeftToRight

                            MouseArea {
                                width: Math.max(38, Theme.iconSizeSmall * 1.15)
                                height: width
                                anchors.verticalCenter: parent.verticalCenter
                                onClicked: {
                                    quranManager.markWirdCompleted(modelData.dayIndex, !modelData.completed)
                                }

                                Rectangle {
                                    anchors.fill: parent
                                    radius: width / 2
                                    color: modelData.completed ? prayerManager.accentColor : Theme.rgba(Theme.primaryColor, 0.08)
                                    border.color: prayerManager.accentColor
                                    border.width: 1.5

                                    Label {
                                        font.family: prayerManager.arabicFontFamily.length > 0 ? prayerManager.arabicFontFamily : Theme.fontFamily
                                        visible: !modelData.completed
                                        anchors.centerIn: parent
                                        text: prayerManager.formatDigits(modelData.dayIndex.toString())
                                        font.pixelSize: Math.round(Theme.fontSizeSmall * prayerManager.fontScale)
                                        font.bold: true
                                        color: prayerManager.accentColor
                                    }

                                    Image {
                                        visible: modelData.completed
                                        anchors.centerIn: parent
                                        width: 20
                                        height: 20
                                        sourceSize: Qt.size(20, 20)
                                        source: "image://theme/icon-m-accept?#0a0f14"
                                    }
                                }
                            }

                            Column {
                                width: parent.width - Math.max(38, Theme.iconSizeSmall * 1.15) - parent.spacing
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 2

                                Row {
                                    width: parent.width
                                    layoutDirection: isRtl ? Qt.RightToLeft : Qt.LeftToRight
                                    spacing: Theme.paddingSmall

                                    Label {
                                        font.family: prayerManager.arabicFontFamily.length > 0 ? prayerManager.arabicFontFamily : Theme.fontFamily
                                        width: parent.width - dateLbl.width - parent.spacing
                                        text: (isRtl ? ("الورد " + prayerManager.formatDigits(modelData.dayIndex.toString())) : ("Wird " + modelData.dayIndex)) + " • " + formatUnitBadge(modelData)
                                        font.pixelSize: Math.round(Theme.fontSizeSmall * prayerManager.fontScale)
                                        font.bold: true
                                        color: modelData.completed ? prayerManager.accentColor : Theme.primaryColor
                                        wrapMode: Text.Wrap
                                        horizontalAlignment: isRtl ? Text.AlignRight : Text.AlignLeft
                                    }

                                    Label {
                                        font.family: prayerManager.arabicFontFamily.length > 0 ? prayerManager.arabicFontFamily : Theme.fontFamily
                                        id: dateLbl
                                        text: prayerManager.formatDigits(modelData.dateStr)
                                        font.pixelSize: Math.round(Theme.fontSizeExtraSmall * prayerManager.fontScale)
                                        color: Theme.secondaryColor
                                    }
                                }

                                Label {
                                    font.family: prayerManager.arabicFontFamily.length > 0 ? prayerManager.arabicFontFamily : Theme.fontFamily
                                    width: parent.width
                                    text: formatWirdRange(modelData)
                                    font.pixelSize: Math.round(Theme.fontSizeExtraSmall * prayerManager.fontScale)
                                    color: Theme.secondaryColor
                                    wrapMode: Text.Wrap
                                    horizontalAlignment: isRtl ? Text.AlignRight : Text.AlignLeft
                                }
                            }
                        }
                    }

                    onClicked: {
                        openWirdInReader(modelData)
                    }
                }
            }
        }
    }
}
