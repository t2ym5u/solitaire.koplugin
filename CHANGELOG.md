# Changelog

All notable changes to this project will be documented in this file.

Reconstructed from this repository's git history: each release lists the
feature and fix commits it carried. Version bumps, screenshot additions
and CI syncs are left out.

## [1.4.2] - 2026-12-09

### Changed
- Picks up game-common 1.26.0: countdowns and timers measure fractions of a
  second (a round ends on time), and in the board zoom several short drags
  add up.

## [1.4.1] - 2026-12-09

### Changed
- Picks up game-common 1.25.0: thick lines from the Display setting reach
  more boards, the board zoom keeps clue bands on every side, and board
  refreshes go through the screen.

## [1.4.0] - 2026-12-09

### Added
- Daily Challenge (menu): the same FreeCell deal for everyone today, drawn
  from today's date. FreeCell because every one of its numbered deals but
  #11982 (never drawn) is known to be winnable, and all cards are face up:
  no luck of the draw decides the day. Starting it switches to FreeCell; a
  Daily Challenge already started today resumes where it was, even after
  other games. Solving it ticks the Dashboard's Daily Challenge.
- Hint, in every variant: outlines one card that can be played and says
  where it goes (a foundation, a column, a free cell, the waste, its pair),
  or to draw / deal a row, without playing it. When nothing can be played,
  it says so.
- Records (menu → Records): games won per variant, and the streak of days
  with one. A game won after a hint does not count.



### Changed
- Picks up game-common 1.24.0: the shared Display setting (larger text,
  thicker grid lines, landscape controls on the left), Records and Daily
  Challenge solves, board zoom where cells are small.
- Picks up game-common 1.23.0: timers and play time stop while the reader
  sleeps, and a saved game that can no longer be read offers to start a new
  one instead of keeping the game from opening.

## [1.3.7] - 2026-12-09

### Changed
- Picks up game-common 1.22.1: the category table knows the games released
  on 2026-11-30. No change to this game.

## [1.3.6] - 2026-11-30

### Changed
- Picks up game-common 1.22.0: grid topology and hexagon drawing for the new
  board variants, and the Daily Challenge's board of the day. No change to
  this game.

## [1.3.5] - 2026-11-24

### Changed
- Picks up game-common 1.20.0: a deferred action no longer runs once the
  game is closed or a new game has started, and the game is saved a few
  seconds after a move instead of after every one, and at once on close,
  suspend or power-off.

## [1.3.4] - 2026-11-24

### Changed
- Picks up game-common 1.19.0: with the Dashboard installed, the title bar's
  close icon becomes a house that goes back to it.

## [1.3.3] - 2026-11-24

### Changed
- Picks up game-common 1.18.0: a status line cut off with "…" opens in full
  when tapped, so a long hint can be read.

## [1.3.2] - 2026-11-18

### Changed
- Picks up game-common 1.17.0 (a board redraw fix used by chess, binairo and
  tatami; no change in this game).

## [1.3.1] - 2026-11-12

### Changed
- Picks up game-common 1.16.0: games for two readers (new Two readers
  category) and the shared Start / Join dialog.

## [1.3.0] - 2026-11-05

### Changed
- Golf and Pyramid only deal games that can be won, with every option.
  Before, only about 43% of Golf deals (K–A wrap off, the default) and 57%
  of Pyramid deals (3 passes, the default) could be won. A random deal is
  kept once a search finds a winning game on it, so a few deals may be
  tried behind the scenes; with a single Pyramid pass, where only about 1
  deal in 25 can be won, the deal is built around a winning game instead.
  The rules and options are unchanged, and the rules pages say so.
- A new FreeCell game never deals #11982, the one Microsoft deal that cannot
  be won; **Choose deal** still plays it on request.

### Fixed
- Resuming a Golf or Pyramid game no longer deals a game first only to
  throw it away.

## [1.2.5] - 2026-11-04

### Fixed
- A game no longer crashes when an outdated plugin is installed alongside:
  shared modules left behind by an older plugin are replaced by this
  plugin's own copy instead of being used as they are.

## [1.2.4] - 2026-11-04

### Changed
- Uses less memory: the game loads when you open it, not when KOReader
  starts, so it no longer takes memory or startup time while unplayed.

## [1.2.3] - 2026-11-03

### Changed
- Picks up game-common 1.11.0: the shared on-screen keyboard (where used)
  gives every key the same letter size, and the no-repeat history helper.

