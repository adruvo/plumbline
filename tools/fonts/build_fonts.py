"""Cuts the fonts of the languages Big Shoulders and Outfit cannot write.

    python tools/fonts/build_fonts.py            build assets/fonts/world again
    python tools/fonts/build_fonts.py --check    only look whether every character is there

Run it after every change of a text in Russian, Chinese, Japanese or Korean. It takes the
characters that the texts use (locale/strings.csv and tools/fonts/trial.csv), cuts everything
else away, keeps the words of Korean whole, and ends with 1 when a character is in no font. theme_and_locale_test.gd looks at the
same thing without Python.

Every cut font gets the line height of the house font it stands beside, and letters of the same
optical size, so a page does not move when the language changes. The sources are downloaded once
into the cache folder (PLUMBLINE_FONT_CACHE, or the folder for temporary files) and their
checksums compared. Needs: pip install "fonttools==4.60.2"
"""

import csv
import hashlib
import os
import re
import sys
import tempfile
import urllib.request

from fontTools import subset
from fontTools.pens.recordingPen import DecomposingRecordingPen
from fontTools.pens.transformPen import TransformPen
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "assets", "fonts", "world")
TEXTS = [
    os.path.join(ROOT, "locale", "strings.csv"),
    os.path.join(ROOT, "tools", "fonts", "trial.csv"),
]
# google/fonts, all under the SIL Open Font License 1.1.
SOURCE = "https://raw.githubusercontent.com/google/fonts/d50d12f162efc7bde4ce60f64b03949c56c9f317/ofl/"
TITLES = os.path.join(ROOT, "assets", "fonts", "BigShoulders-Variable.ttf")
WORDS = os.path.join(ROOT, "assets", "fonts", "Outfit-Variable.ttf")


def span(first, last):
    return "".join(chr(code) for code in range(ord(first), ord(last) + 1))


# What is always needed: whole alphabets, for the keys of a foreign keyboard and for names, the
# marks of each script, and the name of the language in the settings.
CYRILLIC = span("А", "я") + "Ёё№"
KANA = span("ぁ", "ゖ") + span("ァ", "ー") + "、。「」『』・！？：（）～日本語"
HAN = "，。！？：；、（）《》【】简体中文"
HANGUL = "한국어"
JOINER = 0x2060

# name: (source, sha256, house font, weight, wide, tall, up, always, columns of the tables)
# wide and tall stretch the letters, up lifts them, in parts of an em.
FONTS = {
    "ru_titles": (
        "sofiasansextracondensed/SofiaSansExtraCondensed%5Bwght%5D.ttf",
        "69b42c883ad334def49b044fffa5391358f6b1a668259f18fdcdc0bfe854fc45",
        TITLES, 860, 1.22, 1.22, 0.0, CYRILLIC, ["ru"],
    ),
    "ru_words": (
        "onest/Onest%5Bwght%5D.ttf",
        "966c5c29b4755da84b6854d5c21dd4eaa2420225d0e9874de602de176d4a9f31",
        WORDS, 430, 0.94, 0.956, 0.0, CYRILLIC, ["ru"],
    ),
    "zh_titles": (
        "notosanssc/NotoSansSC%5Bwght%5D.ttf",
        "a3041811a78c361b1de50f953c805e0244951c21c5bd412f7232ef0d899af0da",
        TITLES, 900, 0.80, 1.02, 0.03, HAN, ["zh_CN"],
    ),
    "zh_words": (
        "notosanssc/NotoSansSC%5Bwght%5D.ttf",
        "a3041811a78c361b1de50f953c805e0244951c21c5bd412f7232ef0d899af0da",
        WORDS, 430, 0.96, 0.96, 0.0, HAN, ["zh_CN"],
    ),
    "ja_titles": (
        "notosansjp/NotoSansJP%5Bwght%5D.ttf",
        "c2f3b4d463500a2ddcd3849cded1fceeb9fd6d1c32e6cbecd568453ba50fc68f",
        TITLES, 900, 0.80, 1.02, 0.03, KANA, ["ja"],
    ),
    "ja_words": (
        "mplusrounded1c/MPLUSRounded1c-Medium.ttf",
        "8c4bf1b2b3ec7eb1956b0603197a95dafa5981e4b17053f7948d149ecc37972d",
        WORDS, None, 0.95, 0.95, 0.0, KANA, ["ja"],
    ),
    "ko_titles": (
        "notosanskr/NotoSansKR%5Bwght%5D.ttf",
        "194018e6b2b293a7964f037b25c0249ce1418bc9ab3c971060a03aa57861e252",
        TITLES, 850, 0.82, 1.02, 0.03, HANGUL, ["ko"],
    ),
    "ko_words": (
        "gothica1/GothicA1-Medium.ttf",
        "c8a0eb56fa6b13448688fed0799d503fe536a8c6b7acfafdfd580edb9c4c2192",
        WORDS, None, 0.95, 0.95, 0.0, HANGUL, ["ko"],
    ),
}


def used(columns):
    """Every character the texts of these languages use."""
    found = set()
    for table in TEXTS:
        with open(table, encoding="utf-8", newline="") as file:
            for row in csv.DictReader(file):
                for column in columns:
                    found.update(row.get(column) or "")
    return {letter for letter in found if letter.isprintable() and letter != " "}


