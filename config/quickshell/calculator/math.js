.pragma library

// Expression evaluator for the calculator.
//
// No eval(): a tiny tokenizer and recursive-descent parser handle numbers,
// constants (π, e), the usual operators, parentheses, postfix ! and %, and
// the scientific functions. Trig functions respect the DEG/RAD setting.
// Precedence: ^ (right assoc) > unary - > * / and implicit multiplication >
// + - ; postfix ! and % bind tightest.

var FUNCTIONS = {
    sin: function (v, deg) { return deg ? Math.sin(v * Math.PI / 180) : Math.sin(v); },
    cos: function (v, deg) { return deg ? Math.cos(v * Math.PI / 180) : Math.cos(v); },
    tan: function (v, deg) { return deg ? Math.tan(v * Math.PI / 180) : Math.tan(v); },
    asin: function (v, deg) { return deg ? Math.asin(v) * 180 / Math.PI : Math.asin(v); },
    acos: function (v, deg) { return deg ? Math.acos(v) * 180 / Math.PI : Math.acos(v); },
    atan: function (v, deg) { return deg ? Math.atan(v) * 180 / Math.PI : Math.atan(v); },
    sinh: function (v) { return Math.sinh(v); },
    cosh: function (v) { return Math.cosh(v); },
    tanh: function (v) { return Math.tanh(v); },
    ln: function (v) {
        if (v <= 0) throw new Error("Domain error");
        return Math.log(v);
    },
    log: function (v) {
        if (v <= 0) throw new Error("Domain error");
        return Math.log(v) / Math.LN10;
    },
    sqrt: function (v) {
        if (v < 0) throw new Error("Domain error");
        return Math.sqrt(v);
    },
    abs: function (v) { return Math.abs(v); },
    exp: function (v) { return Math.exp(v); }
};

function isFunctionName(word) {
    return FUNCTIONS.hasOwnProperty(word);
}

function factorial(value) {
    if (value < 0 || Math.floor(value) !== value) throw new Error("Domain error");
    if (value > 170) return Infinity;
    var result = 1;
    for (var i = 2; i <= value; i++) result *= i;
    return result;
}

function normalizeSource(source) {
    return String(source)
        .replace(/×/g, "*")
        .replace(/÷/g, "/")
        .replace(/−/g, "-")
        .replace(/,/g, "")
        .replace(/\s+/g, " ");
}

function tokenize(source) {
    var s = normalizeSource(source);
    var tokens = [];
    var i = 0;
    while (i < s.length) {
        var ch = s.charAt(i);
        if (ch === " ") { i++; continue; }
        if (ch >= "0" && ch <= "9" || ch === ".") {
            var start = i;
            var dots = 0;
            while (i < s.length) {
                var c = s.charAt(i);
                if (c === ".") { dots++; i++; continue; }
                if (c >= "0" && c <= "9") { i++; continue; }
                break;
            }
            if (dots > 1) throw new Error("Bad number");
            var num = parseFloat(s.slice(start, i));
            if (isNaN(num)) throw new Error("Bad number");
            tokens.push({ type: "num", value: num });
            continue;
        }
        if (ch === "π") {
            tokens.push({ type: "num", value: Math.PI });
            i++;
            continue;
        }
        if (ch === "√") {
            tokens.push({ type: "func", value: "sqrt" });
            i++;
            continue;
        }
        if ((ch >= "a" && ch <= "z") || (ch >= "A" && ch <= "Z")) {
            var wstart = i;
            while (i < s.length) {
                var wc = s.charAt(i);
                if ((wc >= "a" && wc <= "z") || (wc >= "A" && wc <= "Z")) { i++; continue; }
                break;
            }
            var word = s.slice(wstart, i).toLowerCase();
            if (word === "pi") {
                tokens.push({ type: "num", value: Math.PI });
            } else if (word === "e") {
                tokens.push({ type: "num", value: Math.E });
            } else if (isFunctionName(word)) {
                tokens.push({ type: "func", value: word });
            } else {
                throw new Error("Unknown name");
            }
            continue;
        }
        if (ch === "(" || ch === ")") {
            tokens.push({ type: ch });
            i++;
            continue;
        }
        if ("+-*/^!%".indexOf(ch) !== -1) {
            tokens.push({ type: "op", value: ch });
            i++;
            continue;
        }
        throw new Error("Bad character");
    }
    return tokens;
}

