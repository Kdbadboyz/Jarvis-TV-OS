from PySide6.QtCore import QSize, Qt
from PySide6.QtGui import QColor, QIcon, QPainter, QPen, QPixmap
from PySide6.QtQuick import QQuickImageProvider


FALLBACK_ICON = "application-x-executable"


class IconProvider(QQuickImageProvider):
    def __init__(self):
        super().__init__(QQuickImageProvider.Pixmap)

    def requestPixmap(self, icon_id, size, requested_size):
        w = requested_size.width() if requested_size.width() > 0 else 128
        h = requested_size.height() if requested_size.height() > 0 else 128
        target = QSize(w, h)

        icon = QIcon.fromTheme(icon_id)
        if icon.isNull():
            pixmap = QPixmap(icon_id)
            if pixmap.isNull():
                icon = QIcon.fromTheme(FALLBACK_ICON)
                if icon.isNull():
                    pm = QPixmap(target)
                    pm.fill(Qt.transparent)
                    painter = QPainter(pm)
                    painter.setRenderHint(QPainter.RenderHint.Antialiasing)
                    painter.scale(w / 64, h / 64)
                    painter.setPen(QPen(QColor("#70CAFF"), 2))
                    painter.setBrush(QColor("#182434"))
                    painter.drawRoundedRect(8, 8, 48, 48, 10, 10)
                    for x in (22, 36):
                        for y in (22, 36):
                            painter.drawRoundedRect(x, y, 7, 7, 2, 2)
                    painter.end()
                    return pm
                return icon.pixmap(target)
            return pixmap.scaled(target, Qt.KeepAspectRatio, Qt.SmoothTransformation)

        return icon.pixmap(target)
