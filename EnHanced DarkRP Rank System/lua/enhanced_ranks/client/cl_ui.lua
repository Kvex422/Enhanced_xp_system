-- Enhanced DarkRP Rank System - UI/Menu
-- lua/enhanced_ranks/client/cl_ui.lua

ENHANCED_RANKS.UI = ENHANCED_RANKS.UI or {}

-- ════════════════════════════════════════════
-- UI THEME COLORS
-- ════════════════════════════════════════════

local THEME = {
    Primary = Color(100, 150, 255),
    Secondary = Color(80, 120, 200),
    Background = Color(30, 30, 40),
    BackgroundLight = Color(40, 40, 50),
    Success = Color(100, 255, 150),
    Warning = Color(255, 200, 100),
    Danger = Color(255, 100, 100),
    Text = Color(255, 255, 255),
    TextDark = Color(180, 180, 180),
    Border = Color(60, 60, 70),
}

-- ════════════════════════════════════════════
-- CUSTOM UI ELEMENTS
-- ════════════════════════════════════════════

local PANEL = {}

function PANEL:Init()
    self:SetTitle("")
    self:SetDeleteOnClose(true)
    self:SetDraggable(true)
    self:ShowCloseButton(true)
    
    self.HeaderColor = THEME.Primary
end

function PANEL:Paint(w, h)
    -- Background
    draw.RoundedBox(8, 0, 0, w, h, THEME.Background)
    
    -- Header
    draw.RoundedBoxEx(8, 0, 0, w, 50, self.HeaderColor, true, true, false, false)
    
    -- Title
    draw.SimpleText(
        self:GetTitle(),
        "DermaLarge",
        15, 25,
        THEME.Text,
        TEXT_ALIGN_LEFT,
        TEXT_ALIGN_CENTER
    )
    
    -- Border
    surface.SetDrawColor(THEME.Border)
    surface.DrawOutlinedRect(0, 0, w, h, 2)
    
    return true
end

vgui.Register("EnhancedRanks_Frame", PANEL, "DFrame")

-- ════════════════════════════════════════════
-- CUSTOM BUTTON
-- ════════════════════════════════════════════

local BUTTON = {}

function BUTTON:Init()
    self.Color = THEME.Primary
    self.HoverColor = THEME.Secondary
    self.IsHovered = false
    self.AnimatedAlpha = 0
end

function BUTTON:Paint(w, h)
    local col = self.IsHovered and self.HoverColor or self.Color
    
    -- Smooth hover animation
    if self.IsHovered then
        self.AnimatedAlpha = Lerp(FrameTime() * 10, self.AnimatedAlpha, 255)
    else
        self.AnimatedAlpha = Lerp(FrameTime() * 10, self.AnimatedAlpha, 0)
    end
    
    -- Background
    draw.RoundedBox(6, 0, 0, w, h, col)
    
    -- Hover overlay
    if self.AnimatedAlpha > 0 then
        draw.RoundedBox(6, 0, 0, w, h, Color(255, 255, 255, self.AnimatedAlpha * 0.1))
    end
    
    -- Text
    draw.SimpleText(
        self:GetText(),
        "DermaDefault",
        w/2, h/2,
        THEME.Text,
        TEXT_ALIGN_CENTER,
        TEXT_ALIGN_CENTER
    )
    
    return true
end

function BUTTON:OnCursorEntered()
    self.IsHovered = true
end

function BUTTON:OnCursorExited()
    self.IsHovered = false
end

vgui.Register("EnhancedRanks_Button", BUTTON, "DButton")

-- ════════════════════════════════════════════
-- MAIN RANK MENU
-- ════════════════════════════════════════════

