.pragma library

var names = ["Aurora", "Obsidian", "Ember", "Glacier", "Nebula", "Forest"]
var colors = {
    Aurora:   ["#101324", "#252848", "#222341", "#505985", "#77EAD5", "#6F64E8", "#2FAAB4", "#C8D6EF"],
    Obsidian: ["#101011", "#28241D", "#201E1A", "#5A4B33", "#F3CD78", "#8A6930", "#B58240", "#E4CFB4"],
    Ember:    ["#201018", "#49212B", "#3B1C26", "#744453", "#FFBE74", "#C84C4A", "#B86D36", "#FFD3BF"],
    Glacier:  ["#101D2E", "#233A58", "#1D334D", "#526A87", "#BEEDFF", "#4E83B3", "#83B1D8", "#DBECFF"],
    Nebula:   ["#171022", "#35204D", "#301C46", "#674A7E", "#FBB6EE", "#8A53DD", "#4D61D7", "#E8D1FA"],
    Forest:   ["#101D19", "#233B30", "#20352D", "#47715E", "#BCE8A3", "#42896C", "#6C9F67", "#D0E7D5"]
}
function palette(name) { return colors[name] || colors.Aurora }