## [1.2.2] - 2026-11-02

### Changed
- Picks up game-common 1.10.0: the shared Tools → Games menu also lists
  the games' new "· multiplayer" entries under Party & quiz.

## [1.2.1] - 2026-11-02

### Changed
- Listed under **Tools → Games**, grouped by category, instead of its own
  entry in the Tools menu (game-common 1.9.1).

## [1.2.0] - 2026-10-30

### Added
- Four more patience games, picked from the new **Game** menu entry; Klondike
  stays the default and each game keeps its own game in progress:
  - **FreeCell**: 4 free cells, supermoves limited to (free cells + 1) x
    2^(empty columns), Microsoft-compatible deal numbers 1-32000 with
    **Choose deal** (verified against deal #1).
  - **Spider**: 1, 2 or 4 suits; a row is dealt only when no column is empty;
    complete King-to-Ace runs of one suit go to the foundation by themselves.
    Face-down cards are drawn as thin edges and long columns squeeze to fit.
  - **Golf**: 7 columns of 5, play onto the waste one rank up or down;
    optional King-Ace wrap. Lost when the stock is out and nothing fits.
  - **Pyramid**: remove pairs adding up to 13 and lone Kings; 1, 2, 3 or
    unlimited passes through the stock. Covered cards are greyed out.
- **Statistics**: games played and won per game (Spider per suit count).
- A lost Golf or Pyramid game offers Undo next to New game.

### Changed
- The title bar shows the game being played ("Klondike" rather than
  "Solitaire").
- The status line's "Draw:" shows the draw count of the game in progress,
  which may differ from the setting for a resumed game.
- Card drawing moved to a shared widget base; a Klondike column longer than
  13 cards now squeezes instead of running past the board.

### Compatibility
- Klondike saves from earlier versions (no game tag) still load, under the
  same settings key.

## [1.1.0] - 2026-10-30

### Changed
- Redesigned play screen: Undo and Auto-complete moved from the title-bar
  menu to a full-width action bar under the board, since they are used during
  play. The cards are as large as the room allows while still fitting a full
  13-card column.
- The title-bar menu shows "Draw: 1" / "Draw: 3" (was "Draw 1"), in the same
  order as every other game: New game, Draw, Rules.
- The status line reads "Draw: 1 · Moves: 42 · Foundations: 12/52" and wraps
  in landscape instead of being cut off.
- A selected card gets a thick black outline (a light grey one read as
  thinner than the edge of an unselected card).
- The rules now mention double-tap to send a card to its foundation, Undo and
  Auto-complete.
- Once the game is won, the action bar shows "New game" in place of Undo and
  Auto-complete.

### Fixed
- Card labels were sized from the card width and then scaled again for the
  screen's DPI; the rank now fits the strip left visible on a fanned card on
  every screen.

## [1.0.13] - 2026-10-01

### Fixed
- Picks up game-common v1.5.0. Play statistics were recorded under a key no
  tool could match: `ReaderUI`/`FileManager:registerModule()` rewrite a plugin
  instance's `name` to `reader<id>` / `filemanager<id>` right after it is
  built, so this game's sessions were split across two rows and neither
  carried its plugin id. Rows written under the old keys are merged back on
  first read. The same release brings the `stopPlugin()` /
  `deletePluginSettings()` hooks KOReader 2026.07 calls when a plugin is
  deleted from the device (PR #15240).

  No change to this plugin's own code -- it inherits all of it from the
  shared library.

## [1.0.12] - 2026-08-05

### Added
- Add ES and DE translations

### Changed
- Add issue/PR templates and CONTRIBUTING.md

## [1.0.11] - 2026-08-04

### Changed
- Symlink common/ to shared game-common (identical content)

### Fixed
- Clamp status text to available width

## [1.0.9] - 2026-07-31

### Fixed
- Shrink and split corner rank/suit labels, unify centered suit glyph size

## [1.0.8] - 2026-07-29

### Fixed
- Grow tableau widget to fit the worst-case 13-card fan; shrink stock/waste/foundation suit glyph

## [1.0.7] - 2026-07-29

### Fixed
- Drop deprecated name field from _meta.lua

## [1.0.4] - 2026-07-28

### Changed
- Add GPL-3.0 LICENSE
- Add README

## [1.0.1] - 2026-07-21

### Added
- Taller landscape board, double-tap to foundation, red/black clarity
