"""Translate Pygame input into small, display-independent commands."""

from dataclasses import dataclass
from enum import Enum, auto

import pygame

from snake_game.model import Direction


class Action(Enum):
    QUIT = auto()
    ACTIVATE = auto()
    PAUSE = auto()
    TURN = auto()


@dataclass(frozen=True)
class Command:
    action: Action
    direction: Direction | None = None


class InputHandler:
    DIRECTIONS = {
        pygame.K_UP: Direction.UP,
        pygame.K_w: Direction.UP,
        pygame.K_RIGHT: Direction.RIGHT,
        pygame.K_d: Direction.RIGHT,
        pygame.K_DOWN: Direction.DOWN,
        pygame.K_s: Direction.DOWN,
        pygame.K_LEFT: Direction.LEFT,
        pygame.K_a: Direction.LEFT,
    }

    def translate(
        self, event: pygame.event.Event, button_rect: pygame.Rect | None
    ) -> Command | None:
        if event.type == pygame.QUIT:
            return Command(Action.QUIT)
        if event.type == pygame.KEYDOWN:
            if getattr(event, "repeat", False):
                return None
            if event.key in self.DIRECTIONS:
                return Command(Action.TURN, self.DIRECTIONS[event.key])
            if event.key in (pygame.K_ESCAPE, pygame.K_p):
                return Command(Action.PAUSE)
            if event.key in (pygame.K_RETURN, pygame.K_SPACE):
                return Command(Action.ACTIVATE)
        if (
            event.type == pygame.MOUSEBUTTONDOWN
            and event.button == 1
            and button_rect is not None
            and button_rect.collidepoint(event.pos)
        ):
            return Command(Action.ACTIVATE)
        return None
