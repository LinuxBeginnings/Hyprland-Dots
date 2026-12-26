// State and expression editing shared by Standard and Scientific modes.
//
// The current input is kept as an expression string ("12+sin(30)") and handed
// to math.js on "=". That makes scientific input and precedence exact instead
// of growing a chain of two-operand accumulator states.

import QtQuick
import QtQuick.Layouts
import "math.js" as Calc

QtObject {
    id: core

    property string expr: ""
    property string history: ""
    property bool evaluated: false
    property string angle: "deg"

    readonly property bool isError: expr === "Error"
    readonly property string shown: expr.length ? expr : "0"

    function clear() {
        expr = "";
        history = "";
        evaluated = false;
    }

    function beginFresh() {
        if (evaluated) {
            evaluated = false;
            history = "";
        }
    }

    function endsWithOperator(text) {
        return /[+\-*\/^]$/.test(text);
    }

    function digit(d) {
        if (evaluated || expr === "Error") {
            expr = "";
            history = "";
            evaluated = false;
        }
        if (d === ".") {
            var tail = /[0-9.]*$/.exec(expr)[0];
            if (tail.indexOf(".") !== -1) return;
            expr += tail === "" ? "0." : ".";
            return;
        }
        var zero = /(^|[+\-*\/^])0$/.exec(expr);
        if (zero) expr = expr.slice(0, -1) + d;
        else expr += d;
    }

    function operator(op) {
        if (expr === "Error") return;
        if (expr === "") {
            if (op === "-") expr = "-";
            return;
        }
        if (evaluated) {
            evaluated = false;
            history = "";
            expr += op;
            return;
        }
        if (endsWithOperator(expr)) {
            // Replace the last operator; keep a leading minus intact only when
            // it is the whole input ("-" then "+" becomes "+").
            expr = expr.slice(0, -1) + op;
            return;
        }
        // Allow "2*-3" style unary minus after an operator.
        if (op === "-" && expr.slice(-1) === "(") {
            expr += op;
            return;
        }
        expr += op;
    }

    function postfix(op) {
        if (expr === "" || expr === "Error") return;
        if (evaluated) {
            evaluated = false;
            history = "";
        }
        expr += op;
    }

    function constant(text) {
        if (evaluated || expr === "Error") {
            expr = text;
            history = "";
            evaluated = false;
            return;
        }
        var last = expr.slice(-1);
        if (/[0-9.)π]/.test(last)) expr += "*" + text;
        else if (last === ".") return;
        else expr += text;
    }

    function func(name) {
        if (evaluated) {
            expr = name + "(" + expr + ")";
            history = "";
            evaluated = false;
            return;
        }
        if (expr === "Error") {
            expr = "";
        }
        var last = expr.slice(-1);
        if (/[0-9.)π]/.test(last)) expr += "*" + name + "(";
        else expr += name + "(";
    }

    function parenthesis(key) {
        if (expr === "Error") return;
        if (evaluated) {
            evaluated = false;
            history = "";
        }
        if (key === "(") {
            var last = expr.slice(-1);
            if (/[0-9.)π]/.test(last)) expr += "*(";
            else expr += "(";
        } else {
            expr += ")";
        }
    }

    function square() {
        if (expr === "" || expr === "Error") return;
        if (evaluated) {
            evaluated = false;
            history = "";
        }
        expr += "^2";
    }

    function inverse() {
        if (expr === "" || expr === "Error") return;
        if (evaluated) {
            evaluated = false;
            history = "";
        }
        expr = "1/(" + expr + ")";
    }

    function toggleSign() {
        if (expr === "" || expr === "Error") {
            if (expr === "") expr = "-";
            return;
        }
        if (evaluated) {
            evaluated = false;
            history = "";
        }
        // Toggling removes a previously wrapped negative: (-5) -> 5.
        var neg = /\(-([0-9.]+)\)$/.exec(expr);
        if (neg) {
            expr = expr.slice(0, neg.index) + neg[1];
            return;
        }
        var pos = /(?:^|[+\-*\/^(])([0-9.]+)$/.exec(expr);
        if (!pos) return;
        var digits = pos[1];
        var prefixLen = pos[0].length - digits.length;
        expr = expr.slice(0, pos.index) + pos[0].slice(0, prefixLen)
            + "(-" + digits + ")";
    }

    function backspace() {
        if (evaluated) {
            clear();
            return;
        }
        if (expr === "") return;
        var funcMatch = /(sinh|cosh|tanh|asin|acos|atan|sin|cos|tan|ln|log|sqrt|abs|exp)\($/.exec(expr);
        if (funcMatch) {
            expr = expr.slice(0, expr.length - funcMatch[0].length);
            return;
        }
        expr = expr.slice(0, -1);
    }

    function evaluate() {
        if (expr === "") return;
        try {
            var result = Calc.evaluate(expr, angle);
            history = expr + " =";
            expr = Calc.formatNumber(result);
            evaluated = true;
        } catch (error) {
            history = expr;
            expr = "Error";
            evaluated = true;
        }
    }

    function handleKey(key) {
        switch (key) {
        case "clear": clear(); return;
        case "back": backspace(); return;
        case "=": evaluate(); return;
        case "±": toggleSign(); return;
        case "π": constant("π"); return;
        case "e": constant("e"); return;
        case "(":
        case ")": parenthesis(key); return;
        case "%":
        case "!": postfix(key); return;
        }
        if (/^[0-9.]$/.test(key)) { digit(key); return; }
        if (/^[+\-*\/^]$/.test(key)) { operator(key); return; }
    }
}
