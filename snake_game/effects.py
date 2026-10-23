"""Small, bounded visual effects. These never change the game rules."""

from dataclasses import dataclass
from math import cos, pi, sin
from random import Random

import pygame


@dataclass
class Particle:
    x: float
    y: float
    velocity_x: float
    velocity_y: float
    lifetime: float
    duration: float
    radius: float


class ParticleSystem:
    """Keep at most 80 short-lived sparks, even after repeated bursts."""

    MAX_PARTICLES = 80

    def __init__(self) -> None:
        self.particles: list[Particle] = []
        self._random = Random()

    def clear(self) -> None:
        self.particles.clear()

    def burst(self, center: tuple[float, float]) -> None:
        for index in range(12):
            angle = index * 2 * pi / 12 + self._random.uniform(-0.15, 0.15)
            speed = self._random.uniform(32, 100)
            duration = self._random.uniform(0.35, 0.62)
            self.particles.append(Particle(
                center[0], center[1], cos(angle) * speed, sin(angle) * speed,
                duration, duration, self._random.uniform(2, 4),
            ))
        self.particles = self.particles[-self.MAX_PARTICLES:]

    def update(self, seconds: float) -> None:
        seconds = max(0.0, seconds)
        for particle in self.particles:
            particle.lifetime -= seconds
            particle.x += particle.velocity_x * seconds
            particle.y += particle.velocity_y * seconds
            particle.velocity_y += 35 * seconds
        self.particles = [particle for particle in self.particles if particle.lifetime > 0]

    def draw(self, target: pygame.Surface) -> None:
        for particle in self.particles:
            fraction = particle.lifetime / particle.duration
            color = (255, int(120 + 80 * fraction), int(137 + 55 * fraction))
            radius = max(1, round(particle.radius * fraction))
            pygame.draw.circle(target, color, (round(particle.x), round(particle.y)), radius)
