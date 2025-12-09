-- Enhanced DarkRP Rank System - Database
-- lua/enhanced_ranks/server/sv_database.lua

-- ════════════════════════════════════════════
-- MYSQL CONFIGURATION
-- ════════════════════════════════════════════

ENHANCED_RANKS.MySQL = {
    host = "localhost",
    port = 3306,
    database = "gmod",
    username = "root",
    password = ""
}

-- ════════════════════════════════════════════
-- DATABASE INITIALIZATION
-- ════════════════════════════════════════════

if ENHANCED_RANKS.Config.UseMySQL then
    require("mysqloo")
    
    ENHANCED_RANKS.Database = mysqloo.connect(
        ENHANCED_RANKS.MySQL.host,
        ENHANCED_RANKS.MySQL.username,
        ENHANCED_RANKS.MySQL.password,
        ENHANCED_RANKS.MySQL.database,
        ENHANCED_RANKS.MySQL.port
    )
    
    function ENHANCED_RANKS.Database:onConnected()
        print("[Enhanced Ranks] Connected to MySQL database")
        ENHANCED_RANKS:CreateTables()
    end
    
    function ENHANCED_RANKS.Database:onConnectionFailed(err)
        ErrorNoHalt("[Enhanced Ranks] MySQL connection failed: " .. err .. "\n")
        ErrorNoHalt("[Enhanced Ranks] Falling back to JSON storage\n")
        ENHANCED_RANKS.Config.UseMySQL = false
    end
    
    ENHANCED_RANKS.Database:connect()
end

-- ════════════════════════════════════════════
-- CREATE TABLES
-- ════════════════════════════════════════════

function ENHANCED_RANKS:CreateTables()
    if not self.Config.UseMySQL or not self.Database then return end
    
    local query = self.Database:query([[
        CREATE TABLE IF NOT EXISTS enhanced_ranks_players (
            steamid64 VARCHAR(20) NOT NULL,
            team INT NOT NULL,
            rank INT DEFAULT 0,
            xp INT DEFAULT 0,
            playtime INT DEFAULT 0,
            last_seen INT,
            total_promotions INT DEFAULT 0,
            total_demotions INT DEFAULT 0,
            join_time INT,
            PRIMARY KEY (steamid64, team),
            INDEX idx_steamid (steamid64),
            INDEX idx_team (team)
        )
    ]])
    
    query.onSuccess = function()
        print("[Enhanced Ranks] Player table created/verified")
    end
    
    query.onError = function(q, err)
        ErrorNoHalt("[Enhanced Ranks] Table creation error: " .. err .. "\n")
    end
    
    query:start()
    
    -- Create history table
    local historyQuery = self.Database:query([[
        CREATE TABLE IF NOT EXISTS enhanced_ranks_history (
            id INT AUTO_INCREMENT PRIMARY KEY,
            steamid64 VARCHAR(20) NOT NULL,
            team INT NOT NULL,
            action VARCHAR(20) NOT NULL,
            old_rank INT,
            new_rank INT,
            by_steamid64 VARCHAR(20),
            reason TEXT,
            timestamp INT,
            INDEX idx_steamid (steamid64),
            INDEX idx_timestamp (timestamp)
        )
    ]])
    
    historyQuery.onSuccess = function()
        print("[Enhanced Ranks] History table created/verified")
    end
    
    historyQuery:start()
end

-- ════════════════════════════════════════════
-- SAVE PLAYER DATA
-- ════════════════════════════════════════════

function ENHANCED_RANKS:SavePlayerData(ply)
    if not self:ValidatePlayer(ply) then return end
    
    local data = self:GetPlayerData(ply)
    if not data then return end
    
    local sid64 = ply:SteamID64()
    local team = ply:Team()
    
    if self.Config.UseMySQL and self.Database then
        self:SaveToMySQL(sid64, team, data)
    else
        self:SaveToJSON()
    end
end

function ENHANCED_RANKS:SaveToMySQL(sid64, team, data)
    if not self.Database then return end
    
    local query = self.Database:prepare([[
        INSERT INTO enhanced_ranks_players 
        (steamid64, team, rank, xp, playtime, last_seen, total_promotions, total_demotions, join_time)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
        ON DUPLICATE KEY UPDATE
        rank = VALUES(rank),
        xp = VALUES(xp),
        playtime = VALUES(playtime),
        last_seen = VALUES(last_seen),
        total_promotions = VALUES(total_promotions),
        total_demotions = VALUES(total_demotions)
    ]])
    
    query:setString(1, sid64)
    query:setNumber(2, team)
    query:setNumber(3, data.rank or 0)
    query:setNumber(4, data.xp or 0)
    query:setNumber(5, data.playtime or 0)
    query:setNumber(6, os.time())
    query:setNumber(7, data.total_promotions or 0)
    query:setNumber(8, data.total_demotions or 0)
    query:setNumber(9, data.join_time or os.time())
    
    query.onError = function(q, err)
        ErrorNoHalt("[Enhanced Ranks] MySQL save error: " .. err .. "\n")
    end
    
    query:start()
end

