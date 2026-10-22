"""Snake 2.0 presentation: procedural artwork, menus and smooth grid rendering."""

from __future__ import annotations

from datetime import datetime, timezone
from math import sin

import pygame

from snake_game.effects import ParticleSystem
from snake_game.menus import Screen, UiState
from snake_game.model import Game, GameState
from snake_game.settings import Difficulty, GameConfig


class GameView:
    """Render snapshots and UI state, without changing game or database state."""

    BACKGROUND = (8, 15, 28)
    PANEL = (16, 29, 46)
    BORDER = (37, 56, 77)
    TEXT = (239, 247, 253)
    MUTED = (148, 169, 190)
    MINT = (103, 237, 183)
    CYAN = (105, 207, 236)
    CORAL = (255, 119, 133)

    def __init__(self, surface: pygame.Surface, config: GameConfig) -> None:
        self.surface = surface
        self.config = config
        self.board_rect = pygame.Rect(
            config.margin, config.header_height,
            config.columns * config.cell_size, config.rows * config.cell_size,
        )
        self.fonts = {
            "tiny": pygame.font.SysFont("segoeui", 11, bold=True),
            "small": pygame.font.SysFont("segoeui", 13),
            "body": pygame.font.SysFont("segoeui", 16),
            "button": pygame.font.SysFont("segoeui", 18, bold=True),
            "subheading": pygame.font.SysFont("segoeui", 22, bold=True),
            "title": pygame.font.SysFont("segoeui", 36, bold=True),
            "number": pygame.font.SysFont("segoeui", 38, bold=True),
            "hero": pygame.font.SysFont("segoeui", 64, bold=True),
        }
        self.effects = ParticleSystem()
        self._previous_segments: list[tuple[int, int]] = []
        self._current_segments: list[tuple[int, int]] = []
        self._time = 0.0
        self._background = self._make_background()
        self._board = self._make_board()
        self._glows: dict[tuple[tuple[int, int, int], int], pygame.Surface] = {}

    def buttons_for(self, ui: UiState) -> dict[str, pygame.Rect]:
        """Return current hit areas independently of drawing or previous frames."""
        left = self.config.margin
        width = self.config.width - 2 * left
        center = self.config.width // 2
        if ui.screen is Screen.MAIN:
            half = (width - 16) // 2
            return {
                "play": pygame.Rect(left, 406, width, 56),
                "scores": pygame.Rect(left, 474, half, 52),
                "settings": pygame.Rect(left + half + 16, 474, half, 52),
                "quit": pygame.Rect(left, 538, width, 52),
            }
        if ui.screen is Screen.PAUSE:
            return {
                "resume": pygame.Rect(center - 224, 320, 448, 56),
                "restart": pygame.Rect(center - 224, 388, 448, 50),
                "main": pygame.Rect(center - 224, 450, 448, 50),
            }
        if ui.screen is Screen.GAME_OVER:
            return {
                "name": pygame.Rect(center - 248, 338, 496, 52),
                "save": pygame.Rect(center - 248, 404, 496, 50),
                "restart": pygame.Rect(center - 248, 511, 240, 50),
                "main": pygame.Rect(center + 8, 511, 240, 50),
            }
        if ui.screen is Screen.HIGHSCORES:
            return {"main": pygame.Rect(left, 552, width, 54)}
        if ui.screen is Screen.SETTINGS:
            return {
                "easy": pygame.Rect(left, 228, width, 86),
                "normal": pygame.Rect(left, 326, width, 86),
                "hard": pygame.Rect(left, 424, width, 86),
                "main": pygame.Rect(left, 554, width, 54),
            }
        return {}

    def reset(self, game: Game) -> None:
        """Reset visual history at a new round; never carry effects across games."""
        self._previous_segments = game.snake.segments.copy()
        self._current_segments = game.snake.segments.copy()
        self.effects.clear()

    def record_step(self, previous_segments: list[tuple[int, int]], game: Game) -> None:
        self._previous_segments = previous_segments.copy()
        self._current_segments = game.snake.segments.copy()
        if len(game.snake.segments) > len(previous_segments):
            self.effects.burst(self._cell_center(game.snake.head))

    def draw(
        self, game: Game, ui: UiState, mouse_position: tuple[int, int],
        alpha: float = 1.0, seconds: float = 0.0,
    ) -> None:
        self._time += max(0.0, min(seconds, 0.1))
        if ui.screen is Screen.PLAYING:
            self.effects.update(seconds)
        self.surface.blit(self._background, (0, 0))
        if ui.screen in (Screen.PLAYING, Screen.PAUSE, Screen.GAME_OVER):
            self._draw_game(game, ui, alpha)
            if ui.screen is not Screen.PLAYING:
                shade = pygame.Surface(self.surface.get_size(), pygame.SRCALPHA)
                shade.fill((4, 10, 21, 190))
                self.surface.blit(shade, (0, 0))
        else:
            self._brand()

        if ui.screen is Screen.MAIN:
            self._main_menu(ui, mouse_position)
        elif ui.screen is Screen.PAUSE:
            self._pause(game, ui, mouse_position)
        elif ui.screen is Screen.GAME_OVER:
            self._game_over(game, ui, mouse_position)
        elif ui.screen is Screen.HIGHSCORES:
            self._highscores(ui, mouse_position)
        elif ui.screen is Screen.SETTINGS:
            self._settings(ui, mouse_position)

        if ui.database_error:
            self._database_warning(ui)
        self._footer(ui)

    def _make_background(self) -> pygame.Surface:
        background = pygame.Surface((self.config.width, self.config.height))
        for y in range(self.config.height):
            fraction = y / self.config.height
            color = (8 + int(3 * fraction), 15 + int(3 * fraction), 28 + int(5 * fraction))
            pygame.draw.line(background, color, (0, y), (self.config.width, y))
        return background

    def _make_board(self) -> pygame.Surface:
        board = pygame.Surface(self.board_rect.size, pygame.SRCALPHA)
        pygame.draw.rect(board, (12, 25, 38), board.get_rect(), border_radius=14)
        size = self.config.cell_size
        for column in range(1, self.config.columns):
            x = column * size
            pygame.draw.line(board, (19, 35, 49), (x, 1), (x, board.get_height() - 2))
        for row in range(1, self.config.rows):
            y = row * size
            pygame.draw.line(board, (19, 35, 49), (1, y), (board.get_width() - 2, y))
        pygame.draw.rect(board, self.BORDER, board.get_rect(), width=1, border_radius=14)
        return board

    def _text(
        self, text: str, font: str, color: tuple[int, int, int],
        position: tuple[int, int], *, align: str = "left", max_width: int | None = None,
    ) -> pygame.Rect:
        if max_width is not None:
            text = self._shorten(text, font, max_width)
        rendered = self.fonts[font].render(text, True, color)
        rect = rendered.get_rect()
        if align == "center":
            rect.midtop = position
        elif align == "right":
            rect.topright = position
        else:
            rect.topleft = position
        self.surface.blit(rendered, rect)
        return rect

    def _shorten(self, text: str, font: str, width: int) -> str:
        if self.fonts[font].size(text)[0] <= width:
            return text
        while text and self.fonts[font].size(text + "…")[0] > width:
            text = text[:-1]
        return text + "…"

    def _wrapped(
        self, text: str, position: tuple[int, int], width: int,
        color: tuple[int, int, int] | None = None, *, font: str = "small",
        max_lines: int = 2, line_height: int = 20,
    ) -> None:
        words = text.split()
        lines: list[str] = []
        current = ""
        for word in words:
            candidate = f"{current} {word}".strip()
            if current and self.fonts[font].size(candidate)[0] > width:
                lines.append(current)
                current = word
            else:
                current = candidate
        if current:
            lines.append(current)
        for index, line in enumerate(lines[:max_lines]):
            if index == max_lines - 1 and len(lines) > max_lines:
                line = self._shorten(line + " …", font, width)
            self._text(
                line, font, color or self.MUTED,
                (position[0], position[1] + index * line_height), max_width=width,
            )

    def _panel(self, rect: pygame.Rect, *, color: tuple[int, int, int] | None = None) -> None:
        shadow = pygame.Surface((rect.width + 24, rect.height + 24), pygame.SRCALPHA)
        pygame.draw.rect(shadow, (0, 0, 0, 35), shadow.get_rect(), border_radius=24)
        self.surface.blit(shadow, (rect.x - 12, rect.y + 3))
        pygame.draw.rect(self.surface, color or self.PANEL, rect, border_radius=18)
        pygame.draw.rect(self.surface, self.BORDER, rect, width=1, border_radius=18)

    def _glow(self, center: tuple[int, int], color: tuple[int, int, int], radius: int) -> None:
        key = (color, radius)
        if key not in self._glows:
            glow = pygame.Surface((radius * 2, radius * 2), pygame.SRCALPHA)
            for scale, opacity in ((1.0, 5), (0.75, 7), (0.5, 10)):
                pygame.draw.circle(glow, (*color, opacity), (radius, radius), round(radius * scale))
            self._glows[key] = glow
        self.surface.blit(self._glows[key], (center[0] - radius, center[1] - radius))

    @staticmethod
    def _record(ui: UiState) -> str:
        return "—" if ui.database_error else str(ui.record)

    def _brand(self) -> None:
        x, y = self.config.margin, 27
        logo = pygame.Rect(x, y, 34, 34)
        pygame.draw.rect(self.surface, (24, 58, 55), logo, border_radius=10)
        points = [(x + 9, y + 11), (x + 23, y + 11), (x + 23, y + 23), (x + 11, y + 23)]
        pygame.draw.lines(self.surface, self.MINT, False, points, width=6)
        pygame.draw.circle(self.surface, self.MINT, points[0], 3)
        pygame.draw.circle(self.surface, self.MINT, points[-1], 3)
        pygame.draw.circle(self.surface, self.BACKGROUND, (x + 10, y + 22), 1)
        self._text("SNAKE", "subheading", self.TEXT, (x + 46, y - 1))
        self._text("2.0", "small", self.MINT, (x + 126, y + 8))
        self._text("ROBIN & SILVAN", "tiny", self.MUTED, (self.config.width - x, y + 12), align="right")

    def _button(
        self, identifier: str, label: str, ui: UiState, mouse: tuple[int, int],
        *, primary: bool = False, disabled: bool = False, icon: str = "",
    ) -> None:
        rect = self.buttons_for(ui)[identifier]
        selected = ui.selected == identifier and not disabled
        hovered = rect.collidepoint(mouse) and not disabled
        if disabled:
            fill, color = (30, 47, 61), (119, 146, 160)
        elif primary:
            fill = (139, 249, 204) if hovered else self.MINT
            color = (8, 38, 32)
        else:
            fill = (30, 48, 68) if hovered else (22, 37, 55)
            color = self.TEXT
        pygame.draw.rect(self.surface, fill, rect, border_radius=12)
        border = self.MINT if selected and not primary else self.BORDER
        if selected and primary:
            border = (213, 255, 236)
        pygame.draw.rect(self.surface, border, rect, width=2 if selected else 1, border_radius=12)
        if selected:
            pygame.draw.rect(self.surface, color if primary else self.MINT,
                             (rect.x + 8, rect.centery - 8, 3, 16), border_radius=2)
        rendered = self.fonts["button"].render(label, True, color)
        self.surface.blit(rendered, rendered.get_rect(center=rect.center))
        if icon:
            self._icon(icon, (rect.x + 30, rect.centery), color)

    def _icon(self, icon: str, center: tuple[int, int], color: tuple[int, int, int]) -> None:
        x, y = center
        if icon == "play":
            pygame.draw.polygon(self.surface, color, [(x - 5, y - 7), (x + 7, y), (x - 5, y + 7)])
        elif icon == "scores":
            pygame.draw.rect(self.surface, color, (x - 7, y - 8, 14, 11), width=2, border_radius=3)
            pygame.draw.line(self.surface, color, (x, y + 2), (x, y + 8), width=2)
            pygame.draw.line(self.surface, color, (x - 5, y + 8), (x + 5, y + 8), width=2)
        elif icon == "settings":
            pygame.draw.circle(self.surface, color, center, 8, width=2)
            pygame.draw.circle(self.surface, color, center, 2)
            for dx, dy in ((0, 11), (0, -11), (-11, 0), (11, 0)):
                pygame.draw.line(self.surface, color, (x + dx * 7 // 11, y + dy * 7 // 11), (x + dx, y + dy), width=2)

    def _main_menu(self, ui: UiState, mouse: tuple[int, int]) -> None:
        hero = pygame.Rect(self.config.margin, 112, self.config.width - 2 * self.config.margin, 244)
        self._panel(hero, color=(18, 35, 52))
        self._text("KLASSISCHE REGELN. NEUER FLOW.", "tiny", self.CYAN, (hero.x + 28, hero.y + 23))
        self._text("SNAKE", "hero", self.TEXT, (hero.x + 23, hero.y + 45))
        badge = pygame.Rect(hero.x + 256, hero.y + 92, 52, 27)
        pygame.draw.rect(self.surface, (28, 68, 63), badge, border_radius=8)
        self._text("2.0", "body", self.MINT, (badge.centerx, badge.y + 2), align="center")
        self._wrapped("Ein Apfel. Ein Punkt. Dein nächster Rekord.",
                      (hero.x + 28, hero.y + 151), 300, font="body", line_height=24)
        self._text("EINFACH STARTEN. IMMER BESSER WERDEN.", "tiny", self.MUTED,
                   (hero.x + 28, hero.y + 215))
        self._hero_snake(hero)
        self._text("TEMPO", "tiny", self.MUTED, (hero.x + 2, 375))
        self._text(ui.difficulty.label, "small", self.MINT, (hero.x + 56, 372))
        self._text(f"DEIN REKORD  {self._record(ui)}", "small", self.CYAN,
                   (hero.right - 2, 372), align="right")
        self._button("play", "Spielen", ui, mouse, primary=True, icon="play")
        self._button("scores", "Highscores", ui, mouse, icon="scores")
        self._button("settings", "Einstellungen", ui, mouse, icon="settings")
        self._button("quit", "Beenden", ui, mouse)

    def _hero_snake(self, hero: pygame.Rect) -> None:
        x = hero.right - 170
        y = hero.top + 104 + round(sin(self._time * 1.5) * 3)
        self._glow((x, y), self.MINT, 108)
        points = [(x - 55, y + 55), (x - 20, y + 55), (x + 15, y + 55),
                  (x + 15, y + 20), (x + 15, y - 15), (x + 50, y - 15)]
        pygame.draw.lines(self.surface, (43, 177, 145), False, points, width=28)
        for index, point in enumerate(points):
            rect = pygame.Rect(0, 0, 34, 34)
            rect.center = point
            color = self.MINT if index == len(points) - 1 else (51, 192, 153)
            pygame.draw.rect(self.surface, color, rect, border_radius=12)
            if index != len(points) - 1:
                pygame.draw.circle(self.surface, (89, 215, 175), (point[0] - 6, point[1] - 6), 2)
        hx, hy = points[-1]
        for offset in (-7, 7):
            pygame.draw.circle(self.surface, (235, 255, 245), (hx + 7, hy + offset), 5)
            pygame.draw.circle(self.surface, (9, 46, 38), (hx + 9, hy + offset), 2)
        self._apple((x + 75, y - 70), size=34)

    def _draw_game(self, game: Game, ui: UiState, alpha: float) -> None:
        if ui.database_error:
            self._text("SNAKE 2.0", "subheading", self.TEXT, (self.config.margin, 10))
        else:
            self._text("SNAKE", "subheading", self.TEXT, (self.config.margin, 25))
            self._text("2.0 / KLASSISCH", "tiny", self.MINT, (self.config.margin, 58))
        card_widths = (126, 126, 152)
        x = self.config.width - self.config.margin - sum(card_widths) - 20
        for label, value, color, width in (
            ("PUNKTE", str(game.score), self.MINT, card_widths[0]),
            ("REKORD", self._record(ui), self.CYAN, card_widths[1]),
            ("TEMPO", ui.difficulty.label, self.TEXT, card_widths[2]),
        ):
            rect = pygame.Rect(x, 20, width, 66)
            pygame.draw.rect(self.surface, self.PANEL, rect, border_radius=12)
            pygame.draw.rect(self.surface, self.BORDER, rect, width=1, border_radius=12)
            self._text(label, "tiny", self.MUTED, (x + 15, 29))
            self._text(value, "subheading", color, (x + 14, 45))
            x += width + 10
        self.surface.blit(self._board, self.board_rect)
        old_clip = self.surface.get_clip()
        self.surface.set_clip(self.board_rect.inflate(-2, -2))
        if game.apple is not None:
            self._apple(tuple(round(value) for value in self._cell_center(game.apple)), size=self.config.cell_size)
        self._snake(game, alpha)
        self.effects.draw(self.surface)
        self.surface.set_clip(old_clip)

    def _cell_center(self, cell: tuple[int, int]) -> tuple[float, float]:
        size = self.config.cell_size
        return (self.board_rect.x + (cell[0] + 0.5) * size,
                self.board_rect.y + (cell[1] + 0.5) * size)

    def _positions(self, game: Game, alpha: float) -> list[tuple[int, int]]:
        current = game.snake.segments
        if self._current_segments != current or not self._previous_segments:
            return [tuple(round(value) for value in self._cell_center(cell)) for cell in current]
        alpha = max(0.0, min(alpha, 1.0))
        positions = []
        for index, target in enumerate(current):
            # On growth the new tail stays at the old tail, rather than jumping.
            previous = self._previous_segments[min(index, len(self._previous_segments) - 1)]
            a, b = self._cell_center(previous), self._cell_center(target)
            positions.append((round(a[0] + (b[0] - a[0]) * alpha),
                              round(a[1] + (b[1] - a[1]) * alpha)))
        return positions

    def _snake(self, game: Game, alpha: float) -> None:
        positions = self._positions(game, alpha)
        if not positions:
            return
        size = self.config.cell_size
        self._glow(positions[0], self.MINT, size)
        if len(positions) > 1:
            pygame.draw.lines(self.surface, (38, 166, 137), False, positions, width=max(4, size - 10))
        for index in range(len(positions) - 1, -1, -1):
            fraction = index / max(1, len(positions) - 1)
            color = (round(59 - 17 * fraction), round(208 - 38 * fraction), round(160 - 20 * fraction))
            segment = pygame.Rect(0, 0, size - 5, size - 5)
            segment.center = positions[index]
            pygame.draw.rect(self.surface, self.MINT if index == 0 else color, segment, border_radius=8)
            if index > 0:
                pygame.draw.line(self.surface, (83, 215, 174),
                                 (segment.x + 7, segment.y + 4), (segment.right - 7, segment.y + 4), width=1)
        x, y = positions[0]
        dx, dy = game.snake.direction.vector
        forward, side = size * 0.21, size * 0.19
        for sign in (-1, 1):
            ex = round(x + dx * forward - dy * side * sign)
            ey = round(y + dy * forward + dx * side * sign)
            pygame.draw.circle(self.surface, (237, 255, 246), (ex, ey), max(3, size // 7))
            pygame.draw.circle(self.surface, (8, 44, 37), (ex + dx, ey + dy), max(2, size // 12))

    def _apple(self, center: tuple[int, int], *, size: int) -> None:
        x, y = center
        radius = max(5, round(size * 0.30))
        self._glow(center, self.CORAL, round(size * 0.9))
        pygame.draw.circle(self.surface, (157, 51, 79), (x, y + 3), radius)
        pygame.draw.circle(self.surface, self.CORAL, (x - 3, y + 1), radius - 1)
        pygame.draw.circle(self.surface, (248, 104, 125), (x + 3, y + 1), radius - 1)
        pygame.draw.ellipse(self.surface, (255, 205, 202), (x - 6, y - 4, 3, 6))
        pygame.draw.line(self.surface, (196, 147, 105), (x, y - radius + 2), (x + 1, y - radius - 4), width=2)
        pygame.draw.ellipse(self.surface, self.MINT, (x + 2, y - radius - 4, 8, 5))

    def _pause(self, game: Game, ui: UiState, mouse: tuple[int, int]) -> None:
        panel = pygame.Rect(self.config.width // 2 - 264, 154, 528, 394)
        self._panel(panel)
        center = panel.centerx
        self._text("SPIELPAUSE", "tiny", self.CYAN, (center, 181), align="center")
        self._text("Kurz durchatmen.", "title", self.TEXT, (center, 211), align="center")
        self._text(f"{game.score} Punkte   ·   Rekord {self._record(ui)}", "body", self.MUTED,
                   (center, 272), align="center")
        self._button("resume", "Fortsetzen", ui, mouse, primary=True, icon="play")
        self._button("restart", "Neu starten", ui, mouse)
        self._button("main", "Hauptmenü", ui, mouse)
        self._text("Deine Runde bleibt genau hier stehen.", "small", self.MUTED,
                   (center, 517), align="center")

    def _game_over(self, game: Game, ui: UiState, mouse: tuple[int, int]) -> None:
        panel = pygame.Rect(self.config.width // 2 - 280, 118, 560, 496)
        self._panel(panel)
        center, left = panel.centerx, panel.x + 32
        won = game.state is GameState.WON
        self._text("ALLE FELDER BELEGT" if won else "NEUE RUNDE. NEUE CHANCE.",
                   "tiny", self.MINT if won else self.CORAL, (center, 139), align="center")
        self._text("Perfekte Runde!" if won else "Game Over", "title", self.TEXT,
                   (center, 165), align="center")
        for x, label, value, color in ((left, "DEINE PUNKTE", str(game.score), self.MINT),
                                      (center + 8, "BESTLEISTUNG", self._record(ui), self.CYAN)):
            rect = pygame.Rect(x, 228, 240, 73)
            pygame.draw.rect(self.surface, (11, 23, 38), rect, border_radius=12)
            self._text(label, "tiny", self.MUTED, (x + 16, 238))
            self._text(value, "subheading", color, (x + 15, 258))
        self._text("DEIN NAME FÜR DIE BESTENLISTE", "tiny", self.MUTED, (left, 315))
        self._name_field(ui, mouse)
        self._button("save", "Gespeichert" if ui.score_saved else "Punktestand speichern",
                     ui, mouse, primary=not ui.score_saved, disabled=ui.score_saved)
        if ui.message:
            self._wrapped(ui.message, (left, 465), 496,
                          self.CORAL if ui.message_is_error else self.MINT,
                          line_height=18, max_lines=2)
        self._button("restart", "Neu starten", ui, mouse)
        self._button("main", "Hauptmenü", ui, mouse)
        self._wrapped(
            "Speichern ist freiwillig. Vor Neustart oder Hauptmenü speichern; sonst wird diese Runde verworfen.",
            (left, 575), 496, line_height=18, max_lines=2,
        )

    def _name_field(self, ui: UiState, mouse: tuple[int, int]) -> None:
        rect = self.buttons_for(ui)["name"]
        selected = ui.selected == "name" and not ui.score_saved
        border = self.MINT if selected else self.BORDER
        if rect.collidepoint(mouse) and not ui.score_saved and not selected:
            border = self.CYAN
        pygame.draw.rect(self.surface, (10, 22, 36), rect, border_radius=10)
        pygame.draw.rect(self.surface, border, rect, width=2 if selected else 1, border_radius=10)
        text = ui.player_name or "Dein Name"
        color = self.TEXT if ui.player_name and not ui.score_saved else self.MUTED
        rendered = self._text(text, "button", color, (rect.x + 18, rect.y + 12), max_width=rect.width - 48)
        if selected and int(self._time * 2) % 2 == 0:
            cursor = rect.x + 18 if not ui.player_name else min(rendered.right + 3, rect.right - 18)
            pygame.draw.line(self.surface, self.MINT, (cursor, rect.y + 13), (cursor, rect.bottom - 13), width=2)

    def _section_title(self, eyebrow: str, heading: str, description: str) -> None:
        left = self.config.margin
        self._text(eyebrow, "tiny", self.CYAN, (left + 1, 100))
        self._text(heading, "title", self.TEXT, (left - 2, 120))
        self._text(description, "body", self.MUTED, (left, 174))

    def _highscores(self, ui: UiState, mouse: tuple[int, int]) -> None:
        self._section_title("DIE BESTEN RUNDEN", "Dein Name. Dein Rekord.",
                            "Die zehn besten Ergebnisse auf diesem Gerät.")
        left, width = self.config.margin, self.config.width - 2 * self.config.margin
        table = pygame.Rect(left, 210, width, 320)
        self._panel(table)
        rank_x, name_x, score_x, date_x = left + 18, left + 80, table.right - 180, table.right - 18
        for label, x, align in (("PLATZ", rank_x, "left"), ("NAME", name_x, "left"),
                                ("PUNKTE", score_x, "right"), ("DATUM (UTC)", date_x, "right")):
            self._text(label, "tiny", self.MUTED, (x, table.top + 13), align=align)
        pygame.draw.line(self.surface, self.BORDER,
                         (left + 16, table.top + 39), (table.right - 16, table.top + 39))
        if not ui.high_scores:
            self._text("Die Liste wartet auf dich.", "subheading", self.TEXT,
                       (table.centerx, 332), align="center")
            self._text("Beende eine Runde und speichere deinen Namen.", "small", self.MUTED,
                       (table.centerx, 375), align="center")
        for index, score in enumerate(ui.high_scores[:10]):
            y = table.top + 44 + index * 26
            if index == 0:
                pygame.draw.rect(self.surface, (23, 53, 55),
                                 (left + 8, y - 1, width - 16, 26), border_radius=7)
            color = self.MINT if index == 0 else self.MUTED
            self._text(f"{index + 1:02d}", "small", color, (rank_x + 5, y + 2))
            self._text(score.name, "body", self.TEXT, (name_x, y - 1), max_width=score_x - name_x - 60)
            self._text(str(score.score), "button", self.MINT if index == 0 else self.TEXT,
                       (score_x, y - 2), align="right", max_width=66)
            self._text(self._date(score.created_at), "small", self.MUTED,
                       (date_x, y + 1), align="right")
        self._button("main", "Zurück zum Hauptmenü", ui, mouse)

    @staticmethod
    def _date(value: str) -> str:
        try:
            date = datetime.fromisoformat(value.replace("Z", "+00:00"))
            if date.tzinfo is not None:
                date = date.astimezone(timezone.utc)
            return date.strftime("%d.%m.%Y")
        except (ValueError, TypeError, AttributeError):
            return "—"

    def _settings(self, ui: UiState, mouse: tuple[int, int]) -> None:
        self._section_title("EINSTELLUNGEN", "Finde deinen Rhythmus.",
                            "Wähle das Tempo für deine nächste Runde.")
        descriptions = {
            Difficulty.EASY: "Mehr Zeit für den nächsten Zug.",
            Difficulty.NORMAL: "Der klassische Rhythmus.",
            Difficulty.HARD: "Wenig Zeit. Volle Konzentration.",
        }
        for identifier, difficulty in (("easy", Difficulty.EASY), ("normal", Difficulty.NORMAL),
                                       ("hard", Difficulty.HARD)):
            rect = self.buttons_for(ui)[identifier]
            active = ui.difficulty is difficulty
            focused = ui.selected == identifier
            hovered = rect.collidepoint(mouse)
            fill = (24, 48, 58) if active else (22, 37, 55)
            if hovered:
                fill = tuple(min(255, channel + 5) for channel in fill)
            pygame.draw.rect(self.surface, fill, rect, border_radius=14)
            pygame.draw.rect(self.surface, self.CYAN if focused else (self.MINT if active else self.BORDER),
                             rect, width=2 if focused or active else 1, border_radius=14)
            if focused:
                pygame.draw.rect(self.surface, self.CYAN, (rect.x + 8, rect.centery - 10, 3, 20), border_radius=2)
            self._text(difficulty.label, "subheading", self.MINT if active else self.TEXT,
                       (rect.x + 24, rect.y + 12))
            self._text(descriptions[difficulty], "small", self.MUTED,
                       (rect.x + 25, rect.y + 50))
            speed = f"{1 / difficulty.step_seconds:.1f}".replace(".", ",")
            self._text(f"{speed} Schritte / Sek.", "small", self.MUTED,
                       (rect.right - 61, rect.centery - 9), align="right")
            pygame.draw.circle(self.surface, self.MINT if active else self.BORDER,
                               (rect.right - 31, rect.centery), 10, width=2)
            if active:
                pygame.draw.circle(self.surface, self.MINT, (rect.right - 31, rect.centery), 5)
        self._text("Ton ist in dieser Version nicht enthalten.", "small", self.MUTED,
                   (self.config.margin + 2, 525))
        self._button("main", "Zurück zum Hauptmenü", ui, mouse)

    def _database_warning(self, ui: UiState) -> None:
        if ui.screen is Screen.PLAYING:
            # Keep the entire board visible even when storage is unavailable.
            rect = pygame.Rect(self.config.margin, 43, 235, 44)
            font, line_height, text_x = "tiny", 15, 10
        else:
            rect = pygame.Rect(self.config.margin, 618, self.config.width - 2 * self.config.margin, 48)
            font, line_height, text_x = "small", 18, 39
        pygame.draw.rect(self.surface, (48, 31, 43), rect, border_radius=9)
        pygame.draw.rect(self.surface, (107, 66, 77), rect, width=1, border_radius=9)
        if ui.screen is not Screen.PLAYING:
            self._text("!", "button", self.CORAL, (rect.x + 15, rect.y + 10))
        self._wrapped(ui.database_error, (rect.x + text_x, rect.y + 6),
                      rect.width - text_x - 12, (237, 185, 187), font=font,
                      line_height=line_height, max_lines=2)

    def _footer(self, ui: UiState) -> None:
        if ui.screen is Screen.PLAYING:
            text = "WASD / Pfeiltasten  Bewegen     ·     ESC / P  Pause"
        elif ui.screen is Screen.GAME_OVER and not ui.score_saved:
            text = "Name eingeben   ·   Tab  Weiter   ·   Enter  Bestätigen   ·   ESC  Menü"
        elif ui.screen is Screen.MAIN:
            text = "Pfeiltasten / Tab  Auswählen     ·     Enter  Bestätigen"
        elif ui.screen is Screen.PAUSE:
            text = "Pfeiltasten / Tab  Auswählen   ·   Enter  Bestätigen   ·   ESC / P  Weiter"
        else:
            text = "Pfeiltasten / Tab  Auswählen   ·   Enter  Bestätigen   ·   ESC  Zurück"
        self._text(text, "small", self.MUTED, (self.config.width // 2, self.config.height - 31), align="center")
