.pragma library

var names = ["Aurora", "Obsidian", "Ember", "Glacier", "Nebula", "Forest", "Cyberpunk", "Pearl"]

// Canvas, navigation, material, edge, focus, glow, secondary, text, muted,
// radius, opacity, shadow, top veil, bottom veil, navigation shape.
var colors = {
    Aurora:    ["#111127", "#202345", "#252b53", "#6865a4", "#8dffe7", "#775cf2", "#29cfb1", "#fbfaff", "#d2ddf7", 24, 0.81, 0.31, "#34245486", "#f2111127", 1],
    Obsidian:  ["#000000", "#13100e", "#211c16", "#756144", "#ffe0a0", "#ab8046", "#d2a557", "#fff8eb", "#ddccb2", 12, 0.94, 0.70, "#15000000", "#fc000000", 0],
    Ember:     ["#200b15", "#421725", "#52232c", "#b35650", "#ffd18e", "#e25443", "#fa8e45", "#fff4e8", "#ffd6c2", 20, 0.85, 0.45, "#342f101a", "#f9200b15", 0],
    Glacier:   ["#0b243c", "#16354f", "#27516a", "#83c2db", "#c8fbff", "#548ab6", "#5ac9eb", "#f3fbff", "#d5eef9", 30, 0.77, 0.26, "#29336884", "#f90b243c", 1],
    Nebula:    ["#160a2a", "#2a1747", "#3d205b", "#a268bf", "#ffc9fd", "#a148dd", "#686bff", "#fff6ff", "#ead2fb", 26, 0.82, 0.49, "#34292476", "#f9160a2a", 1],
    Forest:    ["#081d17", "#163629", "#234739", "#76947b", "#d5f5aa", "#4b8d60", "#8ab96d", "#f5ffec", "#dcecd1", 18, 0.87, 0.37, "#253a5939", "#f8081d17", 1],
    Cyberpunk: ["#100a20", "#201332", "#2a1d48", "#945b9b", "#62fff3", "#f452d2", "#47a9ff", "#fbf5ff", "#e4d5f7", 7, 0.85, 0.43, "#342b1858", "#f9100a20", 0],
    Pearl:     ["#edf4fb", "#ffffff", "#ffffff", "#8ea9c6", "#054782", "#80aedc", "#5786b7", "#152c48", "#36516e", 29, 0.87, 0.20, "#50ffffff", "#f4edf4fb", 1]
}
function palette(name) { return colors[name] || colors.Aurora }
function slug(name) { return names.includes(name) ? name.toLowerCase() : "aurora" }
