import QtQuick

Canvas {
    id: icon
    required property string symbol
    property color ink: "#E1E9F4"
    onSymbolChanged: requestPaint()
    onInkChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    onPaint: {
        const c = getContext("2d")
        c.reset()
        c.scale(width / 24, height / 24)
        c.strokeStyle = ink
        c.lineWidth = 1.55
        c.lineJoin = "round"
        c.lineCap = "round"
        function line(points) {
            c.beginPath()
            c.moveTo(points[0], points[1])
            for (let i = 2; i < points.length; i += 2) c.lineTo(points[i], points[i + 1])
            c.stroke()
        }
        function box(x, y, w, h, r) {
            c.beginPath(); c.roundedRect(x, y, w, h, r, r); c.stroke()
        }
        function dot(x, y, r) { c.beginPath(); c.arc(x, y, r, 0, 2 * Math.PI); c.stroke() }
        switch (symbol) {
        case "home": line([3, 11, 12, 4, 21, 11, 19, 11, 19, 20, 5, 20, 5, 11, 3, 11]); line([10, 20, 10, 15, 14, 15, 14, 20]); break
        case "gaming": box(2, 7, 20, 11, 4); line([6, 12.5, 11, 12.5]); line([8.5, 10, 8.5, 15]); dot(16, 11, 0.75); dot(19, 14, 0.75); break
        case "media": box(3, 5, 18, 14, 2); line([10, 9, 15, 12, 10, 15, 10, 9]); break
        case "apps": for (let i = 0; i < 4; i++) box(4 + (i % 2) * 9, 4 + Math.floor(i / 2) * 9, 7, 7, 1); break
        case "settings": line([4, 6, 20, 6]); line([4, 12, 20, 12]); line([4, 18, 20, 18]); dot(8, 6, 2); dot(16, 12, 2); dot(10, 18, 2); break
        case "paint": line([4, 17, 5, 20, 9, 20, 20, 9, 15, 4, 4, 17]); line([12, 7, 17, 12]); break
        case "network": line([3, 9, 7, 6, 12, 5, 17, 6, 21, 9]); line([6, 13, 9, 11, 15, 11, 18, 13]); line([9, 16, 12, 14.5, 15, 16]); dot(12, 19, 0.8); break
        case "display": box(3, 4, 18, 13, 2); line([12, 17, 12, 21]); line([7, 21, 17, 21]); break
        case "person": dot(12, 7, 3); line([5, 21, 5, 17, 8, 13, 16, 13, 19, 17, 19, 21]); break
        case "update": line([5, 9, 8, 5, 15, 5, 20, 9, 20, 5]); line([19, 15, 16, 19, 9, 19, 4, 15, 4, 19]); break
        case "chip": box(6, 6, 12, 12, 2); box(9, 9, 6, 6, 1); for (const x of [9, 12, 15]) { line([x, 3, x, 6]); line([x, 18, x, 21]); line([3, x, 6, x]); line([18, x, 21, x]); } break
        case "weather": dot(11.5, 11.5, 4); line([11.5, 2, 11.5, 5]); line([11.5, 18, 11.5, 21]); line([2, 11.5, 5, 11.5]); line([18, 11.5, 21, 11.5]); line([5, 5, 7, 7]); line([16, 16, 18, 18]); line([5, 18, 7, 16]); line([16, 7, 18, 5]); break
        case "time": dot(12, 12, 9); line([12, 7, 12, 12, 16, 14]); break
        case "star": line([12, 3, 15, 9, 21, 10, 17, 15, 18, 21, 12, 18, 6, 21, 7, 15, 3, 10, 9, 9, 12, 3]); break
        case "plus": line([12, 4, 12, 20]); line([4, 12, 20, 12]); break
        case "folder": line([3, 19, 3, 6, 10, 6, 12, 9, 21, 9, 21, 19, 3, 19]); break
        case "drive": box(3, 5, 18, 14, 2); line([3, 13, 21, 13]); dot(7, 16, 0.6); break
        case "playstation": line([10, 20, 10, 4, 16, 6, 18, 9, 18, 13, 14, 12, 14, 8]); line([8, 13, 3, 15, 3, 17, 7, 19]); line([13, 18, 21, 15, 21, 18, 14, 21]); break
        case "xbox": dot(12, 12, 9); line([6, 6, 12, 11, 18, 6]); line([6, 19, 12, 11, 18, 19]); break
        case "pc": box(2, 5, 12, 10, 1); line([8, 15, 8, 19]); line([4, 19, 12, 19]); box(17, 4, 5, 16, 1); dot(19.5, 8, 0.55); break
        default: box(4, 4, 16, 16, 3); line([8, 12, 16, 12])
        }
    }
}