function ENHANCED_RANKS:OpenRankMenu(target, canPromote, canDemote)
    if IsValid(self.UI.RankMenu) then
        self.UI.RankMenu:Remove()
    end
    
    local frame = vgui.Create("EnhancedRanks_Frame")
    frame:SetSize(700, 500)
    frame:Center()
    frame:SetTitle("Rank Management - " .. target:Nick())
    frame:MakePopup()
    
    self.UI.RankMenu = frame
    
    -- Player Info Panel
    local infoPanel = vgui.Create("DPanel", frame)
    infoPanel:Dock(TOP)
    infoPanel:SetTall(120)
    infoPanel:DockMargin(10, 60, 10, 10)
    infoPanel.Paint = function(s, w, h)
        draw.RoundedBox(6, 0, 0, w, h, THEME.BackgroundLight)
    end
    
    -- Avatar
    local avatar = vgui.Create("AvatarImage", infoPanel)
    avatar:SetPos(10, 10)
    avatar:SetSize(100, 100)
    avatar:SetPlayer(target, 184)
    
    -- Player details
    local nameLabel = vgui.Create("DLabel", infoPanel)
    nameLabel:SetPos(120, 15)
    nameLabel:SetFont("DermaLarge")
    nameLabel:SetText(target:Nick())
    nameLabel:SetTextColor(THEME.Text)
    nameLabel:SizeToContents()
    
    local steamLabel = vgui.Create("DLabel", infoPanel)
    steamLabel:SetPos(120, 45)
    steamLabel:SetFont("DermaDefault")
    steamLabel:SetText("SteamID: " .. target:SteamID())
    steamLabel:SetTextColor(THEME.TextDark)
    steamLabel:SizeToContents()
    
    -- Current rank info
    local currentRank = ENHANCED_RANKS:GetCachedRank(target)
    local rankInfo = ENHANCED_RANKS:GetRankInfo(target:Team(), currentRank)
    
    local rankLabel = vgui.Create("DLabel", infoPanel)
    rankLabel:SetPos(120, 70)
    rankLabel:SetFont("DermaDefaultBold")
    if rankInfo then
        rankLabel:SetText("Current Rank: " .. rankInfo.name .. " (Rank " .. (currentRank + 1) .. ")")
        rankLabel:SetTextColor(rankInfo.color or THEME.Primary)
    else
        rankLabel:SetText("Current Rank: None")
        rankLabel:SetTextColor(THEME.TextDark)
    end
    rankLabel:SizeToContents()
    
    -- XP Info
    local xp = ENHANCED_RANKS:GetCachedXP(target)
    local xpLabel = vgui.Create("DLabel", infoPanel)
    xpLabel:SetPos(120, 95)
    xpLabel:SetFont("DermaDefault")
    xpLabel:SetText("XP: " .. xp)
    xpLabel:SetTextColor(THEME.TextDark)
    xpLabel:SizeToContents()
    
    -- Content area with tabs
    local sheet = vgui.Create("DPropertySheet", frame)
    sheet:Dock(FILL)
    sheet:DockMargin(10, 0, 10, 10)
    
    -- Actions Tab
    local actionsPanel = vgui.Create("DPanel", sheet)
    actionsPanel.Paint = function() end
    
    self:CreateActionsTab(actionsPanel, target, canPromote, canDemote, currentRank)
    
    sheet:AddSheet("Actions", actionsPanel, "icon16/cog.png")
    
    -- Rank List Tab
    local ranksPanel = vgui.Create("DPanel", sheet)
    ranksPanel.Paint = function() end
    
    self:CreateRanksTab(ranksPanel, target)
    
    sheet:AddSheet("Available Ranks", ranksPanel, "icon16/star.png")
    
    -- History Tab
    local historyPanel = vgui.Create("DPanel", sheet)
    historyPanel.Paint = function() end
    
    self:CreateHistoryTab(historyPanel, target)
    
    sheet:AddSheet("History", historyPanel, "icon16/time.png")
end

-- ════════════════════════════════════════════
-- ACTIONS TAB
-- ════════════════════════════════════════════

