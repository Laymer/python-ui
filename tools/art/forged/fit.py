"""The last step for every picture: what has to stay clear is clear, and what the addon stretches is the same along that way."""
import numpy as np
from pyart.wrap import ICON, Slot, Window
from pyart.wrap import HH, HW

sm = lambda t: (lambda q: q * q * (3 - 2 * q))(np.clip(t, 0, 1))
HALF = 52


def grid(n, m=None): return np.mgrid[:n, :m or n].astype(np.float32)[::-1] - (np.array((m or n, n), np.float32).reshape(2, 1, 1) - 1) / 2


def even(a, g):
    """Edges of a stretched frame: along each side as in its mean, softly led over into the corners"""
    p = np.dstack([a[..., :3] * a[..., 3:], a[..., 3:]]); n, w = p.shape[:2]; soft = 7
    kx = sm((np.minimum(np.arange(w), np.arange(w)[::-1]) - (g - soft)) / soft)[None, :, None]; ky = sm((np.minimum(np.arange(n), np.arange(n)[::-1]) - (g - soft)) / soft)[:, None, None]
    row, col = p[:, g:w - g].mean(1, keepdims=True), p[g:n - g].mean(0, keepdims=True); y, x = np.mgrid[:n, :w]
    top = (np.minimum(y, n - 1 - y) < g)[..., None]; side = (np.minimum(x, w - 1 - x) < g)[..., None]
    p = np.where(top & ~side, row, p); p = np.where(side & ~top, col, p)
    c = top & side; near = np.minimum(y, n - 1 - y) < np.minimum(x, w - 1 - x)
    p = np.where(c & near[..., None], p * (1 - kx) + row * kx, np.where(c, p * (1 - ky) + col * ky, p))
    return np.dstack([p[..., :3] / np.maximum(p[..., 3:], 1e-4), p[..., 3:]])


def fit(name, a, look):
    a = a.copy(); h, w = a.shape[:2]; X, Y = grid(h, w); R, M, N = np.hypot(X, Y), np.maximum(abs(X), abs(Y)), np.minimum(abs(X), abs(Y)); k = 1
    inside = lambda d, edge, soft=1.2: np.clip((d - edge) / soft, 0, 1)  # 0 up to the edge
    if name == 'ButtonBorder': k = inside(M, HALF - .5) * np.where(N < 28, 1 - inside(M, HALF + 8.3), 1)
    elif name in ('MinimapRing', 'MinimapOrnament'): k = inside(R, 184)
    elif name == 'MinimapSmoke': k = inside(R * 2, 184, 7)
    elif name == 'WindowWrap': k = inside(M, Window.HW - Window.IN - 1)
    elif name == 'SlotFrame': k = inside(M, np.where(N < Slot.HW / 2 - 26, Slot.HW / 2 - 6, Slot.HW / 2 - 14), 2) * (1 - inside(abs(Y), Slot.HW / 2 + Slot.NEAR / 2 - 3.5, 4))
    elif name == 'PadButton': k = np.where(X < 0, inside(np.hypot(X + 64, Y), HALF - 1), 1) * np.clip(abs(X) - 1, 0, 1)
    elif name == 'BarFront': k = inside(np.maximum(abs(X) - HW, abs(Y) - HH), -ICON - 1)
    elif name == 'BarCaps': k = inside(abs(X), 21 - ICON - 2, 3)
    elif name == 'PortraitSmall': k = inside(R, 86 * 256 / 288 + .2)
    elif name == 'PortraitRing' and 'MONSTER' in look: k = inside(R, 87.5 * w / 256 if w == 256 else 87.5)
    elif name.startswith('PortraitRing'):
        if 'DEFAULT' in look: k = inside(R, 58 * w / 256 / 1.0 if w == 256 else 58 * w / 256)
        else: k = inside(R, 87.8 if name == 'PortraitRing' else 29.8 * w / 136 / (1.324 * (448 / 512 if name[12:] in ('1', '20') else 1)))
    a[..., 3] *= k
    return even(a, {'BarPlate': 32}.get(name, 48)) if name in ('BarPlate', 'WindowPanel', 'FrameBorder') else a
