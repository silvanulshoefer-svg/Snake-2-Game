"""Regeltests ohne Fenster, Tastatur oder Pygame-Abhaengigkeit."""

import random
import unittest

from snake_game.model import Direction, Game, GameState, Snake


class GameTests(unittest.TestCase):
    def make_game(self, columns=8, rows=8):
        game = Game(columns=columns, rows=rows, rng=random.Random(17))
        game.start()
        return game

    def assert_apple_is_free(self, game):
        self.assertIsNotNone(game.apple)
        x, y = game.apple
        self.assertTrue(0 <= x < game.columns)
        self.assertTrue(0 <= y < game.rows)
        self.assertNotIn(game.apple, game.snake.segments)

    def test_new_game_waits_in_menu(self):
        game = Game(rng=random.Random(17))
        self.assertEqual(game.state, GameState.MENU)
        self.assertEqual(game.score, 0)
        self.assertEqual(len(game.snake.segments), 3)
        self.assertEqual(game.snake.direction, Direction.RIGHT)
        self.assertEqual(len(set(game.snake.segments)), 3)
        head_x, head_y = game.snake.head
        self.assertEqual(
            game.snake.segments,
            [(head_x, head_y), (head_x - 1, head_y), (head_x - 2, head_y)],
        )
        for x, y in game.snake.segments:
            self.assertTrue(0 <= x < game.columns)
            self.assertTrue(0 <= y < game.rows)
        self.assert_apple_is_free(game)

    def test_start_and_automatic_step(self):
        game = self.make_game()
        self.assertEqual(game.state, GameState.RUNNING)
        previous_segments = game.snake.segments.copy()
        x, y = game.snake.head
        game.apple = (0, 0)
        game.step()
        self.assertEqual(game.snake.head, (x + 1, y))
        self.assertEqual(game.snake.segments[1:], previous_segments[:-1])
        self.assertEqual(game.score, 0)
        self.assertEqual(len(game.snake.segments), 3)

    def test_movement_in_all_four_directions(self):
        cases = (
            (Direction.UP, Direction.RIGHT, (3, 2)),
            (Direction.RIGHT, Direction.UP, (4, 3)),
            (Direction.DOWN, Direction.RIGHT, (3, 4)),
            (Direction.LEFT, Direction.UP, (2, 3)),
        )
        for requested, initial, expected in cases:
            with self.subTest(direction=requested):
                game = self.make_game()
                dx, dy = initial.vector
                game.snake = Snake(
                    [(3, 3), (3 - dx, 3 - dy), (3 - 2 * dx, 3 - 2 * dy)],
                    initial,
                )
                game.apple = (7, 7)
                self.assertTrue(game.turn(requested))
                game.step()
                self.assertEqual(game.snake.head, expected)
                self.assertEqual(game.snake.direction, requested)
                self.assertEqual(game.state, GameState.RUNNING)

    def test_direct_reverse_is_rejected_in_every_direction(self):
        opposites = (
            (Direction.UP, Direction.DOWN),
            (Direction.RIGHT, Direction.LEFT),
            (Direction.DOWN, Direction.UP),
            (Direction.LEFT, Direction.RIGHT),
        )
        for initial, reverse in opposites:
            with self.subTest(direction=initial):
                game = self.make_game()
                dx, dy = initial.vector
                game.snake = Snake(
                    [(3, 3), (3 - dx, 3 - dy), (3 - 2 * dx, 3 - 2 * dy)],
                    initial,
                )
                game.apple = (7, 7)
                self.assertFalse(game.turn(reverse))
                game.step()
                self.assertEqual(game.snake.head, (3 + dx, 3 + dy))
                self.assertEqual(game.state, GameState.RUNNING)

    def test_only_first_valid_turn_is_used_per_step(self):
        game = self.make_game()
        game.snake = Snake([(3, 3), (2, 3), (1, 3)], Direction.RIGHT)
        game.apple = (7, 7)
        self.assertTrue(game.turn(Direction.UP))
        self.assertFalse(game.turn(Direction.LEFT))
        self.assertFalse(game.turn(Direction.DOWN))
        game.step()
        self.assertEqual(game.snake.head, (3, 2))
        self.assertEqual(game.state, GameState.RUNNING)
        self.assertTrue(game.turn(Direction.LEFT))
        game.step()
        self.assertEqual(game.snake.head, (2, 2))

    def test_rejected_input_does_not_use_turn_slot(self):
        game = self.make_game()
        self.assertFalse(game.turn(Direction.RIGHT))
        self.assertFalse(game.turn(Direction.LEFT))
        self.assertTrue(game.turn(Direction.UP))

    def test_apple_grows_snake_and_increases_score(self):
        game = self.make_game()
        game.snake = Snake([(3, 3), (2, 3), (1, 3)], Direction.RIGHT)
        old_segments = game.snake.segments.copy()
        game.apple = (4, 3)
        game.step()
        self.assertEqual(game.snake.segments, [(4, 3)] + old_segments)
        self.assertEqual(game.score, 1)
        self.assertEqual(game.state, GameState.RUNNING)
        self.assert_apple_is_free(game)

    def test_apples_remain_free_after_repeated_spawns(self):
        for seed in range(10):
            with self.subTest(seed=seed):
                game = Game(columns=8, rows=8, rng=random.Random(seed))
                self.assert_apple_is_free(game)
                for _ in range(20):
                    game.start()
                    self.assert_apple_is_free(game)
                    game.snake = Snake(
                        [(3, 3), (2, 3), (1, 3)], Direction.RIGHT
                    )
                    game.apple = (4, 3)
                    game.step()
                    self.assert_apple_is_free(game)

    def test_collision_with_each_wall_ends_game(self):
        cases = (
            (Direction.UP, [(3, 0), (3, 1), (3, 2)]),
            (Direction.RIGHT, [(7, 3), (6, 3), (5, 3)]),
            (Direction.DOWN, [(3, 7), (3, 6), (3, 5)]),
            (Direction.LEFT, [(0, 3), (1, 3), (2, 3)]),
        )
        for direction, segments in cases:
            with self.subTest(wall=direction):
                game = self.make_game()
                game.snake = Snake(segments, direction)
                game.apple = (7, 7)
                game.step()
                self.assertEqual(game.state, GameState.GAME_OVER)
                self.assertEqual(game.score, 0)

    def test_collision_with_body_ends_game(self):
        game = self.make_game()
        game.snake = Snake(
            [(3, 3), (2, 3), (2, 4), (3, 4), (4, 4), (4, 3)],
            Direction.RIGHT,
        )
        game.apple = (7, 7)
        self.assertTrue(game.turn(Direction.DOWN))
        game.step()
        self.assertEqual(game.state, GameState.GAME_OVER)
        self.assertEqual(game.score, 0)

    def test_vacating_tail_cell_is_not_a_collision(self):
        game = self.make_game()
        game.snake = Snake(
            [(3, 3), (2, 3), (2, 4), (3, 4)], Direction.RIGHT
        )
        game.apple = (7, 7)
        self.assertTrue(game.turn(Direction.DOWN))
        game.step()
        self.assertEqual(game.state, GameState.RUNNING)
        self.assertEqual(
            game.snake.segments, [(3, 4), (3, 3), (2, 3), (2, 4)]
        )

    def test_filling_board_finishes_without_spawning_an_apple(self):
        game = self.make_game(columns=4, rows=4)
        game.snake = Snake(
            [
                (1, 0), (2, 0), (3, 0), (3, 1), (2, 1),
                (1, 1), (0, 1), (0, 2), (1, 2), (2, 2),
                (3, 2), (3, 3), (2, 3), (1, 3), (0, 3),
            ],
            Direction.LEFT,
        )
        game.score = 12
        game.apple = (0, 0)
        game.step()
        self.assertEqual(game.state, GameState.WON)
        self.assertEqual(len(game.snake.segments), 16)
        self.assertEqual(len(set(game.snake.segments)), 16)
        self.assertEqual(game.score, 13)
        self.assertIsNone(game.apple)

    def test_pause_freezes_and_resume_continues_movement(self):
        game = self.make_game()
        game.apple = (0, 0)
        original_segments = game.snake.segments.copy()
        game.toggle_pause()
        self.assertEqual(game.state, GameState.PAUSED)
        game.step()
        self.assertEqual(game.snake.segments, original_segments)
        self.assertFalse(game.turn(Direction.UP))
        game.toggle_pause()
        self.assertEqual(game.state, GameState.RUNNING)
        game.step()
        x, y = original_segments[0]
        self.assertEqual(game.snake.head, (x + 1, y))

    def test_inactive_states_ignore_steps_and_turns(self):
        for state in (
            GameState.MENU, GameState.PAUSED, GameState.GAME_OVER, GameState.WON
        ):
            with self.subTest(state=state):
                game = self.make_game()
                game.state = state
                segments = game.snake.segments.copy()
                apple = game.apple
                score = game.score
                self.assertFalse(game.turn(Direction.UP))
                game.step()
                self.assertEqual(game.state, state)
                self.assertEqual(game.snake.segments, segments)
                self.assertEqual(game.snake.direction, Direction.RIGHT)
                self.assertEqual(game.apple, apple)
                self.assertEqual(game.score, score)

    def test_pause_is_ignored_on_menu_and_finished_screens(self):
        for state in (GameState.MENU, GameState.GAME_OVER, GameState.WON):
            with self.subTest(state=state):
                game = self.make_game()
                game.state = state
                game.toggle_pause()
                self.assertEqual(game.state, state)

    def test_restart_resets_score_body_direction_and_pending_turn(self):
        game = self.make_game()
        self.assertTrue(game.turn(Direction.UP))
        game.state = GameState.GAME_OVER
        game.score = 42
        game.snake = Snake([(0, 0), (0, 1), (0, 2), (0, 3)], Direction.UP)
        game.apple = None
        game.start()
        self.assertEqual(game.state, GameState.RUNNING)
        self.assertEqual(game.score, 0)
        self.assertEqual(len(game.snake.segments), 3)
        self.assertEqual(game.snake.direction, Direction.RIGHT)
        self.assert_apple_is_free(game)
        x, y = game.snake.head
        game.apple = (0, 0)
        game.step()
        self.assertEqual(game.snake.head, (x + 1, y))

    def test_restart_after_win(self):
        game = self.make_game()
        game.state = GameState.WON
        game.score = 61
        game.apple = None
        game.start()
        self.assertEqual(game.state, GameState.RUNNING)
        self.assertEqual(game.score, 0)
        self.assertEqual(len(game.snake.segments), 3)
        self.assert_apple_is_free(game)

    def test_board_dimensions_must_be_at_least_four(self):
        for columns, rows in ((3, 4), (4, 3), (0, 8), (8, -1)):
            with self.subTest(columns=columns, rows=rows):
                with self.assertRaises(ValueError):
                    Game(columns=columns, rows=rows)
        game = self.make_game(columns=4, rows=4)
        self.assertEqual(game.state, GameState.RUNNING)
        self.assert_apple_is_free(game)


if __name__ == "__main__":
    unittest.main()