function evaluate(source, angleUnit) {
    var tokens = tokenize(source);
    if (tokens.length === 0) return 0;
    var pos = 0;
    var useDegrees = angleUnit !== "rad";

    function peek() {
        return pos < tokens.length ? tokens[pos] : null;
    }
    function next() {
        return tokens[pos++];
    }
    function parseExpression() {
        var left = parseTerm();
        while (peek() && peek().type === "op"
                && (peek().value === "+" || peek().value === "-")) {
            var op = next().value;
            var right = parseTerm();
            left = op === "+" ? left + right : left - right;
        }
        return left;
    }
    function parseTerm() {
        var left = parseFactor();
        while (peek()) {
            var t = peek();
            if (t.type === "op" && (t.value === "*" || t.value === "/")) {
                next();
                var right = parseFactor();
                if (t.value === "/") {
                    if (right === 0) throw new Error("Division by zero");
                    left = left / right;
                } else {
                    left = left * right;
                }
            } else if (t.type === "num" || t.type === "(" || t.type === "func") {
                // Implicit multiplication: 2π, 2(3+4), 2sin(30).
                left = left * parseFactor();
            } else {
                break;
            }
        }
        return left;
    }
    function parseFactor() {
        var t = peek();
        if (t && t.type === "op" && (t.value === "-" || t.value === "+")) {
            next();
            var operand = parseFactor();
            return t.value === "-" ? -operand : operand;
        }
        var base = parsePostfix();
        if (peek() && peek().type === "op" && peek().value === "^") {
            next();
            var exponent = parseFactor();
            return Math.pow(base, exponent);
        }
        return base;
    }
    function parsePostfix() {
        var value = parsePrimary();
        while (true) {
            var t = peek();
            if (t && t.type === "op" && t.value === "!") {
                next();
                value = factorial(value);
            } else if (t && t.type === "op" && t.value === "%") {
                next();
                value = value / 100;
            } else {
                break;
            }
        }
        return value;
    }
    function parsePrimary() {
        var t = next();
        if (!t) throw new Error("Incomplete expression");
        if (t.type === "num") return t.value;
        if (t.type === "(") {
            var value = parseExpression();
            if (!peek() || peek().type !== ")") throw new Error("Missing )");
            next();
            return value;
        }
        if (t.type === "func") {
            var arg;
            if (peek() && peek().type === "(") {
                next();
                arg = parseExpression();
                if (!peek() || peek().type !== ")") throw new Error("Missing )");
                next();
            } else {
                arg = parseFactor();
            }
            return FUNCTIONS[t.value](arg, useDegrees);
        }
        throw new Error("Unexpected token");
    }

    var result = parseExpression();
    if (pos < tokens.length) throw new Error("Unexpected token");
    if (!isFinite(result)) throw new Error("Overflow");
    return result;
}

function formatNumber(value) {
    if (typeof value !== "number" || !isFinite(value) || isNaN(value)) return "Error";
    if (value === 0) return "0";
    var abs = Math.abs(value);
    if (abs >= 1e15 || abs < 1e-9) {
        return value.toExponential(8).replace(/\.?0+e/, "e");
    }
    var rounded = parseFloat(value.toPrecision(12));
    var text = String(rounded);
    if (text.indexOf("e") !== -1) {
        return rounded.toExponential(8).replace(/\.?0+e/, "e");
    }
    return text;
}