function ENHANCED_RANKS:SaveToJSON()
    if not file.Exists("enhanced_ranks", "DATA") then
        file.CreateDir("enhanced_ranks")
    end
    
    local jsonData = util.TableToJSON(self.PlayerData, true)
    file.Write("enhanced_ranks/player_data.json", jsonData)
end

-- ════════════════════════════════════════════
-- LOAD PLAYER DATA
-- ════════════════════════════════════════════

function ENHANCED_RANKS:LoadPlayerData(ply)
    if not self:ValidatePlayer(ply) then return end
    
    local sid64 = ply:SteamID64()
    local team = ply:Team()
    
    if self.Config.UseMySQL and self.Database then
        self:LoadFromMySQL(ply, sid64, team)
    else
        self:LoadFromJSON()
        self:InitPlayerData(ply)
    end
end

function ENHANCED_RANKS:LoadFromMySQL(ply, sid64, team)
    if not self.Database then return end
    
    local query = self.Database:prepare([[
        SELECT * FROM enhanced_ranks_players 
        WHERE steamid64 = ? AND team = ?
    ]])
    
    query:setString(1, sid64)
    query:setNumber(2, team)
    
    query.onSuccess = function(q, data)
        if data and #data > 0 then
            local row = data[1]
            
            if not self.PlayerData[team] then
                self.PlayerData[team] = {}
            end
            
            self.PlayerData[team][sid64] = {
                rank = tonumber(row.rank) or 0,
                xp = tonumber(row.xp) or 0,
                playtime = tonumber(row.playtime) or 0,
                last_seen = tonumber(row.last_seen) or os.time(),
                total_promotions = tonumber(row.total_promotions) or 0,
                total_demotions = tonumber(row.total_demotions) or 0,
                join_time = tonumber(row.join_time) or os.time()
            }
            
            self:Log("Loaded data for", ply:Nick(), "from MySQL")
        else
            self:InitPlayerData(ply)
        end
        
        self:SyncAllData(ply)
    end
    
    query.onError = function(q, err)
        ErrorNoHalt("[Enhanced Ranks] MySQL load error: " .. err .. "\n")
        self:InitPlayerData(ply)
    end
    
    query:start()
end

function ENHANCED_RANKS:LoadFromJSON()
    if not file.Exists("enhanced_ranks/player_data.json", "DATA") then
        self.PlayerData = {}
        return
    end
    
    local jsonData = file.Read("enhanced_ranks/player_data.json", "DATA")
    if jsonData then
        self.PlayerData = util.JSONToTable(jsonData) or {}
        self:Log("Loaded player data from JSON")
    end
end

-- ════════════════════════════════════════════
-- SAVE/LOAD RANK HISTORY
-- ════════════════════════════════════════════

function ENHANCED_RANKS:SaveRankHistory()
    if self.Config.UseMySQL and self.Database then
        -- History is saved in real-time with MySQL
        return
    end
    
    if not file.Exists("enhanced_ranks", "DATA") then
        file.CreateDir("enhanced_ranks")
    end
    
    local jsonData = util.TableToJSON(self.RankHistory, true)
    file.Write("enhanced_ranks/rank_history.json", jsonData)
end

function ENHANCED_RANKS:LoadRankHistory()
    if self.Config.UseMySQL and self.Database then
        -- Load from MySQL
        return
    end
    
    if not file.Exists("enhanced_ranks/rank_history.json", "DATA") then
        self.RankHistory = {}
        return
    end
    
    local jsonData = file.Read("enhanced_ranks/rank_history.json", "DATA")
    if jsonData then
        self.RankHistory = util.JSONToTable(jsonData) or {}
        self:Log("Loaded rank history from JSON")
    end
end

-- ════════════════════════════════════════════
-- MYSQL HISTORY FUNCTIONS
-- ════════════════════════════════════════════

function ENHANCED_RANKS:AddRankHistoryMySQL(ply, action, oldRank, newRank, by, reason)
    if not self.Config.UseMySQL or not self.Database then return end
    if not self:ValidatePlayer(ply) then return end
    
    local query = self.Database:prepare([[
        INSERT INTO enhanced_ranks_history 
        (steamid64, team, action, old_rank, new_rank, by_steamid64, reason, timestamp)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?)
    ]])
    
    query:setString(1, ply:SteamID64())
    query:setNumber(2, ply:Team())
    query:setString(3, action)
    query:setNumber(4, oldRank)
    query:setNumber(5, newRank)
    query:setString(6, IsValid(by) and by:SteamID64() or "System")
    query:setString(7, reason or "No reason specified")
    query:setNumber(8, os.time())
    
    query.onError = function(q, err)
        ErrorNoHalt("[Enhanced Ranks] History save error: " .. err .. "\n")
    end
    
    query:start()
end

-- ════════════════════════════════════════════
-- INITIALIZE ON LOAD
-- ════════════════════════════════════════════

if not ENHANCED_RANKS.Config.UseMySQL then
    ENHANCED_RANKS:LoadFromJSON()
    ENHANCED_RANKS:LoadRankHistory()
end

print("[Enhanced Ranks] Database system loaded")