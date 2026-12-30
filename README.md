# autolongs

A LuaLaTeX package that converts lowercase `s` (`U+0073`) into historical long `ſ` (`U+017F`) by dynamically injecting OpenType GSUB `chainsubstitution` lookups via LuaTeX and `luaotfload`.

The package is maintained as a literate-programming `.dtx`/`.ins` source (`autolongs.dtx` and `autolongs.ins`) using `l3doc` and `l3docstrip`.

## Features

- **Historical presets** for English (18th c., late 18th c., 17th c., italic), Continental/Latin, French, Italian, and Spanish, plus a minimal baseline.
- **Fine-grained rule toggles** (`medial-ss`, `final-ss`, `before-f`, `after-f`, `before-b`, `before-k`, `before-h`, `before-accented`, `before-hyphen`, `protect-before`, `protect-after`).
- **Environment & inline scoping**: `\begin{autolongs}[<opts>] ... \end{autolongs}`, `\textautolongs[<opts>]{<text>}`, `\textshorts{<text>}`, `\autolongson`/`\autolongsoff`, `\shorts`, and `\longs`.
- **Optional `babel` and `polyglossia` integration**: `language-hooks=off|active|always` (default `off`) and `\autolongslanguage{<lang>}{<preset>}`.
- **Ligature-friendly GSUB ordering**: lookups are injected before `liga`/`hlig`/`clig`/`dlig`/`rlig`/`calt`, so historical ligatures like `ſt`, `ſi`, `ſl`, `ſh`, and `ſſ` form automatically when the font provides them and `hlig` is enabled. Works cleanly with fonts that also use `calt` for long-s alternates.
- **Small Caps & Uppercase safe**: automatically disabled when `smcp`, `c2sc`, `pcap`, `unic`, or `upper` is active, and adds `SmallCapsFeatures={AutoLongS=Off}` to `\defaultfontfeatures` for separate `SmallCapsFont` files.
- **Graceful fallback**: fonts without `U+017F` are skipped cleanly without errors or `.notdef` glyphs.
- **Hyphenation-safe**: works through LuaTeX's `\discretionary` handling.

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

### Quoting Historical Passages with `babel` or `polyglossia`

```latex
\usepackage[ngerman,latin,italian,french,english]{babel}
\usepackage[language-hooks=active]{autolongs}

Modern text and \foreignlanguage{french}{aussi} stay modern.
\begin{autolongs}
  English: possible.
  French: \foreignlanguage{french}{aussi}.
  Italian: \foreignlanguage{italian}{illustrissimo}.
  Latin: \foreignlanguage{latin}{esse, offset}.
\end{autolongs}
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

```sh
luatex autolongs.ins
```

Compile the full literate-programming documentation (including the implementation of both `autolongs.sty` and `autolongs.lua`) from the repository root:

```sh
lualatex --output-directory=doc autolongs.dtx
lualatex --output-directory=doc autolongs.dtx
```

## Cormorant Garamond Sample Documents

The `samples/` directory contains standalone sample PDFs typeset in **Cormorant Garamond** using public-domain Wikisource excerpts:

- `samples/sample-english-18c.tex` — Jonathan Swift (*A Modest Proposal*) and Alexander Pope (*An Essay on Criticism*)
- `samples/sample-english-17c.tex` — John Milton (*Paradise Lost*, Book I) and William Shakespeare (*Sonnets* XVIII and CXVI)
- `samples/sample-multilingual.tex` — Isaac Newton (*Principia*), Cicero (*In Catilinam I*), René Descartes (*Discours de la méthode*), Niccolò Machiavelli (*Il Principe*), and Miguel de Cervantes (*Don Quijote*)

Rebuild all sample PDFs with:

```sh
texlua samples/build-samples.lua
```

## Testing

Run the automated LuaLaTeX test suites (`test-rules.tex`, `test-babel.tex`, and `test-polyglossia.tex`):

```sh
texlua tests/run-tests.lua
```

## Notes

- Requires LuaLaTeX and `mode=node`. Enabling `AutoLongS` automatically selects `Renderer=Node` for that font instance (so it works out of the box with `polyglossia`, which defaults to `Renderer=HarfBuzz`). Bare `luaotfload` usage with `mode=base` or `mode=harf` emits a warning and skips substitution.
- German compound-word morpheme boundaries (e.g., *Wachstube* vs. *Wachſtube*) cannot be detected by GSUB alone; use `\shorts` to mark explicit round `s` positions.

## License

Dedicated to the public domain under [CC0 1.0 Universal](LICENSE).

## AI Disclosure

The package code, test suites, build scripts, and documentation in this repository were written by AI under the author's direction and review. They were generated via Antigravity in VS Code using **Orchestrator** with Gemini Neon (High) and Gemini Helium (Medium).
