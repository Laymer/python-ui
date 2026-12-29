"""White smoke that fills a panel, colored in the game: the inside of the chat text bar. Seamless on all sides."""
import numpy as np
from scipy import ndimage as ndi

W, H = 512, 128


def noise(g, low, high, slope, stretch):
    """Periodic noise from random waves, mean 0, deviation 1. low, high: waves over the height of the picture,
    stretch: how much longer than high its clouds are."""
    fy, fx = np.fft.fftfreq(H)[:, None] * H, np.fft.fftfreq(W)[None] * W * H / W * stretch
    f = np.maximum(np.hypot(fx, fy), 1e-6)
    amp = f ** -slope * np.exp(-(f / high) ** 2) * (1 - np.exp(-(f / low) ** 4))
    a = np.fft.ifft2(np.fft.fft2(g.standard_normal((H, W))) * amp).real
    return (a - a.mean()) / a.std()


def sample(a, x, y):
    """a at x, y in pixels, bilinear and wrapped around."""
    x0, y0 = np.floor(x).astype(int), np.floor(y).astype(int)
    u, v = x - x0, y - y0
    at = lambda i, j: a[(y0 + j) % H, (x0 + i) % W]
    return (at(0, 0) * (1 - u) + at(1, 0) * u) * (1 - v) + (at(0, 1) * (1 - u) + at(1, 1) * u) * v


def fill():
    g = np.random.default_rng(29)
    y, x = np.mgrid[0:H, 0:W].astype(float)
    body, fine = noise(g, 1.5, 8, 1.6, 1.5), noise(g, 2.2, 12, 1.5, 2)
    # The smoke is carried along the whirls of a slow stream: that draws it out into curls.
    stream = noise(g, 1.2, 4, 1.6, 1.3)
    dy, dx = ((np.roll(stream, -1, k) - np.roll(stream, 1, k)) / 2 for k in (0, 1))
    speed = np.hypot(dx, dy).mean()
    for _ in range(20):
        u, v = sample(dy, x, y) / speed, sample(-dx, x, y) / speed
        x, y = x + u * 1.5, y + v * 1.1
    body, fine = sample(body, x, y), sample(fine, x, y)
    veil = 1 / (1 + np.exp(-2.6 * (body - .1)))
    wisps = np.exp(-(np.abs(fine) / .5) ** 1.5)  # where the second noise crosses its middle
    a = veil * (.5 + .5 * wisps) + .16 * wisps
    return np.clip(ndi.gaussian_filter(a, 1.6, mode='wrap'), 0, 1)