def keep_korean_words():
    """Korean has spaces, but the engine breaks its lines between any two syllables. A word
    joiner, which nobody sees, keeps the words of the tables whole."""
    for table in TEXTS:
        with open(table, encoding="utf-8", newline="") as file:
            text = file.read()
        kept = re.sub("(?<=[\uac00-\ud7a3])(?=[\uac00-\ud7a3])", chr(JOINER), text)
        if kept != text:
            with open(table, "w", encoding="utf-8", newline="") as file:
                file.write(kept)


def fetch(path, checksum):
    folder = os.environ.get(
        "PLUMBLINE_FONT_CACHE", os.path.join(tempfile.gettempdir(), "plumbline-fonts")
    )
    os.makedirs(folder, exist_ok=True)
    local = os.path.join(folder, checksum[:16] + ".ttf")
    if not os.path.exists(local):
        print("Downloading", path)
        with urllib.request.urlopen(SOURCE + path) as answer, open(local, "wb") as file:
            file.write(answer.read())
    with open(local, "rb") as file:
        if hashlib.sha256(file.read()).hexdigest() != checksum:
            sys.exit("Wrong checksum: %s. Delete %s and try again." % (path, local))
    return local


def cut(name, letters):
    path, checksum, house_path, weight, wide, tall, up = FONTS[name][:7]
    font = TTFont(fetch(path, checksum))
    _prefer_russian(font)
    options = subset.Options()
    options.layout_features = []
    options.hinting = False
    options.notdef_outline = True
    options.name_IDs = [0, 13, 14]
    options.drop_tables += ["vhea", "vmtx", "VORG", "BASE", "DSIG", "STAT", "MVAR"]
    cutter = subset.Subsetter(options)
    cutter.populate(unicodes=[ord(letter) for letter in letters])
    cutter.subset(font)
    if weight is not None:
        font = instantiateVariableFont(font, {"wght": weight})
    _stretch(font, wide, tall, up)
    if name.startswith("ko"):
        _add_joiner(font)
    _stand_beside(font, TTFont(house_path))
    label = "Plumbline " + name.replace("_", " ").title()
    for key, text in {1: label, 2: "Regular", 3: label, 4: label, 6: label.replace(" ", "")}.items():
        font["name"].setName(text, key, 3, 1, 0x409)
    font["head"].modified = font["head"].created
    font.recalcTimestamp = False
    return font


def _prefer_russian(font):
    """Sofia Sans draws Bulgarian letters unless a program asks for Russian ones."""
    glyphs = set(font.getGlyphOrder())
    for table in font["cmap"].tables:
        for code, glyph in list(table.cmap.items()):
            if glyph + ".loclRUS" in glyphs:
                table.cmap[code] = glyph + ".loclRUS"


def _stretch(font, wide, tall, up):
    unit = font["head"].unitsPerEm
    glyphs = font.getGlyphSet()
    drawn = {}
    for name in font.getGlyphOrder():
        record = DecomposingRecordingPen(glyphs)
        glyphs[name].draw(record)
        pen = TTGlyphPen(None)
        record.replay(TransformPen(pen, (wide, 0, 0, tall, 0, up * unit)))
        drawn[name] = pen.glyph()
    for name, glyph in drawn.items():
        font["glyf"][name] = glyph
        glyph.recalcBounds(font["glyf"])
        advance = round(font["hmtx"][name][0] * wide)
        font["hmtx"][name] = (advance, getattr(glyph, "xMin", 0))


def _add_joiner(font):
    """An empty sign without width for the word joiner: no font here has one."""
    order = font.getGlyphOrder() + ["joiner"]
    font["glyf"]["joiner"] = TTGlyphPen(None).glyph()
    font["hmtx"]["joiner"] = (0, 0)
    font.setGlyphOrder(order)
    for table in font["cmap"].tables:
        if table.isUnicode():
            table.cmap[JOINER] = "joiner"


def _stand_beside(font, house):
    """The line of the house font: a text does not get taller in another language."""
    share = font["head"].unitsPerEm / house["head"].unitsPerEm
    above = round(house["hhea"].ascent * share)
    below = round(house["hhea"].descent * share)
    font["hhea"].ascent, font["hhea"].descent, font["hhea"].lineGap = above, below, 0
    marks = font["OS/2"]
    marks.sTypoAscender, marks.sTypoDescender, marks.sTypoLineGap = above, below, 0
    marks.usWinAscent, marks.usWinDescent = above, -below


def main():
    only_look = "--check" in sys.argv
    missing = 0
    total = 0
    os.makedirs(OUT, exist_ok=True)
    if not only_look:
        keep_korean_words()
    for name, entry in FONTS.items():
        house = set(TTFont(entry[2]).getBestCmap())
        letters = {letter for letter in used(entry[8]) if ord(letter) not in house}
        wanted = letters | set(entry[7])
        target = os.path.join(OUT, name + ".ttf")
        if not only_look:
            cut(name, wanted).save(target)
        held = set(TTFont(target).getBestCmap()) if os.path.exists(target) else set()
        gone = sorted(letter for letter in wanted if ord(letter) not in held)
        size = os.path.getsize(target) if os.path.exists(target) else 0
        total += size
        print("%-10s %5d characters, %4d KB" % (name, len(held), size // 1024))
        if gone:
            missing += len(gone)
            codes = " ".join("U+%04X" % ord(letter) for letter in gone)
            print("  MISSING: %s" % codes)
    print("Together %d KB, %d characters missing" % (total // 1024, missing))
    return 1 if missing else 0


if __name__ == "__main__":
    sys.exit(main())
