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
    NAVIGATE = auto()
    BACK = auto()
    TEXT = auto()
    BACKSPACE = auto()


@dataclass(frozen=True)
class Command:
    action: Action
    direction: Direction | None = None
    target: str | None = None
    text: str = ""
    offset: int = 0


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
        self, event: pygame.event.Event, buttons: dict[str, pygame.Rect], *, playing: bool = False,
        editing_name: bool = False,
    ) -> Command | None:
        if event.type == pygame.QUIT:
            return Command(Action.QUIT)
        if event.type == pygame.KEYDOWN:
            if getattr(event, "repeat", False):
                return None
            if playing and event.key in self.DIRECTIONS:
                return Command(Action.TURN, self.DIRECTIONS[event.key])
            if event.key == pygame.K_ESCAPE:
                return Command(Action.PAUSE if playing else Action.BACK)
            if event.key == pygame.K_p:
                return Command(Action.PAUSE)
            if not playing and event.key in (pygame.K_UP, pygame.K_DOWN, pygame.K_TAB):
                backwards = event.key == pygame.K_UP or (
                    event.key == pygame.K_TAB and getattr(event, "mod", 0) & pygame.KMOD_SHIFT
                )
                return Command(Action.NAVIGATE, offset=-1 if backwards else 1)
            if not playing and event.key == pygame.K_BACKSPACE and editing_name:
                return Command(Action.BACKSPACE)
            if not playing and (event.key == pygame.K_RETURN or (
                event.key == pygame.K_SPACE and not editing_name
            )):
                return Command(Action.ACTIVATE)
        if event.type == pygame.TEXTINPUT and editing_name:
            return Command(Action.TEXT, text=event.text)
        if (
            event.type == pygame.MOUSEBUTTONDOWN
            and event.button == 1
        ):
            for target, rectangle in buttons.items():
                if rectangle.collidepoint(event.pos):
                    return Command(Action.ACTIVATE, target=target)
        return None
