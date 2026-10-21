"""Small, explicit configuration shared by the application and view."""

from dataclasses import dataclass


@dataclass(frozen=True)
class GameConfig:
    columns: int = 24
    rows: int = 20
    cell_size: int = 28
    margin: int = 32
    header_height: int = 106
    footer_height: int = 54
    step_seconds: float = 0.12
    frames_per_second: int = 60

    @property
    def width(self) -> int:
        return self.columns * self.cell_size + 2 * self.margin

    @property
    def height(self) -> int:
        return self.rows * self.cell_size + self.header_height + self.footer_height
