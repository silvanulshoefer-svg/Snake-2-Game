"""Pygame drawing for the classic Snake game, without external assets."""

from __future__ import annotations

import pygame

from snake_game.model import Direction, Game, GameState
from snake_game.settings import GameConfig


class GameView:
    """Draw the board and menus; game rules and input stay outside this class."""

    BACKGROUND = (12, 18, 25)
    PANEL = (22, 31, 41)
    BORDER = (48, 64, 76)
    TEXT = (236, 243, 247)
    MUTED = (153, 172, 185)
    GREEN = (91, 224, 135)
    RED = (247, 87, 99)

    def __init__(self, surface: pygame.Surface, config: GameConfig) -> None:
        self.surface = surface
        self.config = config
        self.board_rect = pygame.Rect(
            config.margin,
            config.header_height,
            config.columns * config.cell_size,
            config.rows * config.cell_size,
        )
        self.fonts = {
            "small": pygame.font.SysFont("segoeui", 13),
            "body": pygame.font.SysFont("segoeui", 16),
            "button": pygame.font.SysFont("segoeui", 18, bold=True),
            "title": pygame.font.SysFont("segoeui", 30, bold=True),
            "score": pygame.font.SysFont("segoeui", 32, bold=True),
        }
        self._button_rect: pygame.Rect | None = None

    @property
    def button_rect(self) -> pygame.Rect | None:
        """Return the action button drawn in the most recent frame, if any."""
        return self._button_rect

    def draw(self, game: Game, mouse_position: tuple[int, int]) -> None:
        self.surface.fill(self.BACKGROUND)
        self._draw_header(game.score)
        self._draw_board()
        if game.apple is not None:
            self._draw_apple(game.apple)
        self._draw_snake(game)
        self._draw_footer()
        self._button_rect = None
        if game.state != GameState.RUNNING:
            self._draw_overlay(game, mouse_position)

    def _text(
        self,
        text: str,
        font: str,
        color: tuple[int, int, int],
        position: tuple[int, int],
        *,
        centered: bool = False,
    ) -> None:
        rendered = self.fonts[font].render(text, True, color)
        rectangle = rendered.get_rect()
        if centered:
            rectangle.midtop = position
        else:
            rectangle.topleft = position
        self.surface.blit(rendered, rectangle)

    def _draw_header(self, score: int) -> None:
        margin = self.config.margin
        self._text("SNAKE", "title", self.TEXT, (margin, 21))
        self._text("Das klassische Grundspiel", "small", self.MUTED, (margin, 61))
        score_rect = pygame.Rect(self.config.width - margin - 142, 22, 142, 62)
        pygame.draw.rect(self.surface, self.PANEL, score_rect, border_radius=12)
        pygame.draw.rect(self.surface, self.BORDER, score_rect, width=1, border_radius=12)
        self._text("PUNKTE", "small", self.MUTED, (score_rect.x + 16, score_rect.y + 7))
        self._text(str(score), "title", self.GREEN, (score_rect.x + 15, score_rect.y + 23))

    def _draw_board(self) -> None:
        size = self.config.cell_size
        for row in range(self.config.rows):
            for column in range(self.config.columns):
                rectangle = self._cell_rect((column, row))
                color = (20, 31, 39) if (column + row) % 2 == 0 else (22, 34, 42)
                pygame.draw.rect(self.surface, color, rectangle)
        for column in range(self.config.columns + 1):
            x = self.board_rect.left + column * size
            pygame.draw.line(self.surface, (28, 42, 51), (x, self.board_rect.top), (x, self.board_rect.bottom))
        for row in range(self.config.rows + 1):
            y = self.board_rect.top + row * size
            pygame.draw.line(self.surface, (28, 42, 51), (self.board_rect.left, y), (self.board_rect.right, y))
        pygame.draw.rect(self.surface, self.BORDER, self.board_rect.inflate(2, 2), width=2)

    def _cell_rect(self, cell: tuple[int, int]) -> pygame.Rect:
        size = self.config.cell_size
        return pygame.Rect(
            self.board_rect.left + cell[0] * size,
            self.board_rect.top + cell[1] * size,
            size,
            size,
        )

    def _draw_apple(self, cell: tuple[int, int]) -> None:
        rectangle = self._cell_rect(cell)
        x, y = rectangle.center
        radius = max(4, self.config.cell_size // 3)
        pygame.draw.circle(self.surface, self.RED, (x, y + 2), radius)
        pygame.draw.circle(self.surface, (255, 143, 147), (x - radius // 3, y - radius // 4), max(1, radius // 4))
        pygame.draw.line(self.surface, (173, 122, 80), (x, y - radius + 3), (x + 1, y - radius - 3), width=2)
        pygame.draw.ellipse(self.surface, self.GREEN, (x + 2, y - radius - 3, 7, 4))

    def _draw_snake(self, game: Game) -> None:
        for index, cell in reversed(list(enumerate(game.snake.segments))):
            rectangle = self._cell_rect(cell).inflate(-4, -4)
            color = self.GREEN if index == 0 else (62, 182, 111)
            pygame.draw.rect(self.surface, color, rectangle, border_radius=6)
        if not game.snake.segments:
            return
        head = self._cell_rect(game.snake.segments[0])
        x, y = head.center
        forward = max(3, self.config.cell_size // 5)
        side = max(3, self.config.cell_size // 6)
        eyes = {
            Direction.UP: ((x - side, y - forward), (x + side, y - forward)),
            Direction.RIGHT: ((x + forward, y - side), (x + forward, y + side)),
            Direction.DOWN: ((x - side, y + forward), (x + side, y + forward)),
            Direction.LEFT: ((x - forward, y - side), (x - forward, y + side)),
        }[game.snake.direction]
        for position in eyes:
            pygame.draw.circle(self.surface, (12, 42, 29), position, max(2, self.config.cell_size // 12))

    def _draw_footer(self) -> None:
        self._text(
            "Pfeiltasten / WASD bewegen   |   ESC / P pausiert",
            "small",
            self.MUTED,
            (self.config.width // 2, self.board_rect.bottom + 18),
            centered=True,
        )

    def _draw_overlay(self, game: Game, mouse_position: tuple[int, int]) -> None:
        shade = pygame.Surface(self.board_rect.size, pygame.SRCALPHA)
        shade.fill((6, 12, 18, 190))
        self.surface.blit(shade, self.board_rect)
        panel = pygame.Rect(0, 0, 468, 322)
        panel.center = self.board_rect.center
        pygame.draw.rect(self.surface, self.PANEL, panel, border_radius=18)
        pygame.draw.rect(self.surface, self.BORDER, panel, width=1, border_radius=18)

        if game.state == GameState.MENU:
            badge, title = "KLASSISCHES SNAKE", "Bereit für Snake?"
            description = "Sammle Äpfel und bleib in Bewegung."
            score_label, score_text = "DEIN ZIEL", "1 Apfel = 1 Punkt"
            button_text, hint = "Play", "Wände und den eigenen Körper vermeiden."
        elif game.state == GameState.PAUSED:
            badge, title = "KURZE PAUSE", "Spiel pausiert"
            description = "Deine Runde wartet auf dich."
            score_label, score_text = "AKTUELLER PUNKTESTAND", str(game.score)
            button_text, hint = "Fortsetzen", "Auch mit ESC oder P fortsetzen."
        elif game.state == GameState.WON:
            badge, title = "GESCHAFFT", "Spielfeld gefüllt!"
            description = "Deine Schlange belegt das ganze Spielfeld."
            score_label, score_text = "DEIN PUNKTESTAND", str(game.score)
            button_text, hint = "Restart", "Bereit für eine neue Runde?"
        else:
            badge, title = "RUNDE BEENDET", "Game Over"
            description = "Eine Kollision hat deine Runde beendet."
            score_label, score_text = "DEIN PUNKTESTAND", str(game.score)
            button_text, hint = "Restart", "Neue Runde, neue Chance."

        center = panel.centerx
        self._text(badge, "small", self.GREEN, (center, panel.top + 24), centered=True)
        self._text(title, "title", self.TEXT, (center, panel.top + 53), centered=True)
        self._text(description, "body", self.MUTED, (center, panel.top + 103), centered=True)
        self._text(score_label, "small", self.MUTED, (center, panel.top + 146), centered=True)
        value_font = "button" if game.state == GameState.MENU else "score"
        self._text(score_text, value_font, self.TEXT, (center, panel.top + 167), centered=True)

        self._button_rect = pygame.Rect(center - 128, panel.top + 222, 256, 50)
        hovered = self._button_rect.collidepoint(mouse_position)
        button_color = (123, 239, 159) if hovered else self.GREEN
        pygame.draw.rect(self.surface, button_color, self._button_rect, border_radius=10)
        button_label = self.fonts["button"].render(button_text, True, (12, 39, 26))
        self.surface.blit(button_label, button_label.get_rect(center=self._button_rect.center))
        self._text(hint, "small", self.MUTED, (center, panel.top + 287), centered=True)
