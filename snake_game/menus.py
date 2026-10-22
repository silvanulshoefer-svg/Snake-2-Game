"""Screen state and keyboard focus; independent of Pygame and game rules."""

from dataclasses import dataclass, field
from enum import Enum, auto

from snake_game.scores import Highscore
from snake_game.settings import Difficulty


class Screen(Enum):
    MAIN = auto()
    PLAYING = auto()
    PAUSE = auto()
    GAME_OVER = auto()
    HIGHSCORES = auto()
    SETTINGS = auto()


@dataclass
class UiState:
    screen: Screen = Screen.MAIN
    selected: str = "play"
    player_name: str = ""
    score_saved: bool = False
    message: str = ""
    message_is_error: bool = False
    difficulty: Difficulty = Difficulty.NORMAL
    record: int = 0
    high_scores: list[Highscore] = field(default_factory=list)
    database_error: str = ""

    @property
    def items(self) -> tuple[str, ...]:
        return {
            Screen.MAIN: ("play", "scores", "settings", "quit"),
            Screen.PLAYING: (),
            Screen.PAUSE: ("resume", "restart", "main"),
            Screen.GAME_OVER: ("restart", "main") if self.score_saved else (
                "name", "save", "restart", "main"
            ),
            Screen.HIGHSCORES: ("main",),
            Screen.SETTINGS: ("easy", "normal", "hard", "main"),
        }[self.screen]

    def open(self, screen: Screen) -> None:
        self.screen = screen
        self.message = ""
        self.message_is_error = False
        self.selected = self.items[0] if self.items else ""

    def move(self, offset: int) -> None:
        if self.items:
            current = self.items.index(self.selected) if self.selected in self.items else 0
            self.selected = self.items[(current + offset) % len(self.items)]

    def append_name(self, text: str) -> None:
        if self.screen is not Screen.GAME_OVER or self.selected != "name" or self.score_saved:
            return
        if not all(character.isalnum() or character in " _-" for character in text):
            self.message = "Nur Buchstaben, Zahlen, Leerzeichen, - und _ erlaubt."
            self.message_is_error = True
        elif len(self.player_name + text) > 16:
            self.message = "Der Name darf höchstens 16 Zeichen haben."
            self.message_is_error = True
        else:
            self.player_name += text
            self.message = ""
            self.message_is_error = False
