-- Enhanced DarkRP Rank System - Configuration
-- lua/enhanced_ranks/shared/sh_config.lua

ENHANCED_RANKS = ENHANCED_RANKS or {}
ENHANCED_RANKS.Config = {}

-- ════════════════════════════════════════════
-- GENERAL SETTINGS
-- ════════════════════════════════════════════

ENHANCED_RANKS.Config.Debug = false -- Enable debug messages
ENHANCED_RANKS.Config.Version = "2.0.0"

-- ════════════════════════════════════════════
-- DATABASE SETTINGS
-- ════════════════════════════════════════════

ENHANCED_RANKS.Config.UseMySQL = false -- Set to true to use MySQL instead of JSON
ENHANCED_RANKS.Config.SaveInterval = 300 -- Auto-save interval in seconds (5 minutes)

-- ════════════════════════════════════════════
-- XP SYSTEM SETTINGS
-- ════════════════════════════════════════════

ENHANCED_RANKS.Config.EnableXP = true -- Enable XP system
ENHANCED_RANKS.Config.XPOnKill = 10 -- XP gained per kill
ENHANCED_RANKS.Config.XPOnDeath = -5 -- XP lost on death (set to 0 to disable)
ENHANCED_RANKS.Config.XPPerMinute = 2 -- XP gained per minute of playtime
ENHANCED_RANKS.Config.XPOnArrest = 15 -- XP for successful arrest (police only)
ENHANCED_RANKS.Config.XPOnHeal = 5 -- XP for healing someone (medic only)

-- ════════════════════════════════════════════
-- AUTO-PROMOTION SETTINGS
-- ════════════════════════════════════════════

ENHANCED_RANKS.Config.EnableAutoPromotion = true -- Enable automatic promotions
ENHANCED_RANKS.Config.AutoPromoteByXP = true -- Auto-promote when XP threshold reached
ENHANCED_RANKS.Config.AutoPromoteByTime = false -- Auto-promote based on playtime
ENHANCED_RANKS.Config.AutoPromoteInterval = 60 -- Check interval in seconds

-- ════════════════════════════════════════════
-- VISUAL SETTINGS
-- ════════════════════════════════════════════

ENHANCED_RANKS.Config.ShowRankInChat = true -- Show rank prefix in chat
ENHANCED_RANKS.Config.ShowRankPrefixes = true -- Enable rank prefixes
ENHANCED_RANKS.Config.Show3DRanks = true -- Show rank above player head
ENHANCED_RANKS.Config.ShowRankInPlayerNames = false -- Add rank to player names
ENHANCED_RANKS.Config.ShowRankOnScoreboard = true -- Show ranks on scoreboard

-- ════════════════════════════════════════════
-- PERMISSION SETTINGS
-- ════════════════════════════════════════════

ENHANCED_RANKS.Config.RequireRankToPromote = true -- Must have rank to promote others
ENHANCED_RANKS.Config.MinRankToPromote = 3 -- Minimum rank to promote (0-indexed, so 3 = Rank 4)
ENHANCED_RANKS.Config.SuperAdminBypass = true -- Superadmins bypass all restrictions

-- ════════════════════════════════════════════
-- RANK CONFIGURATIONS
-- ════════════════════════════════════════════

ENHANCED_RANKS.Config.Ranks = {}

-- Example: Police Ranks
ENHANCED_RANKS.Config.Ranks[TEAM_POLICE] = {
    {
        name = "Cadet",
        color = Color(150, 150, 150),
        prefix = "[Cadet]",
        salary_multiplier = 1.0,
        xp_required = 0,
        permissions = {}
    },
    {
        name = "Officer",
        color = Color(100, 150, 255),
        prefix = "[Officer]",
        salary_multiplier = 1.2,
        xp_required = 100,
        permissions = {}
    },
    {
        name = "Corporal",
        color = Color(100, 200, 255),
        prefix = "[Cpl.]",
        salary_multiplier = 1.4,
        xp_required = 300,
        permissions = {}
    },
    {
        name = "Sergeant",
        color = Color(100, 255, 150),
        prefix = "[Sgt.]",
        salary_multiplier = 1.6,
        xp_required = 750,
        permissions = {"arrest_priority"}
    },
    {
        name = "Lieutenant",
        color = Color(255, 200, 100),
        prefix = "[Lt.]",
        salary_multiplier = 2.0,
        xp_required = 1500,
        permissions = {"arrest_priority", "command_squad"}
    },
    {
        name = "Captain",
        color = Color(255, 150, 50),
        prefix = "[Cpt.]",
        salary_multiplier = 2.5,
        xp_required = 3000,
        permissions = {"arrest_priority", "command_squad", "unlock_armory"}
    },
    {
        name = "Chief",
        color = Color(255, 100, 100),
        prefix = "[Chief]",
        salary_multiplier = 3.0,
        xp_required = 5000,
        permissions = {"arrest_priority", "command_squad", "unlock_armory", "warrant_anyone"}
    }
}

-- Example: Medic Ranks
ENHANCED_RANKS.Config.Ranks[TEAM_MEDIC] = {
    {
        name = "Intern",
        color = Color(200, 200, 200),
        prefix = "[Intern]",
        salary_multiplier = 1.0,
        xp_required = 0
    },
    {
        name = "Paramedic",
        color = Color(100, 255, 255),
        prefix = "[Paramedic]",
        salary_multiplier = 1.3,
        xp_required = 200
    },
    {
        name = "Emergency Medical Technician",
        color = Color(100, 200, 255),
        prefix = "[EMT]",
        salary_multiplier = 1.6,
        xp_required = 600
    },
    {
        name = "Doctor",
        color = Color(255, 100, 255),
        prefix = "[Dr.]",
        salary_multiplier = 2.0,
        xp_required = 1500
    },
    {
        name = "Surgeon",
        color = Color(255, 50, 200),
        prefix = "[Surgeon]",
        salary_multiplier = 2.5,
        xp_required = 3000
    },
    {
        name = "Chief Medical Officer",
        color = Color(255, 50, 50),
        prefix = "[CMO]",
        salary_multiplier = 3.0,
        xp_required = 5000
    }
}

