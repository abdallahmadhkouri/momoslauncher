import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import QtCore

import momos
import momos.services
import momos.utils

import widgets.digitalClock
import widgets.simpleWeather
import widgets.prayerTimes
import widgets.launcher

Popup {
    // Settings view dialog
    id: settingsPopup
    dim: true
    modal: true
    padding: 0
    background: Rectangle {
        color: 'black'
        opacity: .9
    }
    onOpened: {
        settingListView.forceActiveFocus()
    }

    onClosed: head.systemSettingsIconFocus.forceActiveFocus()

    ColumnLayout {
        anchors.fill: parent
        spacing: 0
        Rectangle {
            color: "#1a1919"
            opacity: .8
            Layout.fillWidth: true
            Layout.preferredHeight: 60
            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width
                height: 2
                color: 'black'
            }

            Label {
                text: 'Settings'
                anchors.centerIn: parent
                color: 'white'
                font.pixelSize: 24
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Rectangle {
                color: "#1a1919"
                opacity: .8
                Layout.fillHeight: true
                Layout.preferredWidth: 160
                ListView {
                    id: settingListView
                    anchors.fill: parent
                    keyNavigationEnabled: true
                    model: ["System settings", "City", "Remote control"]
                    highlight: Rectangle {
                        color: "#424242"
                    }
                    highlightMoveDuration: 10
                    Keys.onRightPressed: {
                        if (settingListView.currentIndex != 0)
                            settingsContent.children[currentIndex].up()
                    }
                    Keys.onPressed: function (event) {
                        if (settingListView.currentIndex == 0
                                && event.key === TeleCommande.ok)
                            __platform.launchSettings()
                    }

                    delegate: Button {
                        width: settingListView.width
                        height: 60
                        font.pixelSize: 18
                        background: Rectangle {
                            color: 'transparent'
                        }

                        Label {
                            anchors.centerIn: parent
                            width: parent.width
                            horizontalAlignment: Label.AlignHCenter
                            text: modelData
                            wrapMode: Label.WordWrap
                            color: 'white'
                        }
                    }
                }
            }

            StackLayout {
                id: settingsContent
                Layout.fillHeight: true
                Layout.fillWidth: true
                currentIndex: settingListView.currentIndex
                Keys.onLeftPressed: {
                    settingListView.forceActiveFocus()
                }

                Item {}

                Item {
                    function up() {
                        countryButtonSettings.forceActiveFocus()
                    }
                    Column {
                        width: parent.width - 20
                        padding: 10
                        spacing: 10
                        Label {
                            text: 'City'
                            color: 'white'
                            font.bold: true
                            font.pixelSize: 22
                        }
                        FocusZone {
                            id: countryButtonSettings
                            width: parent.width
                            height: 40
                            Keys.onPressed: function (event) {
                                if (event.key === TeleCommande.ok
                                        || event.key === Qt.Key_Space) {
                                    cityChoicePopup.show(countryButtonSettings)
                                }
                            }

                            RowLayout {
                                anchors.fill: parent
                                Label {
                                    text: 'Choose your city'
                                    color: 'white'
                                    leftPadding: 2
                                    font.pixelSize: 18
                                    Layout.fillWidth: true
                                }
                                Button {
                                    text: head.cityLabel.text ?? ''
                                    Layout.preferredHeight: 30
                                }
                            }
                        }
                    }
                }
                Item {
                    function up() {
                        homeButtonSettings.forceActiveFocus()
                    }

                    Column {
                        width: parent.width - 20
                        padding: 10
                        spacing: 10
                        Label {
                            text: 'Remote control'
                            color: 'white'
                            font.bold: true
                            font.pixelSize: 22
                        }
                        FocusZone {
                            id: homeButtonSettings
                            width: parent.width
                            height: 40
                            Keys.onPressed: function (event) {
                                if (event.key === TeleCommande.ok
                                        || event.key === Qt.Key_Space) {
                                    home.homeBinding = !home.homeBinding
                                    settings.homeBinding = home.homeBinding
                                }
                            }

                            RowLayout {
                                anchors.fill: parent
                                Label {
                                    text: 'Remap Home button to MomosLauncher'
                                    color: 'white'
                                    leftPadding: 2
                                    font.pixelSize: 18
                                    Layout.fillWidth: true
                                }
                                Switch {
                                    id: homeBingSwitch
                                    focus: true
                                    checked: home.homeBinding
                                    height: 30
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