function ENHANCED_RANKS:CreateActionsTab(parent, target, canPromote, canDemote, currentRank)
    local scroll = vgui.Create("DScrollPanel", parent)
    scroll:Dock(FILL)
    
    -- Promote Button
    local promoteBtn = vgui.Create("EnhancedRanks_Button", scroll)
    promoteBtn:Dock(TOP)
    promoteBtn:DockMargin(10, 10, 10, 5)
    promoteBtn:SetTall(45)
    promoteBtn:SetText("↑ Promote Player")
    promoteBtn.Color = THEME.Success
    promoteBtn.HoverColor = ColorAlpha(THEME.Success, 200)
    promoteBtn.DoClick = function()
        ENHANCED_RANKS:PromotePlayer(target)
        if IsValid(self.UI.RankMenu) then
            self.UI.RankMenu:Remove()
        end
    end
    
    if not canPromote then
        promoteBtn:SetEnabled(false)
        promoteBtn.Color = THEME.Border
    end
    
    -- Demote Button
    local demoteBtn = vgui.Create("EnhancedRanks_Button", scroll)
    demoteBtn:Dock(TOP)
    demoteBtn:DockMargin(10, 5, 10, 5)
    demoteBtn:SetTall(45)
    demoteBtn:SetText("↓ Demote Player")
    demoteBtn.Color = THEME.Warning
    demoteBtn.HoverColor = ColorAlpha(THEME.Warning, 200)
    demoteBtn.DoClick = function()
        ENHANCED_RANKS:DemotePlayer(target)
        if IsValid(self.UI.RankMenu) then
            self.UI.RankMenu:Remove()
        end
    end
    
    if not canDemote then
        demoteBtn:SetEnabled(false)
        demoteBtn.Color = THEME.Border
    end
    
    -- Reset Button
    local resetBtn = vgui.Create("EnhancedRanks_Button", scroll)
    resetBtn:Dock(TOP)
    resetBtn:DockMargin(10, 5, 10, 10)
    resetBtn:SetTall(45)
    resetBtn:SetText("⟲ Reset to Rank 0")
    resetBtn.Color = THEME.Danger
    resetBtn.HoverColor = ColorAlpha(THEME.Danger, 200)
    resetBtn.DoClick = function()
        local confirm = vgui.Create("DFrame")
        confirm:SetSize(400, 150)
        confirm:Center()
        confirm:SetTitle("Confirm Reset")
        confirm:MakePopup()
        
        local label = vgui.Create("DLabel", confirm)
        label:SetPos(20, 40)
        label:SetSize(360, 40)
        label:SetText("Are you sure you want to reset " .. target:Nick() .. " to Rank 0?")
        label:SetWrap(true)
        
        local yesBtn = vgui.Create("EnhancedRanks_Button", confirm)
        yesBtn:SetPos(20, 90)
        yesBtn:SetSize(170, 40)
        yesBtn:SetText("Yes, Reset")
        yesBtn.Color = THEME.Danger
        yesBtn.DoClick = function()
            ENHANCED_RANKS:ResetPlayerRank(target)
            confirm:Remove()
            if IsValid(self.UI.RankMenu) then
                self.UI.RankMenu:Remove()
            end
        end
        
        local noBtn = vgui.Create("EnhancedRanks_Button", confirm)
        noBtn:SetPos(210, 90)
        noBtn:SetSize(170, 40)
        noBtn:SetText("Cancel")
        noBtn.DoClick = function()
            confirm:Remove()
        end
    end
    
    -- Divider
    local divider = vgui.Create("DPanel", scroll)
    divider:Dock(TOP)
    divider:DockMargin(10, 10, 10, 10)
    divider:SetTall(2)
    divider.Paint = function(s, w, h)
        draw.RoundedBox(0, 0, 0, w, h, THEME.Border)
    end
    
    -- Set Specific Rank
    local rankLabel = vgui.Create("DLabel", scroll)
    rankLabel:Dock(TOP)
    rankLabel:DockMargin(10, 10, 10, 5)
    rankLabel:SetFont("DermaDefaultBold")
    rankLabel:SetText("Set Specific Rank:")
    rankLabel:SetTextColor(THEME.Text)
    
    local rankCombo = vgui.Create("DComboBox", scroll)
    rankCombo:Dock(TOP)
    rankCombo:DockMargin(10, 0, 10, 5)
    rankCombo:SetTall(30)
    
    local teamRanks = ENHANCED_RANKS:GetTeamRanks(target:Team())
    if teamRanks then
        for i, rank in ipairs(teamRanks) do
            rankCombo:AddChoice(rank.name, i - 1)
        end
    end
    
    local setRankBtn = vgui.Create("EnhancedRanks_Button", scroll)
    setRankBtn:Dock(TOP)
    setRankBtn:DockMargin(10, 0, 10, 10)
    setRankBtn:SetTall(35)
    setRankBtn:SetText("Set Rank")
    setRankBtn.DoClick = function()
        local _, rankID = rankCombo:GetSelected()
        if rankID then
            ENHANCED_RANKS:PromotePlayer(target, rankID)
            if IsValid(self.UI.RankMenu) then
                self.UI.RankMenu:Remove()
            end
        end
    end
