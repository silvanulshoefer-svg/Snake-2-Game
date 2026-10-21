"""Grid-based Snake rules. This module does not depend on Pygame."""

from dataclasses import dataclass
from enum import Enum, auto
from random import Random

Position = tuple[int, int]


class Direction(Enum):
    UP = (0, -1)
    RIGHT = (1, 0)
    DOWN = (0, 1)
    LEFT = (-1, 0)

    @property
    def vector(self) -> Position:
        return self.value

    @property
    def opposite(self) -> "Direction":
        dx, dy = self.vector
        return Direction((-dx, -dy))


class GameState(Enum):
    MENU = auto()
    RUNNING = auto()
    PAUSED = auto()
    GAME_OVER = auto()
    WON = auto()


@dataclass
class Snake:
    segments: list[Position]
    direction: Direction = Direction.RIGHT

    @property
    def head(self) -> Position:
        return self.segments[0]


class Game:
    """Own a single round; positions are grid cells, never display pixels."""

    def __init__(
        self, columns: int = 24, rows: int = 20, rng: Random | None = None
    ) -> None:
        if columns < 4 or rows < 4:
            raise ValueError("Das Spielfeld muss mindestens 4 x 4 Zellen gross sein.")
        self.columns = columns
        self.rows = rows
        self.rng = rng if rng is not None else Random()
        self.state = GameState.MENU
        self._reset()

    def _reset(self) -> None:
        x, y = self.columns // 2, self.rows // 2
        self.snake = Snake([(x, y), (x - 1, y), (x - 2, y)])
        self.score = 0
        self._next_direction: Direction | None = None
        self.apple = self._spawn_apple()

    def start(self) -> None:
        """Start a fresh round, including after a loss or a full board."""
        self._reset()
        self.state = GameState.RUNNING

    def turn(self, direction: Direction) -> bool:
        """Queue at most one turn per step so fast keys cannot reverse the snake."""
        if self.state is not GameState.RUNNING or self._next_direction is not None:
            return False
        if direction in (self.snake.direction, self.snake.direction.opposite):
            return False
        self._next_direction = direction
        return True

    def toggle_pause(self) -> None:
        if self.state is GameState.RUNNING:
            self.state = GameState.PAUSED
        elif self.state is GameState.PAUSED:
            self.state = GameState.RUNNING

    def step(self) -> None:
        """Advance exactly one cell. The application controls the step interval."""
        if self.state is not GameState.RUNNING:
            return
        if self._next_direction is not None:
            self.snake.direction = self._next_direction
            self._next_direction = None

        dx, dy = self.snake.direction.vector
        x, y = self.snake.head
        new_head = (x + dx, y + dy)
        growing = new_head == self.apple
        # Without growth the tail leaves its cell in the same step.
        occupied = self.snake.segments if growing else self.snake.segments[:-1]
        if (
            not (0 <= new_head[0] < self.columns and 0 <= new_head[1] < self.rows)
            or new_head in occupied
        ):
            self.state = GameState.GAME_OVER
            return

        self.snake.segments.insert(0, new_head)
        if growing:
            self.score += 1
            self.apple = self._spawn_apple()
            if self.apple is None:
                self.state = GameState.WON
        else:
            self.snake.segments.pop()

    def _spawn_apple(self) -> Position | None:
        """Choose from free cells directly, also when the board is nearly full."""
        occupied = set(self.snake.segments)
        free_cells = [
            (x, y)
            for y in range(self.rows)
            for x in range(self.columns)
            if (x, y) not in occupied
        ]
        return self.rng.choice(free_cells) if free_cells else None
