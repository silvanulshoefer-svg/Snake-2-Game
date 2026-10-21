"""Pygame lifecycle and fixed-step game loop, separate from Snake rules."""

import pygame

from snake_game.controls import Action, Command, InputHandler
from snake_game.model import Game, GameState
from snake_game.settings import GameConfig
from snake_game.view import GameView


class SnakeApp:
    def __init__(self, config: GameConfig | None = None) -> None:
        self.config = config if config is not None else GameConfig()
        # Only initialise the subsystems we use; no audio device is needed.
        pygame.display.init()
        pygame.font.init()
        self.surface = pygame.display.set_mode((self.config.width, self.config.height))
        pygame.display.set_caption("Snake | Robin & Silvan")
        self.clock = pygame.time.Clock()
        self.game = Game(self.config.columns, self.config.rows)
        self.view = GameView(self.surface, self.config)
        self.inputs = InputHandler()
        self.running = True
        self._elapsed = 0.0

    def handle_command(self, command: Command) -> None:
        if command.action is Action.QUIT:
            self.running = False
        elif command.action is Action.TURN and command.direction is not None:
            self.game.turn(command.direction)
        elif command.action is Action.PAUSE:
            self.game.toggle_pause()
            self._elapsed = 0.0
        elif command.action is Action.ACTIVATE:
            if self.game.state in (GameState.MENU, GameState.GAME_OVER, GameState.WON):
                self.game.start()
                self._elapsed = 0.0
            elif self.game.state is GameState.PAUSED:
                self.game.toggle_pause()
                self._elapsed = 0.0

    def handle_event(self, event: pygame.event.Event) -> None:
        if event.type == pygame.WINDOWFOCUSLOST:
            if self.game.state is GameState.RUNNING:
                self.game.toggle_pause()
                self._elapsed = 0.0
            return
        command = self.inputs.translate(event, self.view.button_rect)
        if command is not None:
            self.handle_command(command)

    def update(self, seconds: float) -> None:
        if self.game.state is not GameState.RUNNING:
            self._elapsed = 0.0
            return
        # Ignore long stalls instead of performing a burst of unseen moves.
        self._elapsed += min(max(seconds, 0.0), self.config.step_seconds)
        if self._elapsed >= self.config.step_seconds:
            self._elapsed -= self.config.step_seconds
            self.game.step()

    def run(self) -> None:
        try:
            self.view.draw(self.game, pygame.mouse.get_pos())
            while self.running:
                seconds = self.clock.tick(self.config.frames_per_second) / 1000.0
                previous_state = self.game.state
                for event in pygame.event.get():
                    self.handle_event(event)
                    if not self.running:
                        break
                if not self.running:
                    break
                # Time spent on a menu or pause must not advance a fresh round.
                self.update(seconds if previous_state is GameState.RUNNING else 0.0)
                self.view.draw(self.game, pygame.mouse.get_pos())
                pygame.display.flip()
        finally:
            pygame.quit()


def main() -> None:
    try:
        app = SnakeApp()
        app.run()
    finally:
        pygame.quit()
