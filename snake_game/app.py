"""Coordinate rules, menus, SQLite storage and the Pygame lifecycle."""

from pathlib import Path

import pygame

from snake_game.controls import Action, Command, InputHandler
from snake_game.menus import Screen, UiState
from snake_game.model import Game, GameState
from snake_game.scores import ScoreStore, ScoreStoreError
from snake_game.settings import Difficulty, GameConfig
from snake_game.view import GameView

DEFAULT_DATABASE = Path(__file__).resolve().parent.parent / "data" / "highscores.sqlite3"


class SnakeApp:
    def __init__(
        self, config: GameConfig | None = None, database_path: Path | str | None = None
    ) -> None:
        self.config = config if config is not None else GameConfig()
        pygame.display.init()
        pygame.font.init()
        self.surface = pygame.display.set_mode((self.config.width, self.config.height))
        pygame.display.set_caption("Snake 2.0 | Robin & Silvan")
        self.clock = pygame.time.Clock()
        self.game = Game(self.config.columns, self.config.rows)
        self.ui = UiState()
        self.view = GameView(self.surface, self.config)
        self.view.reset(self.game)
        self.inputs = InputHandler()
        self.running = True
        self._elapsed = 0.0
        self._time_generation = 0
        self.database_path = Path(database_path) if database_path is not None else DEFAULT_DATABASE
        self.store: ScoreStore | None = None
        self._refresh_scores()
        pygame.key.stop_text_input()

    @property
    def step_seconds(self) -> float:
        return self.ui.difficulty.step_seconds

    def _refresh_scores(self) -> bool:
        try:
            if self.store is None:
                self.store = ScoreStore(self.database_path)
            entries = self.store.top()
            record = self.store.best()
        except ScoreStoreError:
            self.ui.database_error = "Highscores nicht verfügbar. Bitte später erneut versuchen."
            self.ui.high_scores = []
            return False
        self.ui.high_scores = entries
        self.ui.record = record
        self.ui.database_error = ""
        return True

    def _sync_text_input(self) -> None:
        if self.ui.screen is Screen.GAME_OVER and self.ui.selected == "name" and not self.ui.score_saved:
            pygame.key.start_text_input()
            pygame.key.set_text_input_rect(self.view.buttons_for(self.ui)["name"])
        else:
            pygame.key.stop_text_input()

    def _open(self, screen: Screen) -> None:
        self.ui.open(screen)
        self._elapsed = 0.0
        # Every transition invalidates frame time, including restart while playing.
        self._time_generation += 1
        self._sync_text_input()

    def _start_round(self) -> None:
        self.game.start()
        self.ui.score_saved = False
        self.view.reset(self.game)
        self._open(Screen.PLAYING)

    def _main_menu(self) -> None:
        self.game.state = GameState.MENU
        self.view.reset(self.game)
        self._open(Screen.MAIN)

    def _pause(self) -> None:
        if self.ui.screen is Screen.PLAYING:
            self.game.toggle_pause()
            self._open(Screen.PAUSE)
        elif self.ui.screen is Screen.PAUSE:
            self.game.toggle_pause()
            self.view.reset(self.game)
            self._open(Screen.PLAYING)

    def _save_score(self) -> None:
        if self.ui.score_saved:
            return
        try:
            if self.store is None:
                self.store = ScoreStore(self.database_path)
            self.store.save(self.ui.player_name, self.game.score)
        except ValueError as error:
            self.ui.message = str(error)
            self.ui.message_is_error = True
            self.ui.selected = "name"
        except ScoreStoreError:
            self.ui.message = "Speichern fehlgeschlagen. Bitte erneut versuchen."
            self.ui.message_is_error = True
            self.ui.database_error = "Highscores nicht verfügbar. Spielen bleibt möglich."
        else:
            self.ui.player_name = self.ui.player_name.strip()
            self.ui.score_saved = True
            self.ui.selected = "restart"
            self._refresh_scores()
            self.ui.message = "Dein Ergebnis wurde gespeichert."
            self.ui.message_is_error = False
        self._sync_text_input()

    def _activate(self, target: str) -> None:
        if target not in self.ui.items:
            return
        self.ui.selected = target
        if target in ("play", "restart"):
            self._start_round()
        elif target == "resume":
            self._pause()
        elif target == "main":
            self._main_menu()
        elif target == "scores":
            self._refresh_scores()
            self._open(Screen.HIGHSCORES)
        elif target == "settings":
            self._open(Screen.SETTINGS)
            self.ui.selected = self.ui.difficulty.name.lower()
        elif target in ("easy", "normal", "hard"):
            self.ui.difficulty = Difficulty[target.upper()]
        elif target == "quit":
            self.running = False
        elif target == "save":
            self._save_score()
        elif target == "name":
            self._sync_text_input()

    def handle_command(self, command: Command) -> None:
        if command.action is Action.QUIT:
            self.running = False
        elif command.action is Action.TURN and command.direction is not None:
            if self.ui.screen is Screen.PLAYING:
                self.game.turn(command.direction)
        elif command.action is Action.PAUSE:
            self._pause()
        elif command.action is Action.BACK:
            if self.ui.screen is Screen.PAUSE:
                self._pause()
            elif self.ui.screen in (Screen.SETTINGS, Screen.HIGHSCORES, Screen.GAME_OVER):
                self._main_menu()
        elif command.action is Action.NAVIGATE:
            self.ui.move(command.offset)
            self._sync_text_input()
        elif command.action is Action.TEXT:
            self.ui.append_name(command.text)
        elif command.action is Action.BACKSPACE:
            if self.ui.screen is Screen.GAME_OVER and self.ui.selected == "name" and not self.ui.score_saved:
                self.ui.player_name = self.ui.player_name[:-1]
                self.ui.message = ""
        elif command.action is Action.ACTIVATE:
            if command.target is None and self.ui.selected == "name":
                self._save_score()
            else:
                self._activate(command.target or self.ui.selected)

    def handle_event(self, event: pygame.event.Event) -> None:
        if event.type == pygame.WINDOWFOCUSLOST:
            if self.ui.screen is Screen.PLAYING:
                self._pause()
            return
        command = self.inputs.translate(
            event, self.view.buttons_for(self.ui),
            playing=self.ui.screen is Screen.PLAYING,
            editing_name=self.ui.screen is Screen.GAME_OVER and self.ui.selected == "name" and not self.ui.score_saved,
        )
        if command is not None:
            self.handle_command(command)

    def update(self, seconds: float) -> None:
        if self.ui.screen is not Screen.PLAYING or self.game.state is not GameState.RUNNING:
            self._elapsed = 0.0
            return
        self._elapsed += min(max(seconds, 0.0), self.step_seconds)
        if self._elapsed >= self.step_seconds:
            self._elapsed -= self.step_seconds
            previous = self.game.snake.segments.copy()
            self.game.step()
            self.view.record_step(previous, self.game)
            if self.game.state in (GameState.GAME_OVER, GameState.WON):
                self._refresh_scores()
                self._open(Screen.GAME_OVER)

    def run(self) -> None:
        try:
            while self.running:
                seconds = self.clock.tick(self.config.frames_per_second) / 1000.0
                generation = self._time_generation
                for event in pygame.event.get():
                    self.handle_event(event)
                    if not self.running:
                        break
                if not self.running:
                    break
                self.update(seconds if generation == self._time_generation else 0.0)
                alpha = self._elapsed / self.step_seconds if self.ui.screen is Screen.PLAYING else 1.0
                self.view.draw(self.game, self.ui, pygame.mouse.get_pos(), alpha, min(seconds, 0.05))
                pygame.display.flip()
        finally:
            pygame.quit()


def main() -> None:
    try:
        SnakeApp().run()
    finally:
        pygame.quit()
