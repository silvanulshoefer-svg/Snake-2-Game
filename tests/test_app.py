"""Pygame-Integration mit simulierten Ereignissen und SDL-Dummy-Anzeige.

Diese Tests bedienen keine echte Tastatur und pruefen keine sichtbare Fenster-
darstellung. Sie pruefen Ereignisverarbeitung, Zeitsteuerung und Zeichenaufrufe.
"""

import os
import unittest
from unittest.mock import Mock, patch

os.environ.setdefault("SDL_VIDEODRIVER", "dummy")
os.environ.setdefault("SDL_AUDIODRIVER", "dummy")

import pygame

from snake_game.app import SnakeApp
from snake_game.controls import Action, Command, InputHandler
from snake_game.model import Direction, GameState, Snake


class InputHandlerTests(unittest.TestCase):
    def setUp(self):
        self.handler = InputHandler()
        self.button = pygame.Rect(100, 100, 120, 50)

    def key(self, key, **attributes):
        event = pygame.event.Event(pygame.KEYDOWN, key=key, **attributes)
        return self.handler.translate(event, self.button)

    def test_all_arrow_and_wasd_keys(self):
        cases = (
            (pygame.K_UP, Direction.UP), (pygame.K_w, Direction.UP),
            (pygame.K_RIGHT, Direction.RIGHT), (pygame.K_d, Direction.RIGHT),
            (pygame.K_DOWN, Direction.DOWN), (pygame.K_s, Direction.DOWN),
            (pygame.K_LEFT, Direction.LEFT), (pygame.K_a, Direction.LEFT),
        )
        for key, direction in cases:
            with self.subTest(key=key):
                self.assertEqual(self.key(key), Command(Action.TURN, direction))

    def test_escape_and_p_translate_to_pause(self):
        for key in (pygame.K_ESCAPE, pygame.K_p):
            with self.subTest(key=key):
                self.assertEqual(self.key(key), Command(Action.PAUSE))

    def test_return_and_space_translate_to_activate(self):
        for key in (pygame.K_RETURN, pygame.K_SPACE):
            with self.subTest(key=key):
                self.assertEqual(self.key(key), Command(Action.ACTIVATE))

    def test_only_left_click_inside_button_activates(self):
        event = pygame.event.Event(
            pygame.MOUSEBUTTONDOWN, button=1, pos=self.button.center
        )
        self.assertEqual(
            self.handler.translate(event, self.button), Command(Action.ACTIVATE)
        )
        for button, position, rectangle in (
            (1, (99, 100), self.button),
            (1, (220, 125), self.button),
            (2, self.button.center, self.button),
            (3, self.button.center, self.button),
            (1, self.button.center, None),
        ):
            with self.subTest(button=button, pos=position, rect=rectangle):
                event = pygame.event.Event(
                    pygame.MOUSEBUTTONDOWN, button=button, pos=position
                )
                self.assertIsNone(self.handler.translate(event, rectangle))

    def test_window_close_translates_to_quit(self):
        self.assertEqual(
            self.handler.translate(pygame.event.Event(pygame.QUIT), None),
            Command(Action.QUIT),
        )

    def test_unknown_events_and_repeated_keys_are_ignored(self):
        self.assertIsNone(self.key(pygame.K_q))
        for key in (pygame.K_UP, pygame.K_ESCAPE, pygame.K_p, pygame.K_RETURN):
            with self.subTest(repeated_key=key):
                self.assertIsNone(self.key(key, repeat=True))
        for event in (
            pygame.event.Event(pygame.KEYUP, key=pygame.K_UP),
            pygame.event.Event(pygame.MOUSEMOTION, pos=self.button.center),
            pygame.event.Event(pygame.WINDOWFOCUSLOST),
        ):
            with self.subTest(event=event):
                self.assertIsNone(self.handler.translate(event, self.button))


