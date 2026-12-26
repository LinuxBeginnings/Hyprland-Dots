// Unit conversion mode: category chips, From / To unit selectors with a swap
// button, live result and a numeric keypad. Covers metric <-> imperial and
// speed conversions such as km/h to mph.

import QtQuick
import QtQuick.Layouts
import "units.js" as Units
import "math.js" as Calc

ColumnLayout {
    id: view

    property Theme theme: null
    property string categoryKey: "length"
    property string fromKey: "km"
    property string toKey: "mi"
    property string input: "1"

    readonly property var category: Units.getCategory(categoryKey)
    readonly property var fromUnit: Units.getUnit(category, fromKey)
    readonly property var toUnit: Units.getUnit(category, toKey)

    spacing: 10

    function selectCategory(key) {
        categoryKey = key;
        var cat = Units.getCategory(key);
        fromKey = cat.defaultFrom;
        toKey = cat.defaultTo;
    }

    function numericInput() {
        var value = parseFloat(input);
        return isNaN(value) ? 0 : value;
    }

    function unitText(unit) {
        return unit ? unit.symbol : "";
    }

    function resultText() {
        if (!fromUnit || !toUnit) return "0";
        var value = numericInput();
        var out = Units.convert(categoryKey, fromKey, toKey, value);
        return Calc.formatNumber(out);
    }

    function cycleFrom(direction) {
        var list = category.units;
        var index = Units.unitIndex(category, fromKey);
        index = (index + direction + list.length) % list.length;
        fromKey = list[index].key;
    }

    function cycleTo(direction) {
        var list = category.units;
        var index = Units.unitIndex(category, toKey);
        index = (index + direction + list.length) % list.length;
        toKey = list[index].key;
    }

    function swapUnits() {
        var temp = fromKey;
        fromKey = toKey;
        toKey = temp;
    }

    function digit(d) {
        if (d === ".") {
            if (input.indexOf(".") !== -1) return;
            input = input === "0" ? "0." : input + ".";
            return;
        }
        if (input === "0") input = d;
        else if (input === "-0") input = "-" + d;
        else input += d;
    }

    function backspace() {
        if (input.length <= 1) input = "0";
        else input = input.slice(0, -1);
        if (input === "-") input = "0";
    }

    function toggleSign() {
        if (input.charAt(0) === "-") input = input.slice(1);
        else if (input !== "0") input = "-" + input;
    }

    function handleKey(key) {
        if (/^[0-9.]$/.test(key)) { digit(key); return; }
        switch (key) {
        case "back": backspace(); return;
        case "clear": input = "0"; return;
        case "±": toggleSign(); return;
        }
    }

    // Category chips.
    Flow {
        Layout.fillWidth: true
        spacing: 6

        Repeater {
            model: Units.categories

            delegate: CalcButton {
                required property var modelData
                implicitWidth: 88
                implicitHeight: 36
                theme: view.theme
                label: modelData.label
                variant: "func"
                active: view.categoryKey === modelData.key
                onClicked: view.selectCategory(modelData.key)
            }
        }
    }

    // From unit row.
    RowLayout {
        Layout.fillWidth: true
        spacing: 6

        Text {
            text: "From"
            font.family: view.theme ? view.theme.fontFamily : "sans-serif"
            font.pixelSize: 13
            color: view.theme ? view.theme.muted : "#a9a3ab"
            Layout.preferredWidth: 40
        }
        CalcButton {
            implicitWidth: 40
            implicitHeight: 40
            theme: view.theme
            label: "◀"
            variant: "func"
            onClicked: view.cycleFrom(-1)
        }
        Text {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            text: view.fromUnit ? view.fromUnit.label : ""
            font.family: view.theme ? view.theme.fontFamily : "sans-serif"
            font.pixelSize: 16
            font.bold: true
            color: view.theme ? view.theme.text : "#e6e1e8"
        }
        CalcButton {
            implicitWidth: 40
            implicitHeight: 40
            theme: view.theme
            label: "▶"
            variant: "func"
            onClicked: view.cycleFrom(1)
        }
        CalcButton {
            implicitWidth: 40
            implicitHeight: 40
            theme: view.theme
            label: "⇄"
            variant: "op"
            onClicked: view.swapUnits()
        }
    }

    // To unit row.
    RowLayout {
        Layout.fillWidth: true
        spacing: 6

        Text {
            text: "To"
            font.family: view.theme ? view.theme.fontFamily : "sans-serif"
            font.pixelSize: 13
            color: view.theme ? view.theme.muted : "#a9a3ab"
            Layout.preferredWidth: 40
        }
        CalcButton {
            implicitWidth: 40
            implicitHeight: 40
            theme: view.theme
            label: "◀"
            variant: "func"
            onClicked: view.cycleTo(-1)
        }
        Text {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            text: view.toUnit ? view.toUnit.label : ""
            font.family: view.theme ? view.theme.fontFamily : "sans-serif"
            font.pixelSize: 16
            font.bold: true
            color: view.theme ? view.theme.text : "#e6e1e8"
        }
        CalcButton {
            implicitWidth: 40
            implicitHeight: 40
            theme: view.theme
            label: "▶"
            variant: "func"
            onClicked: view.cycleTo(1)
        }
        Item { implicitWidth: 40 }
    }

    // Input and live result.
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 124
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
                text: view.input + " " + view.unitText(view.fromUnit) + "  →  "
                    + view.unitText(view.toUnit)
                horizontalAlignment: Text.AlignRight
                elide: Text.ElideLeft
                font.family: view.theme ? view.theme.fontFamily : "sans-serif"
                font.pixelSize: 14
                color: view.theme ? view.theme.muted : "#a9a3ab"
            }

            Text {
                Layout.fillWidth: true
                Layout.fillHeight: true
                text: view.resultText() + " " + view.unitText(view.toUnit)
                horizontalAlignment: Text.AlignRight
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideLeft
                font.family: view.theme ? view.theme.fontFamily : "sans-serif"
                font.pixelSize: 34
                font.bold: true
                color: view.theme ? view.theme.accent : "#cba6f7"
            }
        }
    }

    // Keypad.
    GridLayout {
        Layout.fillWidth: true
        columns: 4
        rowSpacing: 10
        columnSpacing: 10

        CalcButton {
            Layout.fillWidth: true
            theme: view.theme
            label: "7"
            onClicked: view.digit("7")
        }
        CalcButton {
            Layout.fillWidth: true
            theme: view.theme
            label: "8"
            onClicked: view.digit("8")
        }
        CalcButton {
            Layout.fillWidth: true
            theme: view.theme
            label: "9"
            onClicked: view.digit("9")
        }
        CalcButton {
            Layout.fillWidth: true
            theme: view.theme
            label: "⌫"
            variant: "func"
            onClicked: view.backspace()
        }

        CalcButton {
            Layout.fillWidth: true
            theme: view.theme
            label: "4"
            onClicked: view.digit("4")
        }
        CalcButton {
            Layout.fillWidth: true
            theme: view.theme
            label: "5"
            onClicked: view.digit("5")
        }
        CalcButton {
            Layout.fillWidth: true
            theme: view.theme
            label: "6"
            onClicked: view.digit("6")
        }
        CalcButton {
            Layout.fillWidth: true
            theme: view.theme
            label: "AC"
            variant: "danger"
            onClicked: view.input = "0"
        }

        CalcButton {
            Layout.fillWidth: true
            theme: view.theme
            label: "1"
            onClicked: view.digit("1")
        }
        CalcButton {
            Layout.fillWidth: true
            theme: view.theme
            label: "2"
            onClicked: view.digit("2")
        }
        CalcButton {
            Layout.fillWidth: true
            theme: view.theme
            label: "3"
            onClicked: view.digit("3")
        }
        CalcButton {
            Layout.fillWidth: true
            theme: view.theme
            label: "."
            onClicked: view.digit(".")
        }

        CalcButton {
            Layout.fillWidth: true
            Layout.columnSpan: 2
            theme: view.theme
            label: "0"
            onClicked: view.digit("0")
        }
        CalcButton {
            Layout.fillWidth: true
            theme: view.theme
            label: "±"
            variant: "func"
            onClicked: view.toggleSign()
        }
        CalcButton {
            Layout.fillWidth: true
            theme: view.theme
            label: "⇄"
            variant: "op"
            onClicked: view.swapUnits()
        }
    }
}
