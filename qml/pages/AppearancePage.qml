import QtQuick 2.6
import Sailfish.Silica 1.0

Page {
    id: page
    objectName: "appearancePage"

    readonly property bool isRtl: Qt.application.layoutDirection === Qt.RightToLeft || prayerManager.isArabicLanguage

    SilicaFlickable {
        anchors.fill: parent
        contentHeight: contentCol.height + Theme.paddingLarge

        VerticalScrollDecorator {}

        Column {
            id: contentCol
            width: page.width
            spacing: Theme.paddingMedium

            PageHeader {
                title: isRtl ? "المظهر ولون السمة" : qsTr("Appearance & Theme Color")
            }

            SectionHeader {
                text: isRtl ? "لون التمييز والمظهر" : qsTr("Theme & Accent Color")
            }

            Label {
                font.family: prayerManager.arabicFontFamily.length > 0 ? prayerManager.arabicFontFamily : Theme.fontFamily
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin
                wrapMode: Text.Wrap
                font.pixelSize: Math.round(Theme.fontSizeExtraSmall * prayerManager.fontScale)
                color: Theme.secondaryColor
                horizontalAlignment: isRtl ? Text.AlignRight : Text.AlignLeft
                text: isRtl
                      ? "اختر لون التمييز المفضل لديك لتخصيص واجهة التطبيق والبطاقات وشريط التقدم:"
                      : qsTr("Choose your favorite bright accent color for the app interface, active prayer cards, and progress bar:")
            }

            Grid {
                id: colorGrid
                width: parent.width - 2 * Theme.horizontalPageMargin
                anchors.horizontalCenter: parent.horizontalCenter
                columns: prayerManager.fontScale >= 1.25 ? 1 : 2
                spacing: Theme.paddingMedium

                Repeater {
                    model: [
                        { name: isRtl ? "الأزرق السماوي" : qsTr("Azure Blue"), hex: "#13ACF3", desc: isRtl ? "أزرق سماوي مشرق" : qsTr("Bright azure blue") },
                        { name: isRtl ? "الأخضر الزمردي" : qsTr("Islamic Emerald"), hex: "#00E676", desc: isRtl ? "أخضر إسلامي مشرق" : qsTr("Sacred bright green") },
                        { name: isRtl ? "الفيروزي الفارسي" : qsTr("Persian Turquoise"), hex: "#00E5FF", desc: isRtl ? "فيروزي مضيء وناصع" : qsTr("Luminous jewel cyan") },
                        { name: isRtl ? "الذهبي الملكي" : qsTr("Minaret Gold"), hex: "#FFB300", desc: isRtl ? "الافتراضي • ذهب دافئ للمآذن والكعبة" : qsTr("Default • Radiant golden amber") },
                        { name: isRtl ? "عنبر الغروب" : qsTr("Sunset Amber"), hex: "#FF7043", desc: isRtl ? "شفق دافئ ومتألق" : qsTr("Twilight coral amber") },
                        { name: isRtl ? "البنفسجي الملكي" : qsTr("Royal Amethyst"), hex: "#B388FF", desc: isRtl ? "أرجواني ملكي فاخر" : qsTr("Luxurious spiritual violet") },
                        { name: isRtl ? "النعناعي المضيء" : qsTr("Luminous Mint"), hex: "#00E6B8", desc: isRtl ? "نعناعي نضر ومريح" : qsTr("Crisp refreshing mint") },
                        { name: isRtl ? "الوردي الياقوتي" : qsTr("Ruby Rose"), hex: "#FF4081", desc: isRtl ? "وردي ياقوتي زاهٍ" : qsTr("Vibrant bright blossom") }
                    ]

                    delegate: BackgroundItem {
                        id: colorItem
                        width: (parent.width - (colorGrid.columns - 1) * Theme.paddingMedium) / colorGrid.columns
                        height: Math.max(Math.round((colorGrid.columns === 1 ? Theme.itemSizeSmall * 1.15 : Theme.itemSizeMedium * 1.25)), colorCol.implicitHeight + Theme.paddingSmall * 2)
                        property bool isSelected: prayerManager.accentColor.toUpperCase() === modelData.hex.toUpperCase()

                        Rectangle {
                            anchors.fill: parent
                            radius: Theme.paddingSmall
                            color: isSelected ? Theme.rgba(modelData.hex, 0.20) : Theme.rgba(Theme.primaryColor, 0.05)
                            border.color: isSelected ? modelData.hex : Theme.rgba(Theme.secondaryColor, 0.25)
                            border.width: isSelected ? 2 : 1

                            Row {
                                anchors.fill: parent
                                anchors.margins: Theme.paddingSmall
                                spacing: Theme.paddingSmall
                                layoutDirection: isRtl ? Qt.RightToLeft : Qt.LeftToRight

                                Rectangle {
                                    id: swatchRect
                                    width: Math.round(Theme.iconSizeSmall * 0.9)
                                    height: width
                                    radius: width / 2
                                    anchors.verticalCenter: parent.verticalCenter
                                    color: modelData.hex
                                    border.color: isSelected ? "#FFFFFF" : Theme.rgba("#000000", 0.3)
                                    border.width: isSelected ? 2 : 1

                                    Label {
                                        font.family: prayerManager.arabicFontFamily.length > 0 ? prayerManager.arabicFontFamily : Theme.fontFamily
                                        visible: isSelected
                                        anchors.centerIn: parent
                                        text: "✓"
                                        color: (modelData.hex === "#FFB300" || modelData.hex === "#00E676" || modelData.hex === "#00E5FF" || modelData.hex === "#00E6B8") ? "#000000" : "#FFFFFF"
                                        font.bold: true
                                        font.pixelSize: Math.round(Theme.fontSizeExtraSmall * prayerManager.fontScale)
                                    }
                                }

                                Column {
                                    id: colorCol
                                    width: Math.max(0, parent.width - swatchRect.width - Theme.paddingSmall)
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 2

                                    Label {
                                        font.family: prayerManager.arabicFontFamily.length > 0 ? prayerManager.arabicFontFamily : Theme.fontFamily
                                        width: parent.width
                                        text: modelData.name
                                        font.pixelSize: Math.round(Theme.fontSizeExtraSmall * prayerManager.fontScale)
                                        font.bold: isSelected
                                        color: isSelected ? modelData.hex : Theme.primaryColor
                                        wrapMode: Text.Wrap
                                        maximumLineCount: 2
                                        horizontalAlignment: isRtl ? Text.AlignRight : Text.AlignLeft
                                    }

                                    Label {
                                        font.family: prayerManager.arabicFontFamily.length > 0 ? prayerManager.arabicFontFamily : Theme.fontFamily
                                        width: parent.width
                                        text: modelData.desc
                                        font.pixelSize: Math.round(Theme.fontSizeTiny * prayerManager.fontScale)
                                        color: Theme.secondaryColor
                                        wrapMode: Text.Wrap
                                        maximumLineCount: 3
                                        horizontalAlignment: isRtl ? Text.AlignRight : Text.AlignLeft
                                    }
                                }
                            }
                        }

                        onClicked: {
                            prayerManager.accentColor = modelData.hex
                        }
                    }
                }
            }

            Item {
                width: parent.width
                height: Theme.paddingSmall
            }

            SectionHeader {
                text: isRtl ? "حجم الخط (تسهيل القراءة لضعاف البصر)" : qsTr("Text Size (Low Vision)")
            }

            Label {
                font.family: prayerManager.arabicFontFamily.length > 0 ? prayerManager.arabicFontFamily : Theme.fontFamily
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin
                wrapMode: Text.Wrap
                font.pixelSize: Math.round(Theme.fontSizeExtraSmall * prayerManager.fontScale)
                color: Theme.secondaryColor
                horizontalAlignment: isRtl ? Text.AlignRight : Text.AlignLeft
                text: isRtl
                      ? "تكبير حجم نصوص واجهة التطبيق لسهولة القراءة لضعاف البصر:"
                      : qsTr("Increase the interface text size for easier reading and low-vision accessibility:")
            }

            Item { width: 1; height: Theme.paddingSmall }

            Row {
                width: parent.width - 2 * Theme.horizontalPageMargin
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: Theme.paddingSmall
                layoutDirection: isRtl ? Qt.RightToLeft : Qt.LeftToRight

                Repeater {
                    model: [
                        { label: isRtl ? "عادي" : qsTr("Normal"), scale: 1.0 },
                        { label: isRtl ? "كبير" : qsTr("Large"), scale: 1.15 },
                        { label: isRtl ? "كبير جداً" : qsTr("X-Large"), scale: 1.30 },
                        { label: isRtl ? "أقصى" : qsTr("Max"), scale: 1.45 }
                    ]

                    delegate: BackgroundItem {
                        width: (parent.width - 3 * Theme.paddingSmall) / 4
                        height: Math.max(Theme.itemSizeSmall, presetLbl.implicitHeight + Theme.paddingMedium)
                        property bool isPresetSelected: Math.abs(prayerManager.fontScale - modelData.scale) < 0.025

                        Rectangle {
                            anchors.fill: parent
                            radius: Theme.paddingSmall
                            color: isPresetSelected ? Theme.rgba(prayerManager.accentColor, 0.22) : Theme.rgba(Theme.primaryColor, 0.06)
                            border.color: isPresetSelected ? prayerManager.accentColor : Theme.rgba(Theme.secondaryColor, 0.25)
                            border.width: isPresetSelected ? 2 : 1

                            Label {
                                font.family: prayerManager.arabicFontFamily.length > 0 ? prayerManager.arabicFontFamily : Theme.fontFamily
                                id: presetLbl
                                anchors.centerIn: parent
                                width: parent.width - 8
                                horizontalAlignment: Text.AlignHCenter
                                wrapMode: Text.Wrap
                                text: modelData.label + "\n" + prayerManager.formatDigits(Math.round(modelData.scale * 100).toString()) + "%"
                                font.pixelSize: Theme.fontSizeExtraSmall
                                font.bold: isPresetSelected
                                color: isPresetSelected ? prayerManager.accentColor : Theme.primaryColor
                            }
                        }

                        onClicked: {
                            prayerManager.fontScale = modelData.scale
                        }
                    }
                }
            }

            Item { width: 1; height: Theme.paddingLarge }

            Row {
                id: fontSliderRow
                width: parent.width - 2 * Theme.horizontalPageMargin
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: Theme.paddingSmall

                IconButton {
                    id: decFontBtn
                    anchors.verticalCenter: parent.verticalCenter
                    icon.source: "image://theme/icon-m-remove"
                    enabled: prayerManager.fontScale > 1.001
                    onClicked: prayerManager.fontScale = Math.max(1.0, Math.round((prayerManager.fontScale - 0.05) * 20) / 20)
                }

                Slider {
                    width: Math.max(0, fontSliderRow.width - decFontBtn.width - incFontBtn.width - fontSliderRow.spacing * 2)
                    anchors.verticalCenter: parent.verticalCenter
                    label: isRtl ? "حجم نصوص التطبيق" : qsTr("Interface Text Size")
                    minimumValue: 1.0
                    maximumValue: 1.5
                    stepSize: 0.05
                    value: prayerManager.fontScale
                    valueText: prayerManager.formatDigits(Math.round(value * 100).toString()) + "%"
                    onSliderValueChanged: {
                        prayerManager.fontScale = Math.round(value * 20) / 20
                    }
                }

                IconButton {
                    id: incFontBtn
                    anchors.verticalCenter: parent.verticalCenter
                    icon.source: "image://theme/icon-m-add"
                    enabled: prayerManager.fontScale < 1.499
                    onClicked: prayerManager.fontScale = Math.min(1.5, Math.round((prayerManager.fontScale + 0.05) * 20) / 20)
                }
            }

            Rectangle {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin
                height: previewCol.implicitHeight + Theme.paddingMedium * 2
                radius: Theme.paddingSmall
                color: Theme.rgba(Theme.primaryColor, 0.05)
                border.color: Theme.rgba(prayerManager.accentColor, 0.35)
                border.width: 1

                Column {
                    id: previewCol
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.margins: Theme.paddingMedium
                    spacing: Theme.paddingSmall / 2

                    Label {
                        font.family: prayerManager.arabicFontFamily.length > 0 ? prayerManager.arabicFontFamily : Theme.fontFamily
                        width: parent.width
                        wrapMode: Text.Wrap
                        horizontalAlignment: isRtl ? Text.AlignRight : Text.AlignLeft
                        font.pixelSize: Math.round(Theme.fontSizeMedium * prayerManager.fontScale)
                        font.bold: true
                        color: prayerManager.accentColor
                        text: isRtl ? "معاينة: الصلاة القادمة • الفجر" : qsTr("Preview: Next Prayer • Fajr")
                    }

                    Label {
                        font.family: prayerManager.arabicFontFamily.length > 0 ? prayerManager.arabicFontFamily : Theme.fontFamily
                        width: parent.width
                        wrapMode: Text.Wrap
                        horizontalAlignment: isRtl ? Text.AlignRight : Text.AlignLeft
                        font.pixelSize: Math.round(Theme.fontSizeSmall * prayerManager.fontScale)
                        color: Theme.primaryColor
                        text: isRtl
                              ? "هذا مثال على وضوح النصوص في القوائم والأوقات والإعدادات."
                              : qsTr("This is how text appears across menus, prayer times, and settings.")
                    }
                }
            }

            SectionHeader {
                text: isRtl ? "خلفيات إسلامية فكتور (SVG) ولوحات فنية" : qsTr("Islamic Vector (SVG) & Art Backgrounds")
            }

            Column {
                width: parent.width - 2 * Theme.horizontalPageMargin
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: Theme.paddingMedium

                Repeater {
                    model: [
                        {
                            idx: 1,
                            name: isRtl ? "غروب المسجد والمئذنة (فكتور SVG)" : qsTr("Mosque Sunset & Minaret (SVG)"),
                            desc: isRtl ? "شمس الغروب الدافئة مع ظلال مئذنة وقبة المسجد وأشجار" : qsTr("Warm golden sunset with minaret, dome silhouette & glowing sun"),
                            tag: "SVG",
                            image: "../Images/bg_mosque_sunset.svg"
                        },
                        {
                            idx: 2,
                            name: isRtl ? "غروب المسجد (صورة عالية الدقة)" : qsTr("Mosque Sunset (Photo HD)"),
                            desc: isRtl ? "صورة فوتوغرافية رائعة لغروب الشمس خلف المئذنة والقبة" : qsTr("Atmospheric photograph of sunset behind minaret & dome"),
                            tag: "HD",
                            image: "../Images/bg_mosque_sunset.jpg"
                        },
                        {
                            idx: 3,
                            name: isRtl ? "مآذن المسجد النبوي الشريف (صورة HD)" : qsTr("Prophet's Mosque Minarets (Photo HD)"),
                            desc: isRtl ? "مآذن وقباب المسجد النبوي الشريف بإضاءة ليلية مهيبة" : qsTr("Majestic illuminated minarets & domes of Al-Masjid an-Nabawi"),
                            tag: "HD",
                            image: "../Images/bg_minarets_nabawi.jpg"
                        },
                        {
                            idx: 4,
                            name: isRtl ? "قبة ذهبية ونخيل (صورة HD)" : qsTr("Golden Dome & Palm (Photo HD)"),
                            desc: isRtl ? "قبة مسجد ذهبية متألقة وسعف النخيل في سماء زرقاء" : qsTr("Gleaming golden mosque dome and palm tree against blue sky"),
                            tag: "HD",
                            image: "../Images/bg_golden_dome_palm.jpg"
                        },
                        {
                            idx: 5,
                            name: isRtl ? "المسجد العثماني والمآذن (صورة HD)" : qsTr("Ottoman Mosque & Minarets (Photo HD)"),
                            desc: isRtl ? "طراز معماري عثماني عريق بمآذن قلمية رشيقة وقباب متدرجة" : qsTr("Historic Ottoman style mosque with slender minarets & domes"),
                            tag: "HD",
                            image: "../Images/bg_ottoman_minarets.jpg"
                        },
                        {
                            idx: 6,
                            name: isRtl ? "مسجد الشفق وسحر الغروب (صورة HD)" : qsTr("Twilight Mosque & Palms (Photo HD)"),
                            desc: isRtl ? "ألوان الشفق البنفسجية والوردية الساحرة مع ظلال القباب والنخيل" : qsTr("Vibrant purple and pink twilight sky with mosque and palms"),
                            tag: "HD",
                            image: "../Images/bg_twilight_mosque.jpg"
                        },
                        {
                            idx: 7,
                            name: isRtl ? "مسجد النور الليلي وهلال (صورة HD)" : qsTr("Glowing Night Mosque (Photo HD)"),
                            desc: isRtl ? "إضاءة ليلية دافئة تعكس بهاء المسجد وقبابه مع هلال مضيء" : qsTr("Warm luminous night mosque with radiant crescent and domes"),
                            tag: "HD",
                            image: "../Images/bg_night_illuminated_mosque.jpg"
                        },
                        {
                            idx: 8,
                            name: isRtl ? ("نجمة " + prayerManager.formatDigits("8") + " إسلامية (فكتور SVG)") : qsTr("8-Star Girih Lattice (SVG)"),
                            desc: isRtl ? "زخرفة هندسية إسلامية ثمانية بنقوش ذهبية نقية" : qsTr("Authentic 8-pointed star Islamic girih vector"),
                            tag: "SVG",
                            image: "../Images/bg_islamic_star_8.svg"
                        },
                        {
                            idx: 9,
                            name: isRtl ? "محراب الصلاة وفانوس (فكتور SVG)" : qsTr("Mihrab Arch & Lantern (SVG)"),
                            desc: isRtl ? "محراب مسجد زمردي مع فانوس رمضاني مضيء" : qsTr("Mosque mihrab arch with glowing hanging lantern"),
                            tag: "SVG",
                            image: "../Images/bg_islamic_mihrab_arch.svg"
                        },
                        {
                            idx: 10,
                            name: isRtl ? ("أرابيسك أندلسي " + prayerManager.formatDigits("12") + " (فكتور SVG)") : qsTr("Andalusian 12-Star Rosette (SVG)"),
                            desc: isRtl ? "طراز قصر الحمراء الأندلسي بنجوم اثنا عشرية" : qsTr("Alhambra Moorish 12-pointed star rosettes"),
                            tag: "SVG",
                            image: "../Images/bg_islamic_andalusian_12.svg"
                        },
                        {
                            idx: 11,
                            name: isRtl ? "هلال ومساجد ليلية (فكتور SVG)" : qsTr("Crescent Moon & Mosque (SVG)"),
                            desc: isRtl ? "قباب ومآذن مساجد مع هلال إسلامي مضيء وسماء منقوشة" : qsTr("Mosque skyline, domes and crescent moon with celestial lattice"),
                            tag: "SVG",
                            image: "../Images/bg_islamic_crescent_mosque.svg"
                        },
                        {
                            idx: 12,
                            name: isRtl ? "الأزرق الليلي الفاخر (صورة)" : qsTr("Midnight Teal Girih (Art)"),
                            desc: isRtl ? "لوحة فنية داكنة بتدرج أزرق مخضر ونقوش ذهبية" : qsTr("Atmospheric midnight teal with gold filigree"),
                            tag: "ART",
                            image: "../Images/bg_geometric_1.jpg"
                        },
                        {
                            idx: 13,
                            name: isRtl ? "محراب التراث الملكي (صورة)" : qsTr("Royal Mihrab Arch (Art)"),
                            desc: isRtl ? "محراب مزخرف بنقوش نباتية دمشقية ذهبية" : qsTr("Antique gold Damascus floral arabesque arch"),
                            tag: "ART",
                            image: "../Images/bg_geometric_2.jpg"
                        },
                        {
                            idx: 14,
                            name: isRtl ? "أرابيسك أزرق ملكي (صورة)" : qsTr("Arabesque Tessellation (Art)"),
                            desc: isRtl ? "تكرار هندسي متناسق بنقوش ذهبية هادئة" : qsTr("Clean geometric star polygons on ocean blue"),
                            tag: "ART",
                            image: "../Images/bg_geometric_3.jpg"
                        },
                        {
                            idx: 15,
                            name: isRtl ? "الفن الإسلامي المتناسق للواجهة (فكتور SVG)" : qsTr("Harmonious Home Islamic Art (SVG)"),
                            desc: isRtl ? "أقواس أندلسية ومآذن وقبة متناسقة مع عناصر الواجهة" : qsTr("Custom vector tailored to home layout with arches and minarets"),
                            tag: "SVG",
                            image: "../Images/bg_islamic_art_layout.svg"
                        },
                        {
                            idx: 16,
                            name: isRtl ? "سجادة المسجد الزمردية (فكتور SVG)" : qsTr("Mosque Carpet Emerald (SVG)"),
                            desc: isRtl ? "نقوش إسلامية وزخارف مستوحاة من سجادة الصلاة" : qsTr("Vector inspired by mosque prayer carpet with elegant motifs"),
                            tag: "SVG",
                            image: "../Images/bg_mosque_carpet.svg"
                        },
                        {
                            idx: 17,
                            name: isRtl ? "جامع الجزائر الأعظم (صورة HD)" : qsTr("Great Mosque of Algiers (Photo HD)"),
                            desc: isRtl ? "مئذنته الشاهقة وقبته الكبرى بإطلالة على خليج الجزائر" : qsTr("Iconic soaring minaret and grand dome overlooking the Bay of Algiers"),
                            tag: "HD",
                            image: "../Images/bg_djamaa_el_djazair.jpg"
                        },
                        {
                            idx: 0,
                            name: isRtl ? "بدون خلفية (النمط الافتراضي)" : qsTr("None (Default Ambiance)"),
                            desc: isRtl ? "استخدام لون نظام سيلفيش الافتراضي" : qsTr("Use standard Sailfish OS system ambiance"),
                            tag: "",
                            image: ""
                        }
                    ]

                    delegate: BackgroundItem {
                        id: bgChoiceItem
                        width: parent.width
                        height: Math.max(Math.round(Theme.itemSizeMedium * 1.45), detailsCol.implicitHeight + Theme.paddingMedium * 2)
                        highlighted: down || isSelected
                        property bool isSelected: prayerManager.backgroundImage === modelData.idx

                        Rectangle {
                            anchors.fill: parent
                            radius: Theme.paddingSmall
                            color: isSelected ? Theme.rgba(prayerManager.accentColor, 0.20) : Theme.rgba(Theme.primaryColor, 0.05)
                            border.color: isSelected ? prayerManager.accentColor : Theme.rgba(Theme.secondaryColor, 0.25)
                            border.width: isSelected ? 2 : 1

                            Row {
                                anchors.fill: parent
                                anchors.margins: Theme.paddingSmall
                                spacing: Theme.paddingMedium
                                layoutDirection: isRtl ? Qt.RightToLeft : Qt.LeftToRight

                                // Thumbnail preview
                                Rectangle {
                                    id: thumbRect
                                    width: Math.round(Theme.itemSizeMedium * 1.45 * 0.65)
                                    height: parent.height
                                    radius: Theme.paddingSmall / 2
                                    clip: true
                                    color: "#0a141e"
                                    border.color: isSelected ? prayerManager.accentColor : Theme.rgba(Theme.secondaryColor, 0.3)
                                    border.width: 1

                                    Image {
                                        anchors.fill: parent
                                        source: modelData.image.length > 0 ? Qt.resolvedUrl(modelData.image) : ""
                                        visible: modelData.image.length > 0
                                        sourceSize: Qt.size(width * 2, height * 2)
                                        fillMode: Image.PreserveAspectCrop
                                        asynchronous: true
                                    }

                                    Item {
                                        visible: modelData.image.length === 0
                                        anchors.centerIn: parent
                                        width: 20
                                        height: 20

                                        Rectangle {
                                            width: parent.width
                                            height: 2.5
                                            radius: 1.25
                                            color: Theme.secondaryColor
                                            anchors.centerIn: parent
                                            rotation: 45
                                            antialiasing: true
                                        }

                                        Rectangle {
                                            width: parent.width
                                            height: 2.5
                                            radius: 1.25
                                            color: Theme.secondaryColor
                                            anchors.centerIn: parent
                                            rotation: -45
                                            antialiasing: true
                                        }
                                    }

                                    Rectangle {
                                        visible: modelData.tag && modelData.tag.length > 0
                                        anchors {
                                            top: parent.top
                                            right: parent.right
                                            margins: 2
                                        }
                                        width: 28
                                        height: 14
                                        radius: 2
                                        color: modelData.tag === "SVG" ? "#e0a93b" : (modelData.tag === "HD" ? "#4caf50" : Theme.rgba(prayerManager.accentColor, 0.7))

                                        Label {
                                            font.family: prayerManager.arabicFontFamily.length > 0 ? prayerManager.arabicFontFamily : Theme.fontFamily
                                            anchors.centerIn: parent
                                            text: modelData.tag ? modelData.tag : ""
                                            font.pixelSize: 9
                                            font.bold: true
                                            color: "#000000"
                                        }
                                    }
                                }

                                // Details
                                Column {
                                    id: detailsCol
                                    width: Math.max(0, parent.width - thumbRect.width - selectIcon.width - Theme.paddingMedium * 2)
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: Theme.paddingSmall / 2

                                    Label {
                                        font.family: prayerManager.arabicFontFamily.length > 0 ? prayerManager.arabicFontFamily : Theme.fontFamily
                                        width: parent.width
                                        text: modelData.name
                                        font.pixelSize: Math.round(Theme.fontSizeSmall * prayerManager.fontScale)
                                        font.bold: isSelected
                                        color: isSelected ? prayerManager.accentColor : Theme.primaryColor
                                        wrapMode: Text.Wrap
                                        maximumLineCount: 2
                                        horizontalAlignment: isRtl ? Text.AlignRight : Text.AlignLeft
                                    }

                                    Label {
                                        font.family: prayerManager.arabicFontFamily.length > 0 ? prayerManager.arabicFontFamily : Theme.fontFamily
                                        width: parent.width
                                        text: modelData.desc
                                        font.pixelSize: Math.round(Theme.fontSizeExtraSmall * prayerManager.fontScale)
                                        color: Theme.secondaryColor
                                        wrapMode: Text.Wrap
                                        maximumLineCount: 3
                                        horizontalAlignment: isRtl ? Text.AlignRight : Text.AlignLeft
                                    }
                                }

                                // Selection check icon
                                HighlightImage {
                                    id: selectIcon
                                    anchors.verticalCenter: parent.verticalCenter
                                    source: isSelected ? "image://theme/icon-m-accept" : ""
                                    color: prayerManager.accentColor
                                    width: Theme.iconSizeSmall
                                    height: Theme.iconSizeSmall
                                }
                            }
                        }

                        onClicked: {
                            prayerManager.backgroundImage = modelData.idx
                        }
                    }
                }
            }

            // Opacity slider (only visible if a background is selected)
            Column {
                width: parent.width
                visible: prayerManager.backgroundImage > 0
                spacing: Theme.paddingSmall

                SectionHeader {
                    text: isRtl ? "شفافية الخلفية" : qsTr("Background Opacity")
                }

                Slider {
                    width: parent.width
                    label: isRtl ? "درجة وضوح الخلفية" : qsTr("Opacity")
                    minimumValue: 0.10
                    maximumValue: 0.85
                    stepSize: 0.05
                    value: prayerManager.backgroundOpacity
                    valueText: prayerManager.formatDigits(Math.round(value * 100).toString()) + "%"
                    onValueChanged: {
                        prayerManager.backgroundOpacity = value
                    }
                }

                Label {
                    font.family: prayerManager.arabicFontFamily.length > 0 ? prayerManager.arabicFontFamily : Theme.fontFamily
                    x: Theme.horizontalPageMargin
                    width: parent.width - 2 * Theme.horizontalPageMargin
                    wrapMode: Text.Wrap
                    font.pixelSize: Math.round(Theme.fontSizeExtraSmall * prayerManager.fontScale)
                    color: Theme.secondaryColor
                    horizontalAlignment: isRtl ? Text.AlignRight : Text.AlignLeft
                    text: isRtl
                          ? prayerManager.formatDigits("تلميح: درجة شفافية بين 25% و 45% تمنح مظهراً راقياً ومريحاً للعين دون التأثير على وضوح أوقات الصلاة.")
                          : qsTr("Tip: An opacity between 25% and 45% delivers a crisp luxury look while keeping all prayer texts perfectly readable.")
                }
            }

            // Arabic Font Selection (Classical & Modern)
            Column {
                width: parent.width
                spacing: Theme.paddingSmall

                SectionHeader {
                    text: isRtl ? "الخط العربي (عصري وكلاسيكي)" : qsTr("Arabic Font (Modern & Classical)")
                }

                Label {
                    font.family: prayerManager.arabicFontFamily.length > 0 ? prayerManager.arabicFontFamily : Theme.fontFamily
                    x: Theme.horizontalPageMargin
                    width: parent.width - 2 * Theme.horizontalPageMargin
                    wrapMode: Text.Wrap
                    font.pixelSize: Math.round(Theme.fontSizeExtraSmall * prayerManager.fontScale)
                    color: Theme.secondaryColor
                    horizontalAlignment: isRtl ? Text.AlignRight : Text.AlignLeft
                    text: isRtl
                          ? "اختر خط واجهة التطبيق والأذكار والأحاديث (يبقى خط المصحف الشريف عثمانياً أصلياً)."
                          : qsTr("Choose the font for app UI, Athkar, and Hadith (Mushaf text stays in its authentic Uthmani script).")
                }

                Repeater {
                    model: [
                        { key: "system",       nameAr: "خط النظام",            nameEn: "System Font",           catAr: "النظام",           catEn: "System",          file: "",                                     family: "" },
                        { key: "cairo",        nameAr: "القاهرة (Cairo)",      nameEn: "Cairo",                 catAr: "عصري • افتراضي",   catEn: "Modern • Default", file: "../fonts/Cairo-Regular.ttf",           family: "Cairo" },
                        { key: "tajawal",      nameAr: "تجوال (Tajawal)",      nameEn: "Tajawal",               catAr: "عصري",             catEn: "Modern",           file: "../fonts/Tajawal-Regular.ttf",         family: "Tajawal" },
                        { key: "ibmplex",      nameAr: "آي بي إم بليكس",       nameEn: "IBM Plex Sans Arabic",  catAr: "عصري",             catEn: "Modern",           file: "../fonts/IBMPlexSansArabic-Regular.ttf", family: "IBM Plex Sans Arabic" },
                        { key: "readex",       nameAr: "ريدكس برو (Readex)",   nameEn: "Readex Pro",            catAr: "عصري",             catEn: "Modern",           file: "../fonts/ReadexPro-Regular.ttf",       family: "Readex Pro" },
                        { key: "notosans",     nameAr: "نوتو سانس العربي",     nameEn: "Noto Sans Arabic",      catAr: "عصري",             catEn: "Modern",           file: "../fonts/NotoSansArabic-Regular.ttf",  family: "Noto Sans Arabic" },
                        { key: "amiri",        nameAr: "أميري (Amiri)",        nameEn: "Amiri",                 catAr: "كلاسيكي",          catEn: "Classical",        file: "../fonts/Amiri-Regular.ttf",           family: "Amiri" },
                        { key: "notonaskh",    nameAr: "نوتو نسخ العربي",      nameEn: "Noto Naskh Arabic",     catAr: "كلاسيكي",          catEn: "Classical",        file: "../fonts/NotoNaskhArabic-Regular.ttf", family: "Noto Naskh Arabic" },
                        { key: "scheherazade", nameAr: "شهرزاد نيو",           nameEn: "Scheherazade New",      catAr: "كلاسيكي",          catEn: "Classical",        file: "../fonts/ScheherazadeNew-Regular.ttf", family: "Scheherazade New" }
                    ]

                    delegate: BackgroundItem {
                        id: fontRow
                        width: parent.width
                        height: fontCardCol.implicitHeight + Theme.paddingMedium * 1.5
                        readonly property bool isSelected: prayerManager.arabicFont === modelData.key

                        FontLoader {
                            id: previewLoader
                            source: modelData.file ? Qt.resolvedUrl(modelData.file) : ""
                        }

                        onClicked: {
                            prayerManager.arabicFont = modelData.key
                        }

                        Rectangle {
                            anchors {
                                fill: parent
                                leftMargin: Theme.horizontalPageMargin
                                rightMargin: Theme.horizontalPageMargin
                                topMargin: 2
                                bottomMargin: 2
                            }
                            radius: Theme.paddingSmall
                            color: fontRow.isSelected
                                   ? Theme.rgba(prayerManager.accentColor, 0.20)
                                   : Theme.rgba(Theme.primaryColor, 0.05)
                            border.color: fontRow.isSelected
                                          ? prayerManager.accentColor
                                          : Theme.rgba(Theme.primaryColor, 0.16)
                            border.width: fontRow.isSelected ? 2 : 1

                            Row {
                                anchors {
                                    fill: parent
                                    leftMargin: Theme.paddingMedium
                                    rightMargin: Theme.paddingMedium
                                }
                                spacing: Theme.paddingSmall
                                layoutDirection: isRtl ? Qt.RightToLeft : Qt.LeftToRight

                                Column {
                                    id: fontCardCol
                                    width: parent.width - fontCheckIcon.width - parent.spacing
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 2

                                    Flow {
                                        width: parent.width
                                        spacing: Theme.paddingSmall
                                        layoutDirection: isRtl ? Qt.RightToLeft : Qt.LeftToRight

                                        Text {
                                            text: isRtl ? modelData.nameAr : modelData.nameEn
                                            font.family: previewLoader.status === FontLoader.Ready ? previewLoader.name : modelData.family
                                            font.pixelSize: Math.round(Theme.fontSizeSmall * prayerManager.fontScale)
                                            font.bold: true
                                            color: fontRow.isSelected ? prayerManager.accentColor : Theme.primaryColor
                                        }

                                        Text {
                                            font.family: prayerManager.arabicFontFamily.length > 0 ? prayerManager.arabicFontFamily : Theme.fontFamily
                                            text: "• " + (isRtl ? modelData.catAr : modelData.catEn)
                                            font.pixelSize: Math.round(Theme.fontSizeExtraSmall * prayerManager.fontScale)
                                            color: Theme.secondaryColor
                                        }
                                    }

                                    Text {
                                        width: parent.width
                                        text: "بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ • أوقات الصلاة والأذكار"
                                        font.family: previewLoader.status === FontLoader.Ready ? previewLoader.name : modelData.family
                                        font.pixelSize: Math.round(Theme.fontSizeSmall * prayerManager.fontScale)
                                        color: Theme.secondaryColor
                                        elide: Text.ElideRight
                                        horizontalAlignment: isRtl ? Text.AlignRight : Text.AlignLeft
                                    }
                                }

                                Image {
                                    id: fontCheckIcon
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: Theme.iconSizeSmall * 0.8
                                    height: width
                                    sourceSize: Qt.size(width, height)
                                    source: fontRow.isSelected ? "image://theme/icon-m-accept" : ""
                                    visible: fontRow.isSelected
                                }
                            }
                        }
                    }
                }
            }

            // Quran Reader Display / Blanking settings
            Column {
                width: parent.width
                spacing: Theme.paddingSmall

                SectionHeader {
                    text: isRtl ? "شاشة قراءة القرآن" : qsTr("Quran Reader Screen")
                }

                ComboBox {
                    width: parent.width
                    label: isRtl ? "إيقاف تشغيل الشاشة" : qsTr("Screen blanking")
                    description: isRtl
                                 ? "معطل: إبقاء الشاشة مضاءة أثناء تصفح وقراءة المصحف فقط (صفحات أو نص أو تجويد)"
                                 : qsTr("disabled: Keep screen awake only while reading Quran (pages, text, or tajweed)")
                    currentIndex: quranManager.screenBlankingDisabled ? 1 : 0
                    menu: ContextMenu {
                        MenuItem { text: isRtl ? "حسب النظام" : qsTr("system") }
                        MenuItem { text: isRtl ? "معطل" : qsTr("disabled") }
                    }
                    onCurrentIndexChanged: {
                        quranManager.screenBlankingDisabled = (currentIndex === 1)
                    }
                }
            }
        }
    }
}