-- Example: Gun Dealer Ranks
ENHANCED_RANKS.Config.Ranks[TEAM_GUN] = {
    {
        name = "Arms Dealer Trainee",
        color = Color(180, 180, 180),
        prefix = "[Trainee]",
        salary_multiplier = 1.0,
        xp_required = 0
    },
    {
        name = "Licensed Gun Dealer",
        color = Color(150, 150, 255),
        prefix = "[Dealer]",
        salary_multiplier = 1.3,
        xp_required = 150
    },
    {
        name = "Weapons Specialist",
        color = Color(200, 150, 255),
        prefix = "[Specialist]",
        salary_multiplier = 1.7,
        xp_required = 500
    },
    {
        name = "Master Arms Dealer",
        color = Color(255, 150, 100),
        prefix = "[Master]",
        salary_multiplier = 2.2,
        xp_required = 1200
    },
    {
        name = "Black Market Kingpin",
        color = Color(255, 50, 50),
        prefix = "[Kingpin]",
        salary_multiplier = 3.0,
        xp_required = 3000
    }
}

-- Example: Gangster Ranks
ENHANCED_RANKS.Config.Ranks[TEAM_GANG] = {
    {
        name = "Street Thug",
        color = Color(150, 150, 150),
        prefix = "[Thug]",
        salary_multiplier = 1.0,
        xp_required = 0
    },
    {
        name = "Enforcer",
        color = Color(200, 100, 100),
        prefix = "[Enforcer]",
        salary_multiplier = 1.4,
        xp_required = 250
    },
    {
        name = "Hitman",
        color = Color(255, 100, 100),
        prefix = "[Hitman]",
        salary_multiplier = 1.8,
        xp_required = 800
    },
    {
        name = "Underboss",
        color = Color(255, 150, 50),
        prefix = "[Underboss]",
        salary_multiplier = 2.3,
        xp_required = 2000
    },
    {
        name = "Crime Boss",
        color = Color(200, 0, 0),
        prefix = "[Boss]",
        salary_multiplier = 3.5,
        xp_required = 5000
    }
}

-- ════════════════════════════════════════════
-- NOTIFICATION MESSAGES
-- ════════════════════════════════════════════

ENHANCED_RANKS.Config.Messages = {
    Promoted = "You have been promoted to %s!",
    Demoted = "You have been demoted to %s.",
    PromotedOther = "%s has been promoted to %s by %s",
    DemotedOther = "%s has been demoted to %s by %s",
    RankSet = "Your rank has been set to %s by %s",
    XPGained = "+%d XP (%s)",
    MaxRank = "Player is already at maximum rank!",
    MinRank = "Player is already at minimum rank!",
    NoPermission = "You don't have permission to do that!",
    InvalidRank = "Invalid rank specified!",
    AutoPromoted = "Congratulations! You've been automatically promoted to %s!",
    RankReset = "Your rank has been reset by %s",
}

-- ════════════════════════════════════════════
-- SALARY MULTIPLIER APPLICATION
-- ════════════════════════════════════════════

ENHANCED_RANKS.Config.ApplySalaryMultiplier = true -- Apply salary multipliers

-- ════════════════════════════════════════════
-- RANK LOSS ON JOB CHANGE
-- ════════════════════════════════════════════

ENHANCED_RANKS.Config.KeepRankOnJobChange = true -- Keep rank when changing to same job
ENHANCED_RANKS.Config.ResetRankOnJobChange = false -- Reset rank to 0 on job change

-- ════════════════════════════════════════════
-- PLAYTIME TRACKING
-- ════════════════════════════════════════════

ENHANCED_RANKS.Config.TrackPlaytime = true -- Track playtime per rank
ENHANCED_RANKS.Config.PlaytimeUpdateInterval = 60 -- Update playtime every X seconds

-- ════════════════════════════════════════════
-- CUSTOM HOOKS
-- ════════════════════════════════════════════

-- You can add custom functions here that run on rank change
ENHANCED_RANKS.Config.OnPlayerPromoted = function(ply, oldRank, newRank)
    -- Custom code when player is promoted
    -- Example: Give player a reward
    -- if newRank == 5 then
    --     ply:Give("weapon_special")
    -- end
end

ENHANCED_RANKS.Config.OnPlayerDemoted = function(ply, oldRank, newRank)
    -- Custom code when player is demoted
end

-- ════════════════════════════════════════════
-- TEAM ALIASES (Optional)
-- ════════════════════════════════════════════

-- If you want to use the same ranks for multiple teams
ENHANCED_RANKS.Config.TeamAliases = {
    -- [TEAM_CHIEF] = TEAM_POLICE, -- Chief uses same ranks as police
    -- [TEAM_SWAT] = TEAM_POLICE,  -- SWAT uses same ranks as police
}

-- ════════════════════════════════════════════
-- ADVANCED SETTINGS
-- ════════════════════════════════════════════

ENHANCED_RANKS.Config.SyncInterval = 30 -- Network sync interval in seconds
ENHANCED_RANKS.Config.MaxHistoryEntries = 50 -- Max history entries per player
ENHANCED_RANKS.Config.EnableRankHistory = true -- Track rank change history

print("[Enhanced Ranks] Configuration loaded")