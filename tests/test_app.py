"""Snake 2.0 tests with simulated events, a dummy display and temporary SQLite.

These checks do not use a real keyboard or verify a visible window.
"""

from contextlib import closing
import os
from pathlib import Path
import sqlite3
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import Mock, patch

os.environ.setdefault("SDL_VIDEODRIVER", "dummy")
os.environ.setdefault("SDL_AUDIODRIVER", "dummy")

import pygame

from snake_game.app import SnakeApp
from snake_game.controls import Action, Command, InputHandler
from snake_game.menus import Screen
from snake_game.model import Direction, GameState, Snake
from snake_game.scores import ScoreStore, ScoreStoreError
from snake_game.settings import Difficulty


class InputHandlerTests(unittest.TestCase):
    def setUp(self):
        self.handler = InputHandler()
        self.button = pygame.Rect(100, 100, 120, 50)
        self.buttons = {"play": self.button}

    def key(self, key, *, playing=False, editing_name=False, **attributes):
        return self.handler.translate(
            pygame.event.Event(pygame.KEYDOWN, key=key, **attributes),
            self.buttons, playing=playing, editing_name=editing_name,
        )

    def test_all_arrow_and_wasd_keys_while_playing(self):
        for key, direction in (
            (pygame.K_UP, Direction.UP), (pygame.K_w, Direction.UP),
            (pygame.K_RIGHT, Direction.RIGHT), (pygame.K_d, Direction.RIGHT),
            (pygame.K_DOWN, Direction.DOWN), (pygame.K_s, Direction.DOWN),
            (pygame.K_LEFT, Direction.LEFT), (pygame.K_a, Direction.LEFT),
        ):
            with self.subTest(key=key):
                self.assertEqual(
                    self.key(key, playing=True), Command(Action.TURN, direction)
                )

    def test_menu_navigation_uses_up_down_tab_and_shift_tab(self):
        for key, attributes, offset in (
            (pygame.K_UP, {}, -1), (pygame.K_DOWN, {}, 1),
            (pygame.K_TAB, {}, 1), (pygame.K_TAB, {"mod": pygame.KMOD_SHIFT}, -1),
        ):
            with self.subTest(key=key, attributes=attributes):
                self.assertEqual(
                    self.key(key, **attributes), Command(Action.NAVIGATE, offset=offset)
                )

    def test_escape_and_p_pause_play_and_escape_goes_back_in_menus(self):
        for key in (pygame.K_ESCAPE, pygame.K_p):
            self.assertEqual(self.key(key, playing=True), Command(Action.PAUSE))
        self.assertEqual(self.key(pygame.K_ESCAPE), Command(Action.BACK))
        self.assertEqual(self.key(pygame.K_p), Command(Action.PAUSE))

    def test_return_and_space_activate_except_space_in_name_field(self):
        for key in (pygame.K_RETURN, pygame.K_SPACE):
            self.assertEqual(self.key(key), Command(Action.ACTIVATE))
            self.assertIsNone(self.key(key, playing=True))
        self.assertEqual(
            self.key(pygame.K_RETURN, editing_name=True), Command(Action.ACTIVATE)
        )
        self.assertIsNone(self.key(pygame.K_SPACE, editing_name=True))

    def test_text_input_and_backspace_only_when_editing_name(self):
        event = pygame.event.Event(pygame.TEXTINPUT, text="René 雪")
        self.assertEqual(
            self.handler.translate(event, self.buttons, editing_name=True),
            Command(Action.TEXT, text="René 雪"),
        )
        self.assertIsNone(self.handler.translate(event, self.buttons))
        self.assertEqual(
            self.key(pygame.K_BACKSPACE, editing_name=True), Command(Action.BACKSPACE)
        )
        self.assertIsNone(self.key(pygame.K_BACKSPACE))

    def test_only_left_click_inside_current_button_activates_target(self):
        event = pygame.event.Event(
            pygame.MOUSEBUTTONDOWN, button=1, pos=self.button.center
        )
        self.assertEqual(
            self.handler.translate(event, self.buttons),
            Command(Action.ACTIVATE, target="play"),
        )
        for button, position, buttons in (
            (1, (99, 100), self.buttons), (1, (220, 125), self.buttons),
            (2, self.button.center, self.buttons),
            (3, self.button.center, self.buttons), (1, self.button.center, {}),
        ):
            with self.subTest(button=button, position=position):
                event = pygame.event.Event(
                    pygame.MOUSEBUTTONDOWN, button=button, pos=position
                )
                self.assertIsNone(self.handler.translate(event, buttons))

    def test_window_close_translates_to_quit(self):
        self.assertEqual(
            self.handler.translate(pygame.event.Event(pygame.QUIT), {}),
            Command(Action.QUIT),
        )

    def test_unknown_events_and_repeated_keys_are_ignored(self):
        self.assertIsNone(self.key(pygame.K_q))
        for key in (pygame.K_UP, pygame.K_ESCAPE, pygame.K_p, pygame.K_RETURN):
            with self.subTest(repeated_key=key):
                self.assertIsNone(self.key(key, repeat=True, playing=True))
        for event in (
            pygame.event.Event(pygame.KEYUP, key=pygame.K_UP),
            pygame.event.Event(pygame.MOUSEMOTION, pos=self.button.center),
            pygame.event.Event(pygame.WINDOWFOCUSLOST),
        ):
            self.assertIsNone(self.handler.translate(event, self.buttons))


class SnakeAppTests(unittest.TestCase):
    def setUp(self):
        self.directory = TemporaryDirectory()
        self.addCleanup(self.directory.cleanup)
        self.path = Path(self.directory.name) / "data" / "highscores.sqlite3"
        self.app = SnakeApp(database_path=self.path)
        pygame.event.clear()

    def tearDown(self):
        pygame.quit()

    def key(self, key, **attributes):
        self.app.handle_event(
            pygame.event.Event(pygame.KEYDOWN, key=key, **attributes)
        )

    def text(self, value):
        self.app.handle_event(pygame.event.Event(pygame.TEXTINPUT, text=value))

    def click(self, target):
        buttons = self.app.view.buttons_for(self.app.ui)
        self.assertIn(target, buttons)
        self.app.handle_event(
            pygame.event.Event(
                pygame.MOUSEBUTTONDOWN, button=1, pos=buttons[target].center
            )
        )

    def start_round(self):
        self.assertEqual(self.app.ui.screen, Screen.MAIN)
        self.key(pygame.K_RETURN)
        self.app.game.apple = (0, 0)

    def finish_round(self, score=7):
        if self.app.ui.screen is Screen.MAIN:
            self.start_round()
        self.assertEqual(self.app.ui.screen, Screen.PLAYING)
        last = self.app.config.columns - 1
        self.app.game.snake = Snake(
            [(last, 4), (last - 1, 4), (last - 2, 4)], Direction.RIGHT
        )
        self.app.game.score = score
        self.app.update(self.app.step_seconds)
        self.assertEqual(self.app.game.state, GameState.GAME_OVER)
        self.assertEqual(self.app.ui.screen, Screen.GAME_OVER)
        self.assertEqual(self.app.ui.selected, "name")

    def draw(self, alpha=1.0):
        self.app.view.draw(
            self.app.game, self.app.ui, (0, 0), alpha, 1 / 60
        )

    def reopen_app(self):
        pygame.quit()
        self.app = SnakeApp(database_path=self.path)
        pygame.event.clear()

    def test_menu_does_not_move_and_first_frame_play_click_starts(self):
        segments = self.app.game.snake.segments.copy()
        self.app.update(10.0)
        self.key(pygame.K_w)
        self.assertEqual(self.app.ui.screen, Screen.MAIN)
        self.assertEqual(self.app.game.snake.segments, segments)
        self.assertEqual(self.app._elapsed, 0.0)
        self.click("play")
        self.assertEqual(self.app.ui.screen, Screen.PLAYING)
        self.assertEqual(self.app.game.state, GameState.RUNNING)

    def test_main_settings_highscores_pause_and_quit_keyboard_paths(self):
        self.assertEqual(self.app.ui.selected, "play")
        self.key(pygame.K_UP)
        self.assertEqual(self.app.ui.selected, "quit")
        self.key(pygame.K_TAB, mod=pygame.KMOD_SHIFT)
        self.assertEqual(self.app.ui.selected, "settings")
        self.key(pygame.K_RETURN)
        self.assertEqual(self.app.ui.screen, Screen.SETTINGS)
        self.assertEqual(self.app.ui.selected, "normal")
        self.key(pygame.K_UP)
        self.key(pygame.K_RETURN)
        self.assertEqual(self.app.ui.difficulty, Difficulty.EASY)
        self.key(pygame.K_DOWN)
        self.key(pygame.K_DOWN)
        self.key(pygame.K_RETURN)
        self.assertEqual(self.app.ui.difficulty, Difficulty.HARD)
        self.key(pygame.K_TAB)
        self.key(pygame.K_RETURN)
        self.assertEqual(self.app.ui.screen, Screen.MAIN)
        self.key(pygame.K_DOWN)
        self.key(pygame.K_RETURN)
        self.assertEqual(self.app.ui.screen, Screen.HIGHSCORES)
        self.key(pygame.K_ESCAPE)
        self.assertEqual(self.app.ui.screen, Screen.MAIN)
        self.key(pygame.K_RETURN)
        self.key(pygame.K_p)
        self.assertEqual(self.app.ui.screen, Screen.PAUSE)
        self.key(pygame.K_DOWN)
        self.assertEqual(self.app.ui.selected, "restart")
        self.key(pygame.K_RETURN)
        self.assertEqual(self.app.ui.screen, Screen.PLAYING)
        self.key(pygame.K_ESCAPE)
        self.key(pygame.K_TAB)
        self.key(pygame.K_TAB)
        self.assertEqual(self.app.ui.selected, "main")
        self.key(pygame.K_RETURN)
        self.assertEqual(self.app.ui.screen, Screen.MAIN)
        self.key(pygame.K_TAB, mod=pygame.KMOD_SHIFT)
        self.key(pygame.K_RETURN)
        self.assertFalse(self.app.running)

    def test_all_mouse_menu_paths(self):
        self.click("settings")
        self.assertEqual(self.app.ui.screen, Screen.SETTINGS)
        for target, expected in (
            ("easy", Difficulty.EASY), ("normal", Difficulty.NORMAL),
            ("hard", Difficulty.HARD),
        ):
            self.click(target)
            self.assertEqual(self.app.ui.difficulty, expected)
        self.click("main")
        self.click("scores")
        self.assertEqual(self.app.ui.screen, Screen.HIGHSCORES)
        self.click("main")
        self.click("play")
        self.key(pygame.K_p)
        self.click("resume")
        self.assertEqual(self.app.ui.screen, Screen.PLAYING)
        self.key(pygame.K_p)
        self.click("restart")
        self.assertEqual(self.app.ui.screen, Screen.PLAYING)
        self.key(pygame.K_p)
        self.click("main")
        self.click("quit")
        self.assertFalse(self.app.running)

    def test_escape_returns_from_settings_highscores_and_game_over(self):
        for menu in ("settings", "scores"):
            self.click(menu)
            self.key(pygame.K_ESCAPE)
            self.assertEqual(self.app.ui.screen, Screen.MAIN)
        self.finish_round()
        self.key(pygame.K_ESCAPE)
        self.assertEqual(self.app.ui.screen, Screen.MAIN)
        self.assertEqual(self.app.store.top(), [])

    def test_normal_fixed_step_moves_after_119_plus_one_millisecond(self):
        self.start_round()
        x, y = self.app.game.snake.head
        for expected_x in (x, x + 1):
            self.app.update(0.119)
            self.assertEqual(self.app.game.snake.head, (expected_x, y))
            self.app.update(0.001)
            self.assertEqual(self.app.game.snake.head, (expected_x + 1, y))

    def test_difficulty_choices_change_actual_movement_threshold(self):
        for target, threshold in (("easy", 0.18), ("normal", 0.12), ("hard", 0.075)):
            with self.subTest(difficulty=target):
                self.click("settings")
                self.click(target)
                self.assertEqual(self.app.step_seconds, threshold)
                self.click("main")
                self.start_round()
                x, y = self.app.game.snake.head
                self.app.update(threshold - 0.001)
                self.assertEqual(self.app.game.snake.head, (x, y))
                self.app.update(0.001)
                self.assertEqual(self.app.game.snake.head, (x + 1, y))
                self.key(pygame.K_p)
                self.click("main")

    def test_input_rejects_reverse_and_multiple_turns_in_one_step(self):
        self.start_round()
        x, y = self.app.game.snake.head
        self.key(pygame.K_LEFT)
        self.key(pygame.K_w)
        self.key(pygame.K_a)
        self.app.update(0.12)
        self.assertEqual(self.app.game.snake.head, (x, y - 1))
        self.key(pygame.K_a)
        self.app.update(0.12)
        self.assertEqual(self.app.game.snake.head, (x - 1, y - 1))

    def test_escape_and_p_pause_and_resume_without_time_jump(self):
        self.start_round()
        for pause_key, resume_key in (
            (pygame.K_ESCAPE, pygame.K_p), (pygame.K_p, pygame.K_ESCAPE)
        ):
            with self.subTest(pause=pause_key, resume=resume_key):
                self.app.update(0.119)
                segments = self.app.game.snake.segments.copy()
                self.key(pause_key)
                self.assertEqual(self.app.ui.screen, Screen.PAUSE)
                self.assertEqual(self.app.game.state, GameState.PAUSED)
                self.app.update(10.0)
                self.key(pygame.K_w)
                self.assertEqual(self.app.game.snake.segments, segments)
                self.key(resume_key)
                self.assertEqual(self.app.ui.screen, Screen.PLAYING)
                self.app.update(0.001)
                self.assertEqual(self.app.game.snake.segments, segments)
                self.app.update(0.119)
                x, y = segments[0]
                self.assertEqual(self.app.game.snake.head, (x + 1, y))

    def test_pause_resume_click_does_not_change_body_or_score(self):
        self.start_round()
        self.app.game.score = 4
        self.key(pygame.K_p)
        segments = self.app.game.snake.segments.copy()
        self.click("resume")
        self.assertEqual(self.app.ui.screen, Screen.PLAYING)
        self.assertEqual(self.app.game.snake.segments, segments)
        self.assertEqual(self.app.game.score, 4)
        self.assertEqual(self.app._elapsed, 0.0)

    def test_resume_does_not_replay_previous_visual_movement(self):
        self.start_round()
        x, y = self.app.game.snake.head
        self.app.game.apple = (x + 1, y)
        self.app.update(self.app.step_seconds)
        self.assertEqual(self.app.game.score, 1)
        self.assertNotEqual(
            self.app.view._positions(self.app.game, 0.0),
            self.app.view._positions(self.app.game, 1.0),
        )
        self.key(pygame.K_p)
        paused_positions = self.app.view._positions(self.app.game, 1.0)
        segments = self.app.game.snake.segments.copy()
        score = self.app.game.score
        self.key(pygame.K_p)
        self.assertEqual(self.app.ui.screen, Screen.PLAYING)
        self.assertEqual(self.app._elapsed, 0.0)
        self.assertEqual(
            self.app.view._positions(self.app.game, 0.0), paused_positions
        )
        self.assertEqual(self.app.game.snake.segments, segments)
        self.assertEqual(self.app.game.score, score)

    def test_collision_stops_movement_and_offers_name_save_and_restart(self):
        self.finish_round()
        segments = self.app.game.snake.segments.copy()
        self.app.update(1.0)
        self.assertEqual(self.app.game.snake.segments, segments)
        self.assertEqual(
            set(self.app.view.buttons_for(self.app.ui)),
            {"name", "save", "restart", "main"},
        )

    def test_restart_click_and_keyboard_reset_round_direction_and_timer(self):
        for action in ("click", "return"):
            with self.subTest(action=action):
                self.finish_round(score=9)
                self.app._elapsed = 0.119
                if action == "click":
                    self.click("restart")
                else:
                    self.key(pygame.K_TAB)
                    self.key(pygame.K_TAB)
                    self.assertEqual(self.app.ui.selected, "restart")
                    self.key(pygame.K_RETURN)
                self.assertEqual(self.app.ui.screen, Screen.PLAYING)
                self.assertEqual(self.app.game.score, 0)
                self.assertEqual(len(self.app.game.snake.segments), 3)
                self.assertEqual(self.app.game.snake.direction, Direction.RIGHT)
                self.assertEqual(self.app._elapsed, 0.0)
                self.app.game.apple = (0, 0)
                x, y = self.app.game.snake.head
                self.app.update(0.001)
                self.assertEqual(self.app.game.snake.head, (x, y))
                self.app.update(0.119)
                self.assertEqual(self.app.game.snake.head, (x + 1, y))

    def test_focus_loss_pauses_but_never_automatically_resumes(self):
        self.start_round()
        self.app.update(0.119)
        event = pygame.event.Event(pygame.WINDOWFOCUSLOST)
        self.app.handle_event(event)
        self.assertEqual(self.app.ui.screen, Screen.PAUSE)
        self.assertEqual(self.app._elapsed, 0.0)
        self.app.handle_event(event)
        self.app.handle_event(pygame.event.Event(pygame.WINDOWFOCUSGAINED))
        self.assertEqual(self.app.ui.screen, Screen.PAUSE)
        self.key(pygame.K_p)
        self.assertEqual(self.app.ui.screen, Screen.PLAYING)

    def test_game_over_text_p_wasd_and_space_do_not_control_snake(self):
        self.finish_round()
        segments = self.app.game.snake.segments.copy()
        for key, text in (
            (pygame.K_p, "P"), (pygame.K_SPACE, " "), (pygame.K_w, "w"),
            (pygame.K_a, "a"), (pygame.K_s, "s"), (pygame.K_d, "d"),
        ):
            self.key(key)
            self.text(text)
        self.assertEqual(self.app.ui.player_name, "P wasd")
        self.assertEqual(self.app.ui.screen, Screen.GAME_OVER)
        self.assertEqual(self.app.game.state, GameState.GAME_OVER)
        self.assertEqual(self.app.game.snake.segments, segments)
        self.assertEqual(self.app.game.snake.direction, Direction.RIGHT)
        self.assertEqual(self.app.store.top(), [])

    def test_unicode_name_backspace_and_mouse_focus(self):
        self.finish_round()
        self.key(pygame.K_TAB)
        self.assertEqual(self.app.ui.selected, "save")
        self.text("Ignored")
        self.assertEqual(self.app.ui.player_name, "")
        self.click("name")
        self.text("René_雪")
        self.key(pygame.K_BACKSPACE)
        self.text("-9")
        self.assertEqual(self.app.ui.player_name, "René_-9")
        self.click("save")
        self.assertTrue(self.app.ui.score_saved)
        self.assertEqual(self.app.store.top()[0].name, "René_-9")

    def test_invalid_text_and_overlong_name_are_rejected(self):
        self.finish_round()
        self.text("Robin")
        for invalid in ("'", "\n", "🐍", "Silvan;SQL"):
            with self.subTest(invalid=invalid):
                self.text(invalid)
                self.assertEqual(self.app.ui.player_name, "Robin")
                self.assertTrue(self.app.ui.message_is_error)
        for _ in range(5):
            self.key(pygame.K_BACKSPACE)
        self.text("A" * 16)
        self.text("B")
        self.assertEqual(self.app.ui.player_name, "A" * 16)
        self.assertTrue(self.app.ui.message_is_error)
        self.key(pygame.K_BACKSPACE)
        self.assertEqual(len(self.app.ui.player_name), 15)
        self.text("Z")
        self.assertEqual(self.app.ui.player_name, "A" * 15 + "Z")

    def test_empty_and_space_only_names_do_not_save(self):
        self.finish_round()
        for name in ("", "   "):
            self.text(name)
            self.key(pygame.K_RETURN)
            self.assertFalse(self.app.ui.score_saved)
            self.assertTrue(self.app.ui.message_is_error)
            self.assertEqual(self.app.ui.screen, Screen.GAME_OVER)
            self.assertEqual(self.app.store.top(), [])

    def test_enter_in_name_saves_real_database_once_then_can_restart(self):
        self.finish_round(score=13)
        self.text("  Robin  ")
        self.key(pygame.K_RETURN)
        self.assertTrue(self.app.ui.score_saved)
        self.assertFalse(self.app.ui.message_is_error)
        self.assertEqual(self.app.ui.player_name, "Robin")
        self.assertEqual(self.app.ui.selected, "restart")
        self.assertNotIn("save", self.app.ui.items)
        self.assertEqual(self.app.ui.record, 13)
        rows = ScoreStore(self.path).top()
        self.assertEqual([(row.name, row.score) for row in rows], [("Robin", 13)])
        self.app.handle_command(Command(Action.ACTIVATE, target="save"))
        self.key(pygame.K_RETURN)
        self.assertEqual(self.app.ui.screen, Screen.PLAYING)
        self.assertEqual(self.app.game.score, 0)
        self.assertEqual(len(ScoreStore(self.path).top()), 1)

    def test_saved_result_can_return_to_main_and_highscore_screen(self):
        self.finish_round(score=11)
        self.text("Silvan")
        self.key(pygame.K_RETURN)
        self.key(pygame.K_DOWN)
        self.assertEqual(self.app.ui.selected, "main")
        self.key(pygame.K_RETURN)
        self.assertEqual(self.app.ui.screen, Screen.MAIN)
        self.click("scores")
        self.assertEqual(self.app.ui.screen, Screen.HIGHSCORES)
        self.assertEqual(self.app.ui.high_scores[0].name, "Silvan")
        self.assertEqual(self.app.ui.high_scores[0].score, 11)
        self.draw()

    def test_result_can_be_skipped_by_restart_or_main(self):
        self.finish_round(score=9)
        self.click("restart")
        self.assertEqual(self.app.ui.screen, Screen.PLAYING)
        self.assertEqual(self.app.store.top(), [])
        self.finish_round(score=4)
        self.click("main")
        self.assertEqual(self.app.ui.screen, Screen.MAIN)
        self.assertEqual(self.app.store.top(), [])

    def test_record_and_highscores_load_from_real_database_after_app_restart(self):
        self.app.store.save("Robin", 5)
        self.app.store.save("Silvan", 17)
        self.reopen_app()
        self.assertEqual(self.app.ui.record, 17)
        self.click("scores")
        self.assertEqual(
            [(row.name, row.score) for row in self.app.ui.high_scores],
            [("Silvan", 17), ("Robin", 5)],
        )
        self.draw()

    def test_database_init_error_does_not_prevent_playing(self):
        blocker = Path(self.directory.name) / "blocked"
        blocker.write_text("existing file", encoding="utf-8")
        pygame.quit()
        self.app = SnakeApp(database_path=blocker / "scores.sqlite3")
        self.assertTrue(self.app.ui.database_error)
        self.draw()
        self.click("play")
        self.app.update(0.12)
        self.assertEqual(self.app.ui.screen, Screen.PLAYING)

    def test_corrupt_database_is_reported_without_reset_or_crash(self):
        original = b"Not a SQLite database"
        self.path.write_bytes(original)
        self.reopen_app()
        self.assertTrue(self.app.ui.database_error)
        self.click("scores")
        self.draw()
        self.assertEqual(self.path.read_bytes(), original)
        self.click("main")
        self.click("play")
        self.assertEqual(self.app.ui.screen, Screen.PLAYING)

    def test_database_read_error_is_visible_and_retry_recovers(self):
        self.app.store.save("Robin", 6)
        with patch.object(self.app.store, "top", side_effect=ScoreStoreError("read")):
            self.click("scores")
            self.assertEqual(self.app.ui.screen, Screen.HIGHSCORES)
            self.assertTrue(self.app.ui.database_error)
            self.assertEqual(self.app.ui.high_scores, [])
            self.draw()
        self.click("main")
        self.click("scores")
        self.assertFalse(self.app.ui.database_error)
        self.assertEqual(self.app.ui.high_scores[0].score, 6)

    def test_temporary_write_lock_shows_error_and_save_retry_persists_once(self):
        self.finish_round(score=8)
        self.text("Silvan")
        with closing(sqlite3.connect(self.path, isolation_level=None)) as connection:
            connection.execute("BEGIN EXCLUSIVE")
            try:
                self.key(pygame.K_RETURN)
                self.assertFalse(self.app.ui.score_saved)
                self.assertTrue(self.app.ui.message_is_error)
                self.assertEqual(self.app.ui.selected, "name")
                self.draw()
            finally:
                connection.rollback()
        self.key(pygame.K_RETURN)
        self.assertTrue(self.app.ui.score_saved)
        self.assertFalse(self.app.ui.message_is_error)
        self.assertFalse(self.app.ui.database_error)
        self.assertEqual(
            [(row.name, row.score) for row in ScoreStore(self.path).top()],
            [("Silvan", 8)],
        )

    def test_draw_all_screens_and_game_over_win_state(self):
        for screen in Screen:
            with self.subTest(screen=screen):
                self.app.ui.open(screen)
                for alpha in (0.0, 0.5, 1.0):
                    self.draw(alpha)
                buttons = self.app.view.buttons_for(self.app.ui)
                self.assertEqual(set(buttons), set(self.app.ui.items))
                for rectangle in buttons.values():
                    self.assertTrue(self.app.surface.get_rect().contains(rectangle))
        self.app.ui.open(Screen.GAME_OVER)
        self.app.game.state = GameState.WON
        self.app.game.apple = None
        self.draw()

    def test_quit_event_stops_application(self):
        self.app.handle_event(pygame.event.Event(pygame.QUIT))
        self.assertFalse(self.app.running)

    def test_real_run_loop_handles_posted_quit_and_shuts_down_pygame(self):
        pygame.event.post(pygame.event.Event(pygame.QUIT))
        self.app.run()
        self.assertFalse(self.app.running)
        self.assertFalse(pygame.display.get_init())
        self.assertFalse(pygame.font.get_init())

    def run_delayed_transition(self, keys, expected_segments):
        self.app.clock = Mock()
        self.app.clock.tick.side_effect = [1000, 16]
        events = [pygame.event.Event(pygame.KEYDOWN, key=key) for key in keys]
        with patch(
            "snake_game.app.pygame.event.get",
            side_effect=[events, [pygame.event.Event(pygame.QUIT)]],
        ):
            self.app.run()
        self.assertEqual(self.app.clock.tick.call_count, 2)
        self.assertEqual(self.app.ui.screen, Screen.PLAYING)
        self.assertEqual(self.app.game.snake.segments, expected_segments)
        self.assertEqual(self.app._elapsed, 0.0)

    def test_run_loop_does_not_apply_menu_time_to_first_move(self):
        self.run_delayed_transition(
            [pygame.K_RETURN], self.app.game.snake.segments.copy()
        )

    def test_run_loop_does_not_apply_paused_time_after_resume(self):
        self.start_round()
        self.key(pygame.K_p)
        self.run_delayed_transition(
            [pygame.K_p], self.app.game.snake.segments.copy()
        )

    def test_run_loop_discards_time_on_pause_restart_in_same_frame(self):
        self.start_round()
        initial = self.app.game.snake.segments.copy()
        self.app.update(0.12)
        self.run_delayed_transition(
            [pygame.K_p, pygame.K_DOWN, pygame.K_RETURN], initial
        )

    def test_run_loop_discards_time_on_main_then_play_in_same_frame(self):
        self.start_round()
        initial = self.app.game.snake.segments.copy()
        self.app.update(0.12)
        self.run_delayed_transition(
            [pygame.K_p, pygame.K_DOWN, pygame.K_DOWN,
             pygame.K_RETURN, pygame.K_RETURN], initial
        )


if __name__ == "__main__":
    unittest.main()
