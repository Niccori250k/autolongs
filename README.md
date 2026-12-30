# autolongs

A LuaLaTeX package that converts lowercase `s` (`U+0073`) into historical long `ſ` (`U+017F`) by dynamically injecting OpenType GSUB `chainsubstitution` lookups via LuaTeX and `luaotfload`.

The package is maintained as a literate-programming `.dtx`/`.ins` source (`autolongs.dtx` and `autolongs.ins`) using `l3doc` and `l3docstrip`.

## Features

- **Historical presets** for English (18th c., late 18th c., 17th c., italic), Continental/Latin, French, Italian, and Spanish, plus a minimal baseline.
- **Fine-grained rule toggles** (`medial-ss`, `final-ss`, `before-f`, `after-f`, `before-b`, `before-k`, `before-h`, `before-accented`, `before-hyphen`, `protect-before`, `protect-after`).
- **Ligature-friendly GSUB ordering**: lookups are injected before `liga`/`hlig`/`clig`/`dlig`/`rlig`/`calt`, so historical ligatures like `ſt`, `ſi`, `ſl`, `ſh`, and `ſſ` form automatically when the font provides them and `hlig` is enabled. Works cleanly with fonts that also use `calt` for long-s alternates.
- **Small Caps & Uppercase safe**: automatically disabled when `smcp`, `c2sc`, `pcap`, `unic`, or `upper` is active.
- **Graceful fallback**: fonts without `U+017F` are skipped cleanly without errors or `.notdef` glyphs.
- **Hyphenation-safe**: works through LuaTeX's `\discretionary` handling.
- **Custom profiles & overrides**: `\autolongssetup`, `\autolongsdefine`, `\autolongson`/`\autolongsoff`, `\autolongs`/`\textshorts`, `\shorts`, and `\longs`.

## Quick Start

```latex
\documentclass{article}
\usepackage{autolongs}
\setmainfont{Latin Modern Roman}[
  AutoLongS      = english,
  ItalicFeatures = {AutoLongS=english-italic},
]

\begin{document}
The satisfaction of his own house is possible.
\textit{Possess less distress.}
\textsc{possible} % stays round s
mi\shorts shapen  % explicit round s
\end{document}
```

## Built-in Presets

| Preset | `medial-ss` | `final-ss` | `before-f` | `after-f` | `before-b` | `before-k` | `before-h` | `before-accented` | `before-hyphen` |
|---|---|---|---|---|---|---|---|---|---|
| `english` (`english-18c`, default) | `long-short` | `long-short` | `short` | `short` | `short` | `short` | `long` | `long` | `short` |
| `english-late` | `long-short` | `long-short` | `short` | `short` | `long` | `long` | `long` | `long` | `short` |
| `english-17c` | `long-long` | `long-short` | `short` | `short` | `short` | `short` | `long` | `long` | `short` |
| `english-italic` | `long-long` | `long-short` | `short` | `short` | `long` | `long` | `long` | `long` | `short` |
| `continental` (`latin`) | `long-long` | `long-short` | `short` | `long` | `long` | `long` | `long` | `long` | `short` |
| `french` | `long-long` | `long-short` | `short` | `long` | `short` | `short` | `short` | `long` | `short` |
| `italian` | `before-i-short` | `long-short` | `short` | `long` | `short` | `long` | `long` | `short` | `short` |
| `spanish` | `before-i-short` | `long-short` | `short` | `long` | `short` | `long` | `short` | `short` | `short` |
| `minimal` | `long-long` | `long-short` | `short` | `long` | `long` | `long` | `long` | `long` | `short` |

## Building from `.dtx`

Regenerate `autolongs.sty` and `autolongs.lua` from `autolongs.dtx`:

```powershell
luatex autolongs.ins
```

Compile the full literate-programming documentation (including the implementation of both `autolongs.sty` and `autolongs.lua`):

```powershell
$env:TEXINPUTS = "$PWD;$env:TEXINPUTS"
$env:LUAINPUTS = "$PWD;$env:LUAINPUTS"
lualatex --output-directory=doc autolongs.dtx
lualatex --output-directory=doc autolongs.dtx
```

## Cormorant Garamond Sample Documents

The `samples/` directory contains standalone sample PDFs typeset in **Cormorant Garamond** using public-domain Wikisource excerpts:

- `samples/sample-english-18c.tex` — Jonathan Swift (*A Modest Proposal*) and Alexander Pope (*An Essay on Criticism*)
- `samples/sample-english-17c.tex` — John Milton (*Paradise Lost*, Book I) and William Shakespeare (*Sonnets* XVIII and CXVI)
- `samples/sample-multilingual.tex` — Isaac Newton (*Principia*), Cicero (*In Catilinam I*), René Descartes (*Discours de la méthode*), Niccolò Machiavelli (*Il Principe*), and Miguel de Cervantes (*Don Quijote*)

Rebuild all sample PDFs with:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File samples\build-samples.ps1
```

## Testing

Run the automated LuaLaTeX glyph-level test suite:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tests\run-tests.ps1
```

## Notes

- Requires LuaLaTeX and `mode=node` (the default `fontspec` renderer under LuaLaTeX).
- German compound-word morpheme boundaries (e.g., *Wachstube* vs. *Wachſtube*) cannot be detected by GSUB alone; use `\shorts` to mark explicit round `s` positions.