class SnakeAppTests(unittest.TestCase):
    def setUp(self):
        self.app = SnakeApp()
        pygame.event.clear()

    def tearDown(self):
        pygame.quit()

    def key(self, key, **attributes):
        self.app.handle_event(
            pygame.event.Event(pygame.KEYDOWN, key=key, **attributes)
        )

    def click_action_button(self):
        self.app.view.draw(self.app.game, (0, 0))
        button = self.app.view.button_rect
        self.assertIsNotNone(button)
        self.app.handle_event(
            pygame.event.Event(
                pygame.MOUSEBUTTONDOWN, button=1, pos=button.center
            )
        )

    def start_round(self):
        self.key(pygame.K_RETURN)
        self.app.game.apple = (0, 0)

    def test_menu_does_not_move_and_play_click_starts(self):
        segments = self.app.game.snake.segments.copy()
        self.app.update(10.0)
        self.key(pygame.K_UP)
        self.assertEqual(self.app.game.state, GameState.MENU)
        self.assertEqual(self.app.game.snake.segments, segments)
        self.assertEqual(self.app._elapsed, 0.0)
        self.click_action_button()
        self.assertEqual(self.app.game.state, GameState.RUNNING)

    def test_fixed_step_moves_after_119_plus_one_millisecond(self):
        self.start_round()
        x, y = self.app.game.snake.head
        self.app.update(0.119)
        self.assertEqual(self.app.game.snake.head, (x, y))
        self.app.update(0.001)
        self.assertEqual(self.app.game.snake.head, (x + 1, y))
        self.app.update(0.119)
        self.assertEqual(self.app.game.snake.head, (x + 1, y))
        self.app.update(0.001)
        self.assertEqual(self.app.game.snake.head, (x + 2, y))

    def test_simulated_key_changes_movement_direction(self):
        self.start_round()
        x, y = self.app.game.snake.head
        self.key(pygame.K_w)
        self.app.update(0.12)
        self.assertEqual(self.app.game.snake.head, (x, y - 1))
        self.key(pygame.K_a)
        self.app.update(0.12)
        self.assertEqual(self.app.game.snake.head, (x - 1, y - 1))

    def test_escape_and_p_pause_and_resume_without_time_jump(self):
        self.start_round()
        for pause_key, resume_key in (
            (pygame.K_ESCAPE, pygame.K_p),
            (pygame.K_p, pygame.K_ESCAPE),
        ):
            with self.subTest(pause=pause_key, resume=resume_key):
                self.app.update(0.119)
                segments = self.app.game.snake.segments.copy()
                self.key(pause_key)
                self.assertEqual(self.app.game.state, GameState.PAUSED)
                self.app.update(10.0)
                self.key(pygame.K_UP)
                self.assertEqual(self.app.game.snake.segments, segments)
                self.key(resume_key)
                self.assertEqual(self.app.game.state, GameState.RUNNING)
                self.app.update(0.001)
                self.assertEqual(self.app.game.snake.segments, segments)
                self.app.update(0.119)
                x, y = segments[0]
                self.assertEqual(self.app.game.snake.head, (x + 1, y))

    def test_pause_button_click_resumes_round(self):
        self.start_round()
        self.key(pygame.K_p)
        segments = self.app.game.snake.segments.copy()
        self.click_action_button()
        self.assertEqual(self.app.game.state, GameState.RUNNING)
        self.assertEqual(self.app.game.snake.segments, segments)
        self.assertEqual(self.app._elapsed, 0.0)

    def test_restart_click_and_return_reset_round_and_timer(self):
        for action in ("click", "return"):
            with self.subTest(action=action):
                self.app.game.start()
                self.app.game.snake = Snake(
                    [(4, 4), (4, 5), (4, 6), (4, 7)], Direction.UP
                )
                self.app.game.turn(Direction.LEFT)
                self.app.game.score = 9
                self.app.game.state = GameState.GAME_OVER
                self.app._elapsed = 0.119
                if action == "click":
                    self.click_action_button()
                else:
                    self.key(pygame.K_RETURN)
                self.assertEqual(self.app.game.state, GameState.RUNNING)
                self.assertEqual(self.app.game.score, 0)
                self.assertEqual(len(self.app.game.snake.segments), 3)
                self.assertEqual(self.app.game.snake.direction, Direction.RIGHT)
                self.assertNotIn(
                    self.app.game.apple, self.app.game.snake.segments
                )
                self.assertEqual(self.app._elapsed, 0.0)
                self.app.game.apple = (0, 0)
                x, y = self.app.game.snake.head
                self.app.update(0.001)
                self.assertEqual(self.app.game.snake.head, (x, y))
                self.app.update(0.119)
                self.assertEqual(self.app.game.snake.head, (x + 1, y))

    def test_collision_finishes_round_and_draws_restart_button(self):
        self.start_round()
        last_column = self.app.config.columns - 1
        self.app.game.snake = Snake(
            [(last_column, 4), (last_column - 1, 4), (last_column - 2, 4)],
            Direction.RIGHT,
        )
        self.app.update(0.12)
        self.assertEqual(self.app.game.state, GameState.GAME_OVER)
        segments = self.app.game.snake.segments.copy()
        self.app.update(1.0)
        self.assertEqual(self.app.game.snake.segments, segments)
        self.app.view.draw(self.app.game, (0, 0))
        self.assertIsNotNone(self.app.view.button_rect)

    def test_focus_loss_pauses_but_never_automatically_resumes(self):
        self.start_round()
        self.app.update(0.119)
        event = pygame.event.Event(pygame.WINDOWFOCUSLOST)
        self.app.handle_event(event)
        self.assertEqual(self.app.game.state, GameState.PAUSED)
        self.assertEqual(self.app._elapsed, 0.0)
        self.app.handle_event(event)
        self.app.handle_event(pygame.event.Event(pygame.WINDOWFOCUSGAINED))
        self.assertEqual(self.app.game.state, GameState.PAUSED)
        self.key(pygame.K_p)
        self.assertEqual(self.app.game.state, GameState.RUNNING)

    def test_quit_event_stops_application(self):
        self.app.handle_event(pygame.event.Event(pygame.QUIT))
        self.assertFalse(self.app.running)

    def test_draw_all_states_and_clear_inactive_buttons(self):
        for state in GameState:
            with self.subTest(state=state):
                self.app.game.state = state
                self.app.game.score = 12
                self.app.view.draw(self.app.game, (0, 0))
                if state is GameState.RUNNING:
                    self.assertIsNone(self.app.view.button_rect)
                else:
                    button = self.app.view.button_rect
                    self.assertIsNotNone(button)
                    self.assertTrue(self.app.surface.get_rect().contains(button))
                    self.app.view.draw(self.app.game, button.center)

    def test_real_run_loop_handles_posted_quit_and_shuts_down_pygame(self):
        pygame.event.post(pygame.event.Event(pygame.QUIT))
        self.app.run()
        self.assertFalse(self.app.running)
        self.assertFalse(pygame.display.get_init())
        self.assertFalse(pygame.font.get_init())

    def run_with_delayed_activation(self, key):
        """Simulate a slow frame before activation, then close next frame."""
        segments = self.app.game.snake.segments.copy()
        self.app.clock = Mock()
        self.app.clock.tick.side_effect = [1000, 16]
        activate = pygame.event.Event(pygame.KEYDOWN, key=key)
        quit_event = pygame.event.Event(pygame.QUIT)
        with patch(
            "snake_game.app.pygame.event.get",
            side_effect=[[activate], [quit_event]],
        ):
            self.app.run()
        self.assertEqual(self.app.clock.tick.call_count, 2)
        self.assertEqual(self.app.game.state, GameState.RUNNING)
        self.assertEqual(self.app.game.snake.segments, segments)
        self.assertEqual(self.app._elapsed, 0.0)

    def test_run_loop_does_not_apply_menu_time_to_first_move(self):
        self.assertEqual(self.app.game.state, GameState.MENU)
        self.run_with_delayed_activation(pygame.K_RETURN)

    def test_run_loop_does_not_apply_paused_time_after_resume(self):
        self.start_round()
        self.key(pygame.K_p)
        self.assertEqual(self.app.game.state, GameState.PAUSED)
        self.run_with_delayed_activation(pygame.K_p)


if __name__ == "__main__":
    unittest.main()
