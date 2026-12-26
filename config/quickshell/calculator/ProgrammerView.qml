// Programmer calculator: HEX / DEC / OCT / BIN display, base-restricted digit
// entry, bitwise operations, shifts and integer arithmetic. Values are kept as
// JavaScript numbers; bitwise math follows 32-bit signed semantics.

import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: view

    property Theme theme: null
    property int base: 10
    property string value: "0"
    property real stored: 0
    property bool hasStored: false
    property string pendingOp: ""
    property bool fresh: true
    property string error: ""

    readonly property var bases: [
        { label: "HEX", base: 16 },
        { label: "DEC", base: 10 },
        { label: "OCT", base: 8 },
        { label: "BIN", base: 2 }
    ]

    spacing: 10

    function parseValue(text, radix) {
        var n = parseInt(text, radix);
        return isNaN(n) ? 0 : n;
    }

    function currentNumber() {
        return parseValue(value, base);
    }

    function formatInBase(number, radix) {
        if (!isFinite(number) || isNaN(number)) return "0";
        var n = Math.trunc(number);
        if (radix === 10) return String(n);
        if (n < 0) return "-" + Math.abs(n).toString(radix).toUpperCase();
        return n.toString(radix).toUpperCase();
    }

    function formatDisplay(text) {
        // Current value string is already in the active base; just add spacing
        // so long binary values are readable.
        if (base !== 2) return text;
        var neg = text.charAt(0) === "-";
        var body = neg ? text.slice(1) : text;
        var out = "";
        for (var i = 0; i < body.length; i++) {
            if (i > 0 && (body.length - i) % 4 === 0) out += " ";
            out += body.charAt(i);
        }
        return (neg ? "-" : "") + out;
    }

    function rowValue(radix) {
        if (error !== "") return "Error";
        return formatInBase(currentNumber(), radix);
    }

    function setBase(radix) {
        if (error !== "") {
            error = "";
            value = "0";
        }
        var n = currentNumber();
        base = radix;
        value = formatInBase(n, radix);
        fresh = true;
    }

    function compute(a, op, b) {
        switch (op) {
        case "+": return a + b;
        case "-": return a - b;
        case "*": return a * b;
        case "/":
            if (b === 0) return NaN;
            return Math.trunc(a / b);
        case "AND": return a & b;
        case "OR": return a | b;
        case "XOR": return a ^ b;
        case "<<": return a << b;
        case ">>": return a >> b;
        }
        return b;
    }

    function applyPending() {
        var a = stored;
        var b = currentNumber();
        var result = compute(a, pendingOp, b);
        if (isNaN(result)) {
            error = "Error";
            value = "0";
            hasStored = false;
            pendingOp = "";
            fresh = true;
            return;
        }
        stored = result;
        value = formatInBase(result, base);
        fresh = true;
    }

    function digit(d) {
        var upper = d.toUpperCase();
        var digitValue = parseInt(upper, 16);
        if (isNaN(digitValue) || digitValue >= base) return;
        if (error !== "") {
            error = "";
            value = "0";
            fresh = true;
        }
        if (fresh) {
            value = upper === "0" ? "0" : upper;
            fresh = false;
        } else if (value === "0") {
            value = upper;
        } else {
            if (value.length >= 32) return;
            value += upper;
        }
    }

    function op(name) {
        if (error !== "") return;
        if (hasStored && !fresh) applyPending();
        if (error !== "") return;
        if (!hasStored) {
            stored = currentNumber();
            hasStored = true;
        } else if (!fresh) {
            stored = currentNumber();
        }
        pendingOp = name;
        fresh = true;
    }

    function equals() {
        if (error !== "") return;
        if (hasStored && pendingOp !== "") applyPending();
        hasStored = false;
        pendingOp = "";
        fresh = true;
    }

    function not() {
        if (error !== "") return;
        var result = ~currentNumber();
        value = formatInBase(result, base);
        fresh = true;
    }

    function negate() {
        if (error !== "") return;
        value = formatInBase(-currentNumber(), base);
        fresh = true;
    }

    function clear() {
        value = "0";
        stored = 0;
        hasStored = false;
        pendingOp = "";
        fresh = true;
        error = "";
    }

    function backspace() {
        if (error !== "") {
            error = "";
            value = "0";
            return;
        }
        if (fresh) return;
        if (value.length <= 1) value = "0";
        else value = value.slice(0, -1);
    }

    function press(key) {
        if (/^[0-9a-fA-F]$/.test(key)) { digit(key); return; }
        switch (key) {
        case "clear": clear(); return;
        case "back": backspace(); return;
        case "=": equals(); return;
        case "NOT": not(); return;
        case "±": negate(); return;
        case "AND":
        case "OR":
        case "XOR":
        case "<<":
        case ">>":
            op(key);
            return;
        case "+":
        case "-":
        case "*":
        case "/":
            op(key);
            return;
        }
    }

    function handleKey(key) {
        if (key === "=" || key === "clear" || key === "back" || key === "±") {
            press(key);
            return;
        }
        if (/^[0-9a-fA-F+\-*\/]$/.test(key)) press(key);
    }

    // Base selector row.
    RowLayout {
        Layout.fillWidth: true
        spacing: 6

        Repeater {
            model: view.bases

            delegate: CalcButton {
                required property var modelData
                Layout.fillWidth: true
                implicitHeight: 36
                theme: view.theme
                label: modelData.label
                active: view.base === modelData.base
                onClicked: view.setBase(modelData.base)
            }
        }
    }

    // Display with the current value and all four base readings.
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 152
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
            spacing: 5

            Text {
                Layout.fillWidth: true
                text: view.error !== "" ? "Error" : view.formatDisplay(view.value)
                horizontalAlignment: Text.AlignRight
                elide: Text.ElideLeft
                font.family: view.theme ? view.theme.fontFamily : "sans-serif"
                font.pixelSize: text.length <= 12 ? 34 : (text.length <= 20 ? 26 : 19)
                color: view.error !== ""
                    ? (view.theme ? view.theme.bad : "#f38ba8")
                    : (view.theme ? view.theme.text : "#e6e1e8")
            }

            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: view.theme ? view.theme.border : "#3a3a3f"
            }

            Repeater {
                model: [
                    { label: "HEX", radix: 16 },
                    { label: "DEC", radix: 10 },
                    { label: "OCT", radix: 8 },
                    { label: "BIN", radix: 2 }
                ]

                delegate: RowLayout {
                    required property var modelData
                    Layout.fillWidth: true
                    spacing: 8

                    Text {
                        text: modelData.label
                        font.family: view.theme ? view.theme.fontFamily : "sans-serif"
                        font.pixelSize: 12
                        color: view.base === modelData.radix
                            ? (view.theme ? view.theme.accent : "#cba6f7")
                            : (view.theme ? view.theme.muted : "#a9a3ab")
                        Layout.preferredWidth: 36
                    }
                    Text {
                        Layout.fillWidth: true
                        text: view.rowValue(modelData.radix)
                        horizontalAlignment: Text.AlignRight
                        elide: Text.ElideLeft
                        font.family: view.theme ? view.theme.fontFamily : "sans-serif"
                        font.pixelSize: 14
                        color: view.theme ? view.theme.text : "#e6e1e8"
                    }
                }
            }
        }
    }

    // Hex digit row.
    GridLayout {
        Layout.fillWidth: true
        columns: 6
        columnSpacing: 8

        Repeater {
            model: ["A", "B", "C", "D", "E", "F"]

            delegate: CalcButton {
                required property string modelData
                Layout.fillWidth: true
                implicitHeight: 42
                theme: view.theme
                label: modelData
                disabled: view.base !== 16
                onClicked: view.digit(modelData)
            }
        }
    }

    // Bitwise and shift keys.
    GridLayout {
        Layout.fillWidth: true
        columns: 5
        columnSpacing: 8
        rowSpacing: 8

        CalcButton {
            Layout.fillWidth: true
            theme: view.theme
            label: "AND"
            variant: "op"
            onClicked: view.press("AND")
        }
        CalcButton {
            Layout.fillWidth: true
            theme: view.theme
            label: "OR"
            variant: "op"
            onClicked: view.press("OR")
        }
        CalcButton {
            Layout.fillWidth: true
            theme: view.theme
            label: "XOR"
            variant: "op"
            onClicked: view.press("XOR")
        }
        CalcButton {
            Layout.fillWidth: true
            theme: view.theme
            label: "NOT"
            variant: "func"
            onClicked: view.press("NOT")
        }
        CalcButton {
            Layout.fillWidth: true
            theme: view.theme
            label: "±"
            variant: "func"
            onClicked: view.press("±")
        }

        CalcButton {
            Layout.fillWidth: true
            theme: view.theme
            label: "<<"
            variant: "op"
            onClicked: view.press("<<")
        }
        CalcButton {
            Layout.fillWidth: true
            theme: view.theme
            label: ">>"
            variant: "op"
            onClicked: view.press(">>")
        }
        CalcButton {
            Layout.fillWidth: true
            theme: view.theme
            label: "AC"
            variant: "danger"
            onClicked: view.clear()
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
            label: "="
            variant: "accent"
            onClicked: view.equals()
        }
    }

    // Numeric keypad with integer arithmetic.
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
            label: "÷"
            variant: "op"
            onClicked: view.press("/")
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
            label: "×"
            variant: "op"
            onClicked: view.press("*")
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
            label: "−"
            variant: "op"
            onClicked: view.press("-")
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
            label: "+"
            variant: "op"
            onClicked: view.press("+")
        }
    }
}
