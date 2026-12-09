-- ---------------------------------------------------------------------------
-- Hints -- one legal move for the Hint button, per variant. Pure logic: no
-- UI, the boards are only read, never changed.
--
-- Hints.find(variant, board) returns a move, or nil when nothing can be
-- played (the screen then says so). A move is
--   { kind = ..., from = <selection>, to = <destination>, card, onto }
-- where `from` is what the player taps first (the screen shows it as the
-- board's selection, outlined like a card the player picked) and `to` the
-- tap that plays it; both use the zone/pile/idx arguments of board:tap().
-- Stock moves (draw, recycle, deal a row) have no `from`: their one tap is
-- `to`.
--
-- kinds: foundation, tableau (onto `onto`), empty (an empty column), cell,
-- draw, recycle, deal, waste (Golf: onto the waste), king, pair (Pyramid,
-- with `onto` the other card).
--
-- These are hints, not a solver: a legal move that does something (sends a
-- card home, turns a card over, empties a column, makes a same-suit run),
-- chosen in that order. Moves that only shuttle a run between two cards of
-- the same rank are left out.
-- ---------------------------------------------------------------------------

local Hints = {}

local RANK_LABELS = { [1] = "A", [11] = "J", [12] = "Q", [13] = "K" }
local SUIT_GLYPHS = { S = "♠", H = "♡", D = "♢", C = "♣" }   -- as card_widget.lua
local RED = { H = true, D = true }

-- "7♡", "K♠": how the cards read on screen.
function Hints.label(card)
    if not card then return "" end
    return (RANK_LABELS[card.rank] or tostring(card.rank)) .. (SUIT_GLYPHS[card.suit] or "?")
end

local function top(col) return col and col[#col] end

-- ---------------------------------------------------------------------------
-- Klondike (board.lua)
-- ---------------------------------------------------------------------------

local function klondike(b)
    -- 1. A card home: the waste's top, then each column's.
    local w = top(b.waste)
    if w and b:isValidFoundationMove(w, w.suit) then
        return { kind = "foundation", card = w, from = { zone = "waste" },
                 to = { zone = "foundation", pile = w.suit } }
    end
    for p = 1, 7 do
        local col = b.tableau[p]
        local c = top(col)
        if c and c.up and b:isValidFoundationMove(c, c.suit) then
            return { kind = "foundation", card = c, from = { zone = "tableau", pile = p, idx = #col },
                     to = { zone = "foundation", pile = c.suit } }
        end
    end
    -- 2. A column's whole face-up run onto another column, when that turns
    -- a card over or empties the column (a King already at the bottom of
    -- its column has nowhere better to be).
    for p = 1, 7 do
        local col = b.tableau[p]
        local f
        for i = 1, #col do
            if col[i].up then f = i break end
        end
        if f and b:getMovableRun(p, f) and (f > 1 or col[f].rank ~= 13) then
            for q = 1, 7 do
                if q ~= p and #b.tableau[q] > 0 and b:isValidTableauMove(col[f], q) then
                    return { kind = "tableau", card = col[f], onto = top(b.tableau[q]),
                             from = { zone = "tableau", pile = p, idx = f },
                             to = { zone = "tableau", pile = q } }
                end
            end
            if f > 1 and col[f].rank == 13 then
                for q = 1, 7 do
                    if #b.tableau[q] == 0 then
                        return { kind = "empty", card = col[f],
                                 from = { zone = "tableau", pile = p, idx = f },
                                 to = { zone = "tableau", pile = q } }
                    end
                end
            end
        end
    end
    -- 3. The waste's top onto a column.
    if w then
        for q = 1, 7 do
            if b:isValidTableauMove(w, q) then
                local dest = top(b.tableau[q])
                return { kind = dest and "tableau" or "empty", card = w, onto = dest,
                         from = { zone = "waste" }, to = { zone = "tableau", pile = q } }
            end
        end
    end
    -- 4. The stock.
    if #b.stock > 0 then return { kind = "draw", to = { zone = "stock" } } end
    if #b.waste > 0 then return { kind = "recycle", to = { zone = "stock" } } end
    return nil
end

-- ---------------------------------------------------------------------------
-- FreeCell (freecell_board.lua)
-- ---------------------------------------------------------------------------

local function freecell(b)
    local cols, cells = b.tableau, b.cells
    -- 1. A card home, from a free cell or a column.
    for i = 1, #cells do
        local c = cells[i]
        if c and b:fitsOnFoundation(c) then
            return { kind = "foundation", card = c, from = { zone = "cell", pile = i },
                     to = { zone = "foundation", pile = c.suit } }
        end
    end
    for p = 1, #cols do
        local c = top(cols[p])
        if c and b:fitsOnFoundation(c) then
            return { kind = "foundation", card = c, from = { zone = "tableau", pile = p, idx = #cols[p] },
                     to = { zone = "foundation", pile = c.suit } }
        end
    end
    -- 2. A column's run onto a column whose top takes it, room permitting.
    for p = 1, #cols do
        local col = cols[p]
        if #col > 0 then
            local base = b:runBase(p)
            local count = #col - base + 1
            for q = 1, #cols do
                if q ~= p and #cols[q] > 0 and b:fitsOnTableau(col[base], q)
                        and count <= b:maxRunLength(false) then
                    return { kind = "tableau", card = col[base], onto = top(cols[q]),
                             from = { zone = "tableau", pile = p, idx = base },
                             to = { zone = "tableau", pile = q } }
                end
            end
        end
    end
    -- 3. A free cell's card back onto a column.
    for i = 1, #cells do
        local c = cells[i]
        if c then
            for q = 1, #cols do
                if #cols[q] > 0 and b:fitsOnTableau(c, q) then
                    return { kind = "tableau", card = c, onto = top(cols[q]),
                             from = { zone = "cell", pile = i }, to = { zone = "tableau", pile = q } }
                end
            end
        end
    end
    local empty
    for q = 1, #cols do
        if #cols[q] == 0 then empty = q break end
    end
    -- 4. A run into an empty column, when that uncovers a card.
    if empty then
        for p = 1, #cols do
            local col = cols[p]
            local base = #col > 0 and b:runBase(p) or 0
            if base > 1 and #col - base + 1 <= b:maxRunLength(true) then
                return { kind = "empty", card = col[base],
                         from = { zone = "tableau", pile = p, idx = base },
                         to = { zone = "tableau", pile = empty } }
            end
        end
    end
    -- 5. Last resort: park a top card in a free cell (from a column that
    -- keeps cards under it), or a free cell's card in an empty column.
    for i = 1, #cells do
        if not cells[i] then
            for p = 1, #cols do
                if #cols[p] > 1 then
                    return { kind = "cell", card = top(cols[p]),
                             from = { zone = "tableau", pile = p, idx = #cols[p] },
                             to = { zone = "cell", pile = i } }
                end
            end
            break
        end
    end
    if empty then
        for i = 1, #cells do
            if cells[i] then
                return { kind = "empty", card = cells[i], from = { zone = "cell", pile = i },
                         to = { zone = "tableau", pile = empty } }
            end
        end
    end
    return nil
end

-- ---------------------------------------------------------------------------
-- Spider (spider_board.lua)
-- ---------------------------------------------------------------------------

local function spider(b)
    local cols = b.tableau
    -- 1. A column's movable run onto a card one rank higher: same suit
    -- first (it builds a run that will clear), then one that turns a card
    -- over or empties the column. A run already sitting on a card one rank
    -- higher only moves for a same-suit one.
    local best, best_score
    for p = 1, #cols do
        local col = cols[p]
        if #col > 0 then
            local base = b:runBase(p)
            local card = col[base]
            local parent = col[base - 1]
            local seated = parent and parent.up and parent.rank == card.rank + 1
            for q = 1, #cols do
                local dest = top(cols[q])
                if q ~= p and dest and b:fitsOn(card, q) then
                    local same = dest.suit == card.suit
                    if same or not seated then
                        local score = (same and 4 or 0)
                            + ((parent and not parent.up) and 2 or 0)
                            + (base == 1 and 1 or 0)
                        if not best or score > best_score then
                            best, best_score = { kind = "tableau", card = card, onto = dest,
                                from = { zone = "tableau", pile = p, idx = base },
                                to = { zone = "tableau", pile = q } }, score
                        end
                    end
                end
            end
        end
    end
    if best then return best end
    -- 2. A run into an empty column, when cards lie under it.
    local empty
    for q = 1, #cols do
        if #cols[q] == 0 then empty = q break end
    end
    if empty then
        for p = 1, #cols do
            local col = cols[p]
            local base = #col > 0 and b:runBase(p) or 0
            if base > 1 then
                return { kind = "empty", card = col[base],
                         from = { zone = "tableau", pile = p, idx = base },
                         to = { zone = "tableau", pile = empty } }
            end
        end
    end
    -- 3. A new row (only once every column holds a card).
    if b:dealsLeft() > 0 and not empty then
        return { kind = "deal", to = { zone = "stock" } }
    end
    return nil
end

-- ---------------------------------------------------------------------------
-- Golf (golf_board.lua)
-- ---------------------------------------------------------------------------

local function golf(b)
    for p = 1, #b.tableau do
        local c = top(b.tableau[p])
        if c and b:fitsOnWaste(c) then
            -- One tap plays it: `from` only outlines it, `to` is that tap.
            return { kind = "waste", card = c, onto = top(b.waste),
                     from = { zone = "tableau", pile = p }, to = { zone = "tableau", pile = p } }
        end
    end
    if #b.stock > 0 then return { kind = "draw", to = { zone = "stock" } } end
    return nil
end

-- ---------------------------------------------------------------------------
-- Pyramid (pyramid_board.lua)
-- ---------------------------------------------------------------------------

local function pyramid(b)
    local avail = b:availableCards()
    for _, a in ipairs(avail) do
        if a.card.rank == 13 then
            -- One tap removes a King.
            return { kind = "king", card = a.card, from = a.sel, to = a.sel }
        end
    end
    for i = 1, #avail do
        for j = i + 1, #avail do
            local x, y = avail[i], avail[j]
            if x.card.rank + y.card.rank == 13 then
                return { kind = "pair", card = x.card, onto = y.card, from = x.sel, to = y.sel }
            end
        end
    end
    if #b.stock > 0 then return { kind = "draw", to = { zone = "stock" } } end
    if b:canRecycle() then return { kind = "recycle", to = { zone = "stock" } } end
    return nil
end

local FIND = { klondike = klondike, freecell = freecell, spider = spider, golf = golf, pyramid = pyramid }

function Hints.find(variant, board)
    local f = FIND[variant]
    if not f or not board or board.status ~= "playing" then return nil end
    return f(board)
end

-- Plays `move` on `board` through its own tap() (the specs check with it
-- that every hint is legal). Returns the last tap's result.
function Hints.play(variant, board, move)
    board.selected = nil
    local to = move.to
    if move.from and not (variant == "golf" or move.kind == "king") then
        local r = board:tap(move.from.zone, move.from.pile, move.from.idx)
        if r ~= "selected" then return r end
    end
    return board:tap(to.zone, to.pile, to.idx)
end

Hints.RED = RED

return Hints
