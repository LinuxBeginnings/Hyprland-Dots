// Scientific calculator: standard keypad plus functions, constants, powers,
// roots, factorials and a DEG/RAD switch.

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
        if (key === "d" || key === "D") {
            view.core.angle = view.core.angle === "deg" ? "rad" : "deg";
            return;
        }
        view.core.handleKey(key);
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 8

        Text {
            Layout.fillWidth: true
            text: "Scientific"
            font.family: view.theme ? view.theme.fontFamily : "sans-serif"
            font.pixelSize: 13
            color: view.theme ? view.theme.muted : "#a9a3ab"
        }

        CalcButton {
            implicitWidth: 68
            implicitHeight: 34
            theme: view.theme
            label: view.core ? view.core.angle.toUpperCase() : "DEG"
            variant: "func"
            onClicked: {
                if (view.core) view.core.angle = view.core.angle === "deg" ? "rad" : "deg";
            }
        }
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
                font.pixelSize: text.length <= 12 ? 38 : (text.length <= 16 ? 30 : (text.length <= 22 ? 23 : 18))
                color: view.core.isError
                    ? (view.theme ? view.theme.bad : "#f38ba8")
                    : (view.theme ? view.theme.text : "#e6e1e8")
            }
        }
    }

    GridLayout {
        Layout.fillWidth: true
        columns: 5
        rowSpacing: 8
        columnSpacing: 8

        Repeater {
            model: ["sin", "cos", "tan", "ln", "log"]

            delegate: CalcButton {
                required property string modelData
                Layout.fillWidth: true
                theme: view.theme
                label: modelData
                variant: "func"
                onClicked: view.core.func(modelData)
            }
        }

        CalcButton {
            Layout.fillWidth: true
            theme: view.theme
            label: "√"
            variant: "func"
            onClicked: view.core.func("sqrt")
        }
        CalcButton {
            Layout.fillWidth: true
            theme: view.theme
            label: "x²"
            variant: "func"
            onClicked: view.core.square()
        }
        CalcButton {
            Layout.fillWidth: true
            theme: view.theme
            label: "xʸ"
            variant: "func"
            onClicked: view.core.operator("^")
        }
        CalcButton {
            Layout.fillWidth: true
            theme: view.theme
            label: "1/x"
            variant: "func"
            onClicked: view.core.inverse()
        }
        CalcButton {
            Layout.fillWidth: true
            theme: view.theme
            label: "abs"
            variant: "func"
            onClicked: view.core.func("abs")
        }

        CalcButton {
            Layout.fillWidth: true
            theme: view.theme
            label: "π"
            variant: "func"
            onClicked: view.core.constant("π")
        }
        CalcButton {
            Layout.fillWidth: true
            theme: view.theme
            label: "e"
            variant: "func"
            onClicked: view.core.constant("e")
        }
        CalcButton {
            Layout.fillWidth: true
            theme: view.theme
            label: "("
            variant: "func"
            onClicked: view.core.parenthesis("(")
        }
        CalcButton {
            Layout.fillWidth: true
            theme: view.theme
            label: ")"
            variant: "func"
            onClicked: view.core.parenthesis(")")
        }
        CalcButton {
            Layout.fillWidth: true
            theme: view.theme
            label: "n!"
            variant: "func"
            onClicked: view.core.postfix("!")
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
            label: "⌫"
            variant: "func"
            onClicked: view.core.backspace()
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
            theme: view.theme
            label: "±"
            variant: "func"
            onClicked: view.core.toggleSign()
        }
        CalcButton {
            Layout.fillWidth: true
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