end

-- ════════════════════════════════════════════
-- RANKS TAB
-- ════════════════════════════════════════════

function ENHANCED_RANKS:CreateRanksTab(parent, target)
    local scroll = vgui.Create("DScrollPanel", parent)
    scroll:Dock(FILL)
    
    local teamRanks = ENHANCED_RANKS:GetTeamRanks(target:Team())
    if not teamRanks then
        local noRanks = vgui.Create("DLabel", scroll)
        noRanks:Dock(TOP)
        noRanks:DockMargin(10, 10, 10, 10)
        noRanks:SetText("No ranks configured for this job")
        noRanks:SetTextColor(THEME.TextDark)
        return
    end
    
    local currentRank = ENHANCED_RANKS:GetCachedRank(target)
    
    for i, rank in ipairs(teamRanks) do
        local rankPanel = vgui.Create("DPanel", scroll)
        rankPanel:Dock(TOP)
        rankPanel:DockMargin(10, 5, 10, 5)
        rankPanel:SetTall(80)
        
        local isCurrent = (i - 1) == currentRank
        
        rankPanel.Paint = function(s, w, h)
            local col = isCurrent and rank.color or THEME.BackgroundLight
            if isCurrent then
                col = Color(col.r, col.g, col.b, 100)
            end
            draw.RoundedBox(6, 0, 0, w, h, col)
            
            if isCurrent then
                draw.RoundedBox(6, 0, 0, 5, h, rank.color)
            end
            
            surface.SetDrawColor(THEME.Border)
            surface.DrawOutlinedRect(0, 0, w, h, 1)
        end
        
        local nameLabel = vgui.Create("DLabel", rankPanel)
        nameLabel:SetPos(15, 10)
        nameLabel:SetFont("DermaDefaultBold")
        nameLabel:SetText(rank.name .. (isCurrent and " (Current)" or ""))
        nameLabel:SetTextColor(isCurrent and rank.color or THEME.Text)
        nameLabel:SizeToContents()
        
        local idLabel = vgui.Create("DLabel", rankPanel)
        idLabel:SetPos(15, 30)
        idLabel:SetFont("DermaDefault")
        idLabel:SetText("Rank ID: " .. (i - 1))
        idLabel:SetTextColor(THEME.TextDark)
        idLabel:SizeToContents()
        
        if rank.salary_multiplier and rank.salary_multiplier > 1 then
            local salaryLabel = vgui.Create("DLabel", rankPanel)
            salaryLabel:SetPos(15, 50)
            salaryLabel:SetFont("DermaDefault")
            salaryLabel:SetText("Salary: +" .. ((rank.salary_multiplier - 1) * 100) .. "%")
            salaryLabel:SetTextColor(THEME.Success)
            salaryLabel:SizeToContents()
        end
    end
