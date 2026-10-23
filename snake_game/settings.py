"""Small, explicit configuration shared by the application and view."""

from dataclasses import dataclass
from enum import Enum


class Difficulty(Enum):
    EASY = ("Einfach", 0.18)
    NORMAL = ("Normal", 0.12)
    HARD = ("Schwer", 0.075)

    @property
    def label(self) -> str:
        return self.value[0]

    @property
    def step_seconds(self) -> float:
        return self.value[1]


@dataclass(frozen=True)
class GameConfig:
    columns: int = 24
    rows: int = 20
    cell_size: int = 28
    margin: int = 32
    header_height: int = 106
    footer_height: int = 54
    frames_per_second: int = 60

    @property
    def width(self) -> int:
        return self.columns * self.cell_size + 2 * self.margin

    @property
    def height(self) -> int:
        return self.rows * self.cell_size + self.header_height + self.footer_height
