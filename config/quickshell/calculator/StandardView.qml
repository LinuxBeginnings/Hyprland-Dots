// Standard calculator: digits, the four operators, %, ±, AC and backspace.

import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: view

    property Theme theme: null
    property ExpressionCore core: null

    spacing: 10

    function cleanDisplay(text) {
        return text.replace(/\*/g, "×").replace(/\//g, "÷").replace(/-/g, "−");
    }

    function handleKey(key) {
        view.core.handleKey(key);
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 112
        radius: 14
        gradient: Gradient {
            GradientStop { position: 0.0; color: view.theme ? Qt.darker(view.theme.surface, 1.18) : "#1c1c1f" }
            GradientStop { position: 0.30; color: view.theme ? view.theme.surface : "#232326" }
            GradientStop { position: 1.0; color: view.theme ? Qt.lighter(view.theme.surface, 1.08) : "#28282c" }
        }
        border.width: 1
        border.color: view.theme ? Qt.darker(view.theme.border, 1.05) : "#34343a"

        // Sunken top shadow line.
        Rectangle {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.topMargin: 1
            anchors.leftMargin: 14
            anchors.rightMargin: 14
            height: 2
            radius: 1
            color: "#000000"
            opacity: 0.28
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 3

            Text {
                Layout.fillWidth: true
                text: view.core.history
                horizontalAlignment: Text.AlignRight
                elide: Text.ElideLeft
                font.family: view.theme ? view.theme.fontFamily : "sans-serif"
                font.pixelSize: 14
                color: view.theme ? view.theme.muted : "#a9a3ab"
                visible: text.length > 0
            }

            Text {
                Layout.fillWidth: true
                Layout.fillHeight: true
                text: view.cleanDisplay(view.core.shown)
                horizontalAlignment: Text.AlignRight
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideLeft
                font.family: view.theme ? view.theme.fontFamily : "sans-serif"
                font.pixelSize: text.length <= 10 ? 40 : (text.length <= 14 ? 32 : (text.length <= 20 ? 24 : 19))
                color: view.core.isError
                    ? (view.theme ? view.theme.bad : "#f38ba8")
                    : (view.theme ? view.theme.text : "#e6e1e8")
            }
        }
    }

    GridLayout {
        Layout.fillWidth: true
        columns: 4
        rowSpacing: 10
        columnSpacing: 10

        CalcButton {
            Layout.fillWidth: true
            theme: view.theme
            label: "AC"
            variant: "danger"
            onClicked: view.core.clear()
        }
        CalcButton {
            Layout.fillWidth: true
            theme: view.theme
            label: "±"
            variant: "func"
            onClicked: view.core.toggleSign()
        }
        CalcButton {
            Layout.fillWidth: true
            theme: view.theme
            label: "%"
            variant: "func"
            onClicked: view.core.postfix("%")
        }
        CalcButton {
            Layout.fillWidth: true
            theme: view.theme
            label: "÷"
            variant: "op"
            onClicked: view.core.operator("/")
        }

        CalcButton {
            Layout.fillWidth: true
            theme: view.theme
            label: "7"
            onClicked: view.core.digit("7")
        }
        CalcButton {
            Layout.fillWidth: true
            theme: view.theme
            label: "8"
            onClicked: view.core.digit("8")
        }
        CalcButton {
            Layout.fillWidth: true
            theme: view.theme
            label: "9"
            onClicked: view.core.digit("9")
        }
        CalcButton {
            Layout.fillWidth: true
            theme: view.theme
            label: "×"
            variant: "op"
            onClicked: view.core.operator("*")
        }

        CalcButton {
            Layout.fillWidth: true
            theme: view.theme
            label: "4"
            onClicked: view.core.digit("4")
        }
        CalcButton {
            Layout.fillWidth: true
            theme: view.theme
            label: "5"
            onClicked: view.core.digit("5")
        }
        CalcButton {
            Layout.fillWidth: true
            theme: view.theme
            label: "6"
            onClicked: view.core.digit("6")
        }
        CalcButton {
            Layout.fillWidth: true
            theme: view.theme
            label: "−"
            variant: "op"
            onClicked: view.core.operator("-")
        }

        CalcButton {
            Layout.fillWidth: true
            theme: view.theme
            label: "1"
            onClicked: view.core.digit("1")
        }
        CalcButton {
            Layout.fillWidth: true
            theme: view.theme
            label: "2"
            onClicked: view.core.digit("2")
        }
        CalcButton {
            Layout.fillWidth: true
            theme: view.theme
            label: "3"
            onClicked: view.core.digit("3")
        }
        CalcButton {
            Layout.fillWidth: true
            theme: view.theme
            label: "+"
            variant: "op"
            onClicked: view.core.operator("+")
        }

        CalcButton {
            Layout.fillWidth: true
            Layout.columnSpan: 2
            theme: view.theme
            label: "0"
            onClicked: view.core.digit("0")
        }
        CalcButton {
            Layout.fillWidth: true
            theme: view.theme
            label: "."
            onClicked: view.core.digit(".")
        }
        CalcButton {
            Layout.fillWidth: true
            theme: view.theme
            label: "="
            variant: "accent"
            onClicked: view.core.evaluate()
        }
    }
}
