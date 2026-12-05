"""Optional short navigation cue through the existing system audio client."""
from pathlib import Path
import shutil

from PySide6.QtCore import QObject, QProcess, Slot


class Effects(QObject):
    def __init__(self, config):
        super().__init__()
        self.config = config
        self.player = shutil.which("paplay")
        self.sound = Path(__file__).resolve().parent.parent / "qml" / "assets" / "click.wav"
        self.process = QProcess(self)

    @Slot()
    def click(self):
        if (self.config.interfaceSounds and self.player and
                self.process.state() == QProcess.ProcessState.NotRunning):
            self.process.start(self.player, [str(self.sound)])
