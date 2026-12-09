-- Daily Challenge (a FreeCell deal of the day), the Hint button (one legal
-- move per variant, outlined, not played) and the records hook
-- (solveRecord: daily and assisted). The boards and hints.lua are tested
-- directly; the screen runs on permissive stubs for KOReader's UI, with
-- game-common's real daily_seed and puzzle_stats.
local DIR = debug.getinfo(1, "S").source:sub(2):match("(.*[/\\])") or "./"

package.preload["gettext"] = function()
    return setmetatable({}, { __call = function(_, s) return s end })
end
package.path = DIR .. "common/?.lua;" .. DIR .. "?.lua;" .. package.path

local function snapshot(board)
    local saved_sel = board.selected
    board.selected = nil
    local data = board:serialize()
    board.selected = saved_sel
    local function dump(v)
        if type(v) ~= "table" then return tostring(v) end
        local keys = {}
        for k in pairs(v) do keys[#keys + 1] = k end
        table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
        local out = {}
        for _, k in ipairs(keys) do out[#out + 1] = tostring(k) .. "=" .. dump(v[k]) end
        return "{" .. table.concat(out, ",") .. "}"
    end
    return dump(data)
end

-- Results of a move actually played (not "invalid", "selected"...).
local PLAYED = { moved = true, won = true, lost = true, drew = true, recycled = true }

describe("Solitaire daily deal", function()
    local DailySeed, FreeCell, real_today

    setup(function()
        DailySeed = require("daily_seed")
        FreeCell = dofile(DIR .. "freecell_board.lua")
        real_today = DailySeed.today
    end)
    after_each(function() DailySeed.today = real_today end)

    local function dealOn(day)
        DailySeed.today = function() return day end
        local b = FreeCell:new()
        b:resetDaily()
        return b
    end

    it("is the same deal all day and another one the next day", function()
        local seen = {}
        for day = 2026340, 2026349 do
            local a, b = dealOn(day), dealOn(day)
            assert.are.equal(a.deal, b.deal)
            assert.are.equal(day, a.daily)
            assert.are_not.equal(FreeCell.UNWINNABLE_DEAL, a.deal)
            seen[a.deal] = true
        end
        local n = 0
        for _ in pairs(seen) do n = n + 1 end
        assert.is_true(n >= 9)
    end)

    it("does not depend on math.random's state before it", function()
        math.randomseed(1)
        local a = dealOn(2026343)
        math.randomseed(999)
        local b = dealOn(2026343)
        assert.are.equal(a.deal, b.deal)
    end)

    it("keeps its day through a save, and a new deal is no longer daily", function()
        local a = dealOn(2026343)
        local b = FreeCell:new()
        assert.is_true(b:load(a:serialize()))
        assert.are.equal(2026343, b.daily)
        b:reset()
        assert.is_nil(b.daily)
    end)
end)

describe("Solitaire hints", function()
    local Hints, Boards

    setup(function()
        Hints = dofile(DIR .. "hints.lua")
        Boards = {
            klondike = function() return dofile(DIR .. "board.lua"):new{ draw_count = 1 } end,
            freecell = function() return dofile(DIR .. "freecell_board.lua"):new() end,
            spider   = function() return dofile(DIR .. "spider_board.lua"):new{ suits = 2 } end,
            golf     = function() return dofile(DIR .. "golf_board.lua"):new{ wrap = false } end,
            pyramid  = function() return dofile(DIR .. "pyramid_board.lua"):new{ passes = 3 } end,
        }
    end)

    for _, variant in ipairs({ "klondike", "freecell", "spider", "golf", "pyramid" }) do
        it(variant .. ": every hint is a legal move, and finding it changes nothing", function()
            local played = 0
            for seed = 1, 4 do
                math.randomseed(seed)
                local b = Boards[variant]()
                -- Follow the hints for a while: each one is checked on the
                -- way, from the opening to positions deep into the game.
                for _step = 1, 60 do
                    if b.status ~= "playing" then break end
                    local before = snapshot(b)
                    local move = Hints.find(variant, b)
                    if not move then break end
                    assert.are.equal(before, snapshot(b))
                    local result = Hints.play(variant, b, move)
                    assert.is_true(PLAYED[result] == true,
                        variant .. " seed " .. seed .. ": " .. move.kind .. " gave " .. tostring(result))
                    played = played + 1
                end
            end
            assert.is_true(played >= 40, variant .. ": only " .. played .. " hints followed")
        end)
    end

    it("klondike: a card home comes first and names the card", function()
        local b = Boards.klondike()
        for p = 1, 7 do b.tableau[p] = {} end
        b.stock, b.waste = {}, {}
        b.foundations = { S = 0, H = 0, D = 0, C = 0 }
        b.tableau[3] = { { rank = 5, suit = "C", up = false }, { rank = 1, suit = "H", up = true } }
        local move = Hints.find("klondike", b)
        assert.are.equal("foundation", move.kind)
        assert.are.same({ zone = "tableau", pile = 3, idx = 2 }, move.from)
        assert.are.equal("A♡", Hints.label(move.card))
    end)

    it("says nothing can be played when nothing can", function()
        local G = dofile(DIR .. "golf_board.lua")
        local b = G:new{ wrap = false }
        b.stock = {}
        b.waste = { { rank = 5, suit = "S", up = true } }
        for p = 1, 7 do b.tableau[p] = { { rank = 10, suit = "H", up = true } } end
        assert.is_nil(Hints.find("golf", b))

        local K = Boards.klondike()
        for p = 1, 7 do K.tableau[p] = { { rank = 13 - p, suit = "S", up = true } } end
        K.stock, K.waste = {}, {}
        K.foundations = { S = 0, H = 0, D = 0, C = 0 }
        assert.is_nil(Hints.find("klondike", K))
    end)

    it("golf: a tap clears the outline a hint left", function()
        math.randomseed(3)
        local b = Boards.golf()
        b.selected = { zone = "tableau", pile = 1 }
        b:tap("stock")
        assert.is_nil(b.selected)
    end)
end)

-- ---------------------------------------------------------------------------
-- The screen
-- ---------------------------------------------------------------------------

local Stub
Stub = setmetatable({}, {
    __index = function() return Stub end,
    __newindex = function() end,
    __call = function(_, a, b)
        local o = (a ~= Stub and type(a) == "table" and a) or (type(b) == "table" and b) or nil
        if o and getmetatable(o) == nil then return setmetatable(o, { __index = Stub }) end
        return o or Stub
    end,
    __add = function() return 0 end, __sub = function() return 0 end,
    __mul = function() return 0 end, __div = function() return 0 end,
    __unm = function() return 0 end,
    __lt = function() return false end, __le = function() return true end,
    __concat = function() return "" end, __len = function() return 0 end,
})

describe("Solitaire screen: Daily Challenge, Hint, records", function()
    local saved = {}
    local stats_rows, DailySeed, PuzzleStats, real_today

    setup(function()
        saved.path = package.path
        saved.loaded = {}
        for k, v in pairs(package.loaded) do saved.loaded[k] = v end
        saved.preload = {}
        for k, v in pairs(package.preload) do saved.preload[k] = v end
        package.preload["i18n"] = function()
            return setmetatable({ lang = function() return "en" end, extend = function() end },
                { __call = function(_, s) return s end })
        end
        package.preload["ffi/util"] = function()
            return { template = function(s, ...)
                local args = { ... }
                return (tostring(s):gsub("%%(%d)", function(n) return tostring(args[tonumber(n)]) end))
            end }
        end
        package.loaded["stats_exporter"] = {
            get = function(_, id) return stats_rows[id] end,
            record = function(_, id, data)
                local row = stats_rows[id] or {}
                for k, v in pairs(data) do row[k] = v end
                stats_rows[id] = row
            end,
        }
        PuzzleStats = require("puzzle_stats")
        DailySeed = require("daily_seed")
        real_today = DailySeed.today
        package.preload["screen_base"] = function()
            local SB = {}
            SB.extend = function(self, o) o = o or {}; o.__index = o; return setmetatable(o, { __index = self }) end
            function SB:newPuzzle() PuzzleStats.newPuzzle(self) end
            function SB:markAssisted() PuzzleStats.markAssisted(self) end
            function SB:makeDailyButtonConfig() return { text = "Daily Challenge" } end
            function SB:joinStatus(...) return table.concat({ ... }, " · ") end
            return setmetatable(SB, { __index = function() return Stub end })
        end
        saved.searcher = function(name)
            if name:match("^ui/") or name:match("^ffi/") or name == "device"
                    or name == "menu_helper" then
                return function() return Stub end, name
            end
            return nil
        end
        local searchers = package.searchers or package.loaders
        table.insert(searchers, 2, saved.searcher)
    end)

    teardown(function()
        local searchers = package.searchers or package.loaders
        for i = #searchers, 1, -1 do
            if searchers[i] == saved.searcher then table.remove(searchers, i) end
        end
        for k in pairs(package.loaded) do package.loaded[k] = saved.loaded[k] end
        for k, v in pairs(saved.loaded) do package.loaded[k] = v end
        for k in pairs(package.preload) do package.preload[k] = saved.preload[k] end
        package.path = saved.path
    end)

    before_each(function() stats_rows = {} end)
    after_each(function() DailySeed.today = real_today end)

    local function newScreen(store)
        store = store or {}
        local plugin = {
            launch_mode = "solo",
            getPluginId = function() return "solitaire" end,
            ensureSettings = function() end,
            settings = {
                readSetting = function(_, k) return store[k] end,
                saveSetting = function(_, k, v) store[k] = v end,
                delSetting  = function(_, k) store[k] = nil end,
            },
            getSetting  = function(_, k, d) if store[k] == nil then return d end return store[k] end,
            saveSetting = function(_, k, v) store[k] = v end,
            loadState   = function(_, k) return store[k or "state"] end,
            saveState   = function(_, d, k) store[k or "state"] = d end,
        }
        local Screen = dofile(DIR .. "screen.lua")
        local s = setmetatable({ plugin = plugin }, { __index = Screen })
        s.board_widget = { refresh = function() end }
        for _i, m in ipairs({ "_rebuild", "buildLayout", "refreshActionBar", "showMessage" }) do
            s[m] = function() end
        end
        s.updateStatus = function(self, msg)
            self.status = msg
            PuzzleStats.observe(self)
        end
        s:init()
        return s, store
    end

    -- Wins the FreeCell game on screen at once: every card home.
    local function win(s)
        local b = s.board
        for p = 1, #b.tableau do b.tableau[p] = {} end
        for i = 1, #b.cells do b.cells[i] = false end
        b.foundations = { S = 13, H = 13, D = 13, C = 13 }
        b.status = "won"
        s:updateStatus()
    end

    it("deals today's FreeCell deal, resumes it instead of dealing it again", function()
        DailySeed.today = function() return 2026343 end
        local s, store = newScreen()
        assert.are.equal("klondike", s.variant)
        s:onDailyGame()
        assert.are.equal("freecell", s.variant)
        assert.are.equal("freecell", store.variant)
        assert.are.equal(2026343, s.board.daily)
        local deal = s.board.deal
        -- A move, then another game, then the Daily Challenge again.
        s.board.cells[1] = table.remove(s.board.tableau[1])
        s:_save()
        s:onNewGame()
        assert.is_nil(s.board.daily)
        s:onDailyGame()
        assert.are.equal(deal, s.board.deal)
        assert.is_truthy(s.board.cells[1])
        -- The next day: a new deal.
        DailySeed.today = function() return 2026344 end
        s:onDailyGame()
        assert.are.equal(2026344, s.board.daily)
        assert.is_false(s.board.cells[1])
    end)

    it("a Daily Challenge won is reported with its day, once", function()
        DailySeed.today = function() return 2026343 end
        local s = newScreen()
        s:onDailyGame()
        s:updateStatus()
        win(s)
        local rec = s:solveRecord()
        assert.are.equal(PuzzleStats.dayOfSeed(2026343), rec.daily)
        assert.is_false(rec.assisted)
        assert.are.equal("FreeCell", rec.size)
        assert.are.equal(PuzzleStats.dayOfSeed(2026343), stats_rows.solitaire.daily_day)
        assert.are.equal(1, PuzzleStats.get(s.plugin).daily)
    end)

    it("a hint outlines a move without playing it, and the win is assisted", function()
        local s = newScreen()
        local before = snapshot(s.board)
        s:onHint()
        assert.is_truthy(s.status:find("^Hint: "))
        assert.are.equal(before, snapshot(s.board))
        assert.are.equal(1, s.hints_used)
        s:onNewGame()
        assert.are.equal(0, s.hints_used)
        -- FreeCell, hint, then a win: not counted.
        s:switchVariant("freecell")
        s:updateStatus()
        s:onHint()
        assert.is_truthy(s.board.selected)
        win(s)
        assert.is_true(s:solveRecord().assisted)
        assert.is_nil(PuzzleStats.get(s.plugin).solved)
    end)

    it("switching back to a variant won before does not count it again", function()
        local s = newScreen()
        s:switchVariant("freecell")
        s:updateStatus()
        win(s)
        assert.are.equal(1, PuzzleStats.get(s.plugin).solved)
        s:switchVariant("golf")
        s:updateStatus()
        s:switchVariant("freecell")
        s:updateStatus()
        assert.are.equal(1, PuzzleStats.get(s.plugin).solved)
    end)

    it("a won game saved before the records existed is not counted when switched to", function()
        local s, store = newScreen()
        s:switchVariant("freecell")
        local b = s.board
        for p = 1, #b.tableau do b.tableau[p] = {} end
        b.foundations = { S = 13, H = 13, D = 13, C = 13 }
        b.status = "won"
        s:_save()
        store.puzzle_current_freecell = nil   -- never seen by the records
        s:switchVariant("golf")
        s:updateStatus()   -- golf in play: the records note "not solved"
        s:switchVariant("freecell")
        s:updateStatus()
        assert.is_nil(PuzzleStats.get(s.plugin).solved)
    end)
end)
