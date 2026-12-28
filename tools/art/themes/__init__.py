import importlib
CLASSES = ('warrior', 'paladin', 'hunter', 'rogue', 'priest', 'shaman', 'mage', 'warlock', 'druid')


def load(names=CLASSES):
    return [t for n in names for t in importlib.import_module('themes.' + n).THEMES]
