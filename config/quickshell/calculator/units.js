.pragma library

// Unit conversion tables for the calculator's Units mode.
//
// Most categories use a linear factor to a base unit: value_in_base = value *
// factor, value_out = value_in_base / factor. Temperature overrides this with
// toBase/fromBase because the scales have an offset.

var categories = [
    {
        key: "length",
        label: "Length",
        defaultFrom: "km",
        defaultTo: "mi",
        units: [
            { key: "km", label: "Kilometers", symbol: "km", factor: 1000 },
            { key: "mi", label: "Miles", symbol: "mi", factor: 1609.344 },
            { key: "m", label: "Meters", symbol: "m", factor: 1 },
            { key: "ft", label: "Feet", symbol: "ft", factor: 0.3048 },
            { key: "in", label: "Inches", symbol: "in", factor: 0.0254 },
            { key: "yd", label: "Yards", symbol: "yd", factor: 0.9144 },
            { key: "nmi", label: "Nautical miles", symbol: "nmi", factor: 1852 }
        ]
    },
    {
        key: "mass",
        label: "Mass",
        defaultFrom: "kg",
        defaultTo: "lb",
        units: [
            { key: "kg", label: "Kilograms", symbol: "kg", factor: 1 },
            { key: "lb", label: "Pounds", symbol: "lb", factor: 0.45359237 },
            { key: "g", label: "Grams", symbol: "g", factor: 0.001 },
            { key: "oz", label: "Ounces", symbol: "oz", factor: 0.028349523125 },
            { key: "st", label: "Stone", symbol: "st", factor: 6.35029318 },
            { key: "t", label: "Metric tons", symbol: "t", factor: 1000 }
        ]
    },
    {
        key: "speed",
        label: "Speed",
        defaultFrom: "kmh",
        defaultTo: "mph",
        units: [
            { key: "kmh", label: "Kilometers/hour", symbol: "km/h", factor: 0.2777777777777778 },
            { key: "mph", label: "Miles/hour", symbol: "mph", factor: 0.44704 },
            { key: "ms", label: "Meters/second", symbol: "m/s", factor: 1 },
            { key: "kn", label: "Knots", symbol: "kn", factor: 0.5144444444444445 },
            { key: "fts", label: "Feet/second", symbol: "ft/s", factor: 0.3048 }
        ]
    },
    {
        key: "temperature",
        label: "Temp",
        defaultFrom: "c",
        defaultTo: "f",
        units: [
            { key: "c", label: "Celsius", symbol: "°C", factor: 1 },
            { key: "f", label: "Fahrenheit", symbol: "°F",
              toBase: function (v) { return (v - 32) * 5 / 9; },
              fromBase: function (v) { return v * 9 / 5 + 32; } },
            { key: "k", label: "Kelvin", symbol: "K",
              toBase: function (v) { return v - 273.15; },
              fromBase: function (v) { return v + 273.15; } }
        ]
    },
    {
        key: "volume",
        label: "Volume",
        defaultFrom: "l",
        defaultTo: "galus",
        units: [
            { key: "l", label: "Liters", symbol: "L", factor: 1 },
            { key: "ml", label: "Milliliters", symbol: "mL", factor: 0.001 },
            { key: "galus", label: "Gallons (US)", symbol: "US gal", factor: 3.785411784 },
            { key: "galuk", label: "Gallons (Imperial)", symbol: "Imp gal", factor: 4.54609 },
            { key: "qt", label: "Quarts (US)", symbol: "US qt", factor: 0.946352946 },
            { key: "floz", label: "Fluid ounces (US)", symbol: "fl oz", factor: 0.0295735295625 },
            { key: "cup", label: "Cups (US)", symbol: "cup", factor: 0.2365882365 }
        ]
    },
    {
        key: "area",
        label: "Area",
        defaultFrom: "m2",
        defaultTo: "ft2",
        units: [
            { key: "m2", label: "Square meters", symbol: "m²", factor: 1 },
            { key: "km2", label: "Square kilometers", symbol: "km²", factor: 1000000 },
            { key: "ft2", label: "Square feet", symbol: "ft²", factor: 0.09290304 },
            { key: "mi2", label: "Square miles", symbol: "mi²", factor: 2589988.110336 },
            { key: "in2", label: "Square inches", symbol: "in²", factor: 0.00064516 },
            { key: "ha", label: "Hectares", symbol: "ha", factor: 10000 },
            { key: "acre", label: "Acres", symbol: "acre", factor: 4046.8564224 }
        ]
    },
    {
        key: "data",
        label: "Data",
        defaultFrom: "mb",
        defaultTo: "mib",
        units: [
            { key: "b", label: "Bytes", symbol: "B", factor: 1 },
            { key: "kb", label: "Kilobytes", symbol: "KB", factor: 1000 },
            { key: "mb", label: "Megabytes", symbol: "MB", factor: 1000000 },
            { key: "gb", label: "Gigabytes", symbol: "GB", factor: 1000000000 },
            { key: "tb", label: "Terabytes", symbol: "TB", factor: 1000000000000 },
            { key: "kib", label: "Kibibytes", symbol: "KiB", factor: 1024 },
            { key: "mib", label: "Mebibytes", symbol: "MiB", factor: 1048576 },
            { key: "gib", label: "Gibibytes", symbol: "GiB", factor: 1073741824 },
            { key: "tib", label: "Tebibytes", symbol: "TiB", factor: 1099511627776 }
        ]
    },
    {
        key: "time",
        label: "Time",
        defaultFrom: "h",
        defaultTo: "min",
        units: [
            { key: "s", label: "Seconds", symbol: "s", factor: 1 },
            { key: "min", label: "Minutes", symbol: "min", factor: 60 },
            { key: "h", label: "Hours", symbol: "h", factor: 3600 },
            { key: "day", label: "Days", symbol: "d", factor: 86400 },
            { key: "week", label: "Weeks", symbol: "wk", factor: 604800 }
        ]
    }
];

function getCategory(key) {
    for (var i = 0; i < categories.length; i++) {
        if (categories[i].key === key) return categories[i];
    }
    return categories[0];
}

function getUnit(category, key) {
    if (!category) return null;
    for (var i = 0; i < category.units.length; i++) {
        if (category.units[i].key === key) return category.units[i];
    }
    return category.units[0];
}

function unitIndex(category, key) {
    if (!category) return 0;
    for (var i = 0; i < category.units.length; i++) {
        if (category.units[i].key === key) return i;
    }
    return 0;
}

function convert(categoryKey, fromKey, toKey, value) {
    var category = getCategory(categoryKey);
    var from = getUnit(category, fromKey);
    var to = getUnit(category, toKey);
    var base = from.toBase ? from.toBase(value)
        : value * (from.factor !== undefined ? from.factor : 1);
    return to.fromBase ? to.fromBase(base)
        : base / (to.factor !== undefined ? to.factor : 1);
}
