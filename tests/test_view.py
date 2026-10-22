"""Rendering invariants; visual appearance still needs a human play test."""

from copy import deepcopy
import os
import unittest

os.environ.setdefault("SDL_VIDEODRIVER", "dummy")

import pygame

from snake_game.effects import ParticleSystem
from snake_game.menus import Screen, UiState
from snake_game.model import Direction, Game
from snake_game.scores import Highscore
from snake_game.settings import GameConfig
from snake_game.view import GameView


class ParticleTests(unittest.TestCase):
    def test_repeated_bursts_are_bounded_and_expire(self):
        effects = ParticleSystem()
        for _ in range(20):
            effects.burst((100, 100))
        self.assertEqual(len(effects.particles), 80)
        self.assertTrue(all(0 < particle.duration < 0.7 for particle in effects.particles))
        effects.update(0.7)
        self.assertEqual(effects.particles, [])

    def test_particles_move_and_can_be_cleared(self):
        effects = ParticleSystem()
        effects.burst((100, 100))
        effects.update(0.1)
        self.assertTrue(any((p.x, p.y) != (100, 100) for p in effects.particles))
        effects.clear()
        self.assertEqual(effects.particles, [])


class ViewTests(unittest.TestCase):
    def setUp(self):
        pygame.display.init()
        pygame.font.init()
        self.config = GameConfig()
        self.surface = pygame.Surface((self.config.width, self.config.height))
        self.view = GameView(self.surface, self.config)
        self.game = Game()
        self.game.start()
        self.view.reset(self.game)
        self.ui = UiState()

    def tearDown(self):
        pygame.quit()

    def test_all_enabled_buttons_fit_and_do_not_overlap(self):
        for screen in Screen:
            with self.subTest(screen=screen):
                self.ui.open(screen)
                rectangles = self.view.buttons_for(self.ui)
                self.assertTrue(set(self.ui.items).issubset(rectangles))
                for rectangle in rectangles.values():
                    self.assertTrue(self.surface.get_rect().contains(rectangle))
                values = list(rectangles.values())
                for index, rectangle in enumerate(values):
                    self.assertTrue(all(not rectangle.colliderect(other) for other in values[index + 1:]))

    def test_drawing_all_screens_does_not_change_game_or_ui(self):
        self.game.turn(Direction.UP)
        for screen in Screen:
            self.ui.open(screen)
            self.ui.player_name = "W" * 16
            self.ui.high_scores = [Highscore("W" * 16, 477, "2026-10-22T12:00:00+00:00")] * 10
            self.ui.database_error = "Datenbank vorübergehend nicht verfügbar."
            before_ui = deepcopy(self.ui)
            before_game = deepcopy((self.game.snake, self.game.apple, self.game.score, self.game.state))
            for alpha in (0.0, 0.5, 1.0):
                self.view.draw(self.game, self.ui, (-1, -1), alpha, 1 / 60)
            self.assertEqual(self.ui, before_ui)
            self.assertEqual((self.game.snake, self.game.apple, self.game.score, self.game.state), before_game)
        x, y = self.game.snake.head
        self.game.apple = (0, 0)
        self.game.step()
        self.assertEqual(self.game.snake.head, (x, y - 1))

    def test_growth_emits_particles_and_reset_clears_them(self):
        previous = self.game.snake.segments.copy()
        x, y = self.game.snake.head
        self.game.apple = (x + 1, y)
        self.game.step()
        self.view.record_step(previous, self.game)
        self.assertGreater(len(self.view.effects.particles), 0)
        count = len(self.view.effects.particles)
        previous = self.game.snake.segments.copy()
        self.game.apple = (0, 0)
        self.game.step()
        self.view.record_step(previous, self.game)
        self.assertEqual(len(self.view.effects.particles), count)
        self.view.reset(self.game)
        self.assertEqual(self.view.effects.particles, [])

    def test_growth_interpolates_head_and_keeps_new_tail_in_place(self):
        previous = self.game.snake.segments.copy()
        x, y = self.game.snake.head
        self.game.apple = (x + 1, y)
        self.game.step()
        self.view.record_step(previous, self.game)
        start = self.view._positions(self.game, 0.0)
        middle = self.view._positions(self.game, 0.5)
        end = self.view._positions(self.game, 1.0)
        self.assertEqual(start[-1], end[-1])
        self.assertEqual(end[0][0] - start[0][0], self.config.cell_size)
        self.assertEqual(middle[0][0], (start[0][0] + end[0][0]) / 2)
        self.assertEqual(middle[0][1], start[0][1])

    def test_pause_freezes_particle_lifetimes(self):
        self.view.effects.burst((100, 100))
        self.ui.open(Screen.PAUSE)
        before = deepcopy(self.view.effects.particles)
        self.view.draw(self.game, self.ui, (-1, -1), 1, 0.5)
        self.assertEqual(self.view.effects.particles, before)