end

-- ════════════════════════════════════════════
-- HISTORY TAB
-- ════════════════════════════════════════════

function ENHANCED_RANKS:CreateHistoryTab(parent, target)
    local scroll = vgui.Create("DScrollPanel", parent)
    scroll:Dock(FILL)
    
    -- Request history button
    local requestBtn = vgui.Create("EnhancedRanks_Button", scroll)
    requestBtn:Dock(TOP)
    requestBtn:DockMargin(10, 10, 10, 10)
    requestBtn:SetTall(40)
    requestBtn:SetText("Load Rank History")
    requestBtn.DoClick = function()
        ENHANCED_RANKS:RequestHistory(target)
        requestBtn:SetEnabled(false)
        requestBtn:SetText("Loading...")
    end
    
    parent.HistoryList = scroll
end

function ENHANCED_RANKS.UI.RankMenu:ShowHistory(history)
    if not IsValid(self) or not self.HistoryList then return end
    
    local scroll = self.HistoryList
    
    -- Clear existing
    for _, child in ipairs(scroll:GetChildren()) do
        if child:GetClassName() != "DVScrollBar" then
            child:Remove()
        end
    end
    
    if #history == 0 then
        local noHistory = vgui.Create("DLabel", scroll)
        noHistory:Dock(TOP)
        noHistory:DockMargin(10, 10, 10, 10)
        noHistory:SetText("No rank history available")
        noHistory:SetTextColor(THEME.TextDark)
        return
    end
    
    for i, entry in ipairs(history) do
        local panel = vgui.Create("DPanel", scroll)
        panel:Dock(TOP)
        panel:DockMargin(10, 5, 10, 5)
        panel:SetTall(60)
        panel.Paint = function(s, w, h)
            draw.RoundedBox(6, 0, 0, w, h, THEME.BackgroundLight)
        end
        
        local actionLabel = vgui.Create("DLabel", panel)
        actionLabel:SetPos(10, 10)
        actionLabel:SetFont("DermaDefaultBold")
        actionLabel:SetText(entry.action or "Unknown")
        actionLabel:SetTextColor(entry.action == "Promoted" and THEME.Success or THEME.Warning)
        actionLabel:SizeToContents()
        
        local timeLabel = vgui.Create("DLabel", panel)
        timeLabel:SetPos(10, 30)
        timeLabel:SetFont("DermaDefault")
        timeLabel:SetText(os.date("%Y-%m-%d %H:%M:%S", entry.timestamp or 0))
        timeLabel:SetTextColor(THEME.TextDark)
        timeLabel:SizeToContents()
        
        if entry.by then
            local byLabel = vgui.Create("DLabel", panel)
            byLabel:SetPos(10, 45)
            byLabel:SetFont("DermaDefault")
            byLabel:SetText("By: " .. entry.by)
            byLabel:SetTextColor(THEME.TextDark)
            byLabel:SizeToContents()
        end
    end
end

-- ════════════════════════════════════════════
-- SIMPLE RANK MENU (Context Menu)
-- ════════════════════════════════════════════

hook.Add("OnPlayerChat", "EnhancedRanks_Commands", function(ply, text)
    if not IsFirstTimePredicted() then return end
    
    local lower = string.lower(text)
    
    if lower == "!rankmenu" or lower == "/rankmenu" then
        local trace = LocalPlayer():GetEyeTrace()
        if IsValid(trace.Entity) and trace.Entity:IsPlayer() then
            ENHANCED_RANKS:RequestPlayerMenu(trace.Entity)
        else
            chat.AddText(
                Color(255, 100, 100),
                "[Enhanced Ranks] ",
                Color(255, 255, 255),
                "Look at a player to open their rank menu"
            )
        end
        return true
    end
end)

print("[Enhanced Ranks] UI system initialized")