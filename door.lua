-- Doors 透视脚本
-- 作者：无解

-- 基础服务定义
local Players           = game:GetService("Players")
local Workspace         = game:GetService("Workspace")
local Lighting          = game:GetService("Lighting")
local RunService        = game:GetService("RunService")
local TeleportService   = game:GetService("TeleportService")
local HttpService       = game:GetService("HttpService")
local UserInputService  = game:GetService("UserInputService")
local StarterGui        = game:GetService("StarterGui")
local SoundService      = game:GetService("SoundService")

local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

local Window

-- ===== WindUI 加载 =====
local UI_Library_URL = "https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"
local Library
do
    local ok, src = pcall(function() return game:HttpGet(UI_Library_URL) end)
    if not ok or type(src) ~= "string" or src == "" then
        warn("[Doors] WindUI 下载失败")
        return
    end
    local ok2, res = pcall(function() return loadstring(src)() end)
    if not ok2 or not res then
        warn("[Doors] WindUI 加载失败: " .. tostring(res))
        return
    end
    Library = res
end

-- ===== 创建窗口 =====
Window = Library:CreateWindow({
    ["Folder"] = "Doors",
    ["Title"] = "Doors",
    ["Author"] = "作者：无解",
    ["Icon"] = "rbxassetid://7734068321",
    HideSearchBar = false,
    User = {
        Enabled = true,
        Anonymous = false,
        Callback = function()
            local player = game.Players.LocalPlayer
            print("用户名: " .. player.Name)
            print("显示名: " .. player.DisplayName)
            print("用户ID: " .. player.UserId)
        end
    }
})

-- ===== 唯一页签 =====
local Tab = Window:Tab({ ["Locked"] = false, ["Title"] = " 功能" })

-- ===== 状态 =====
local doorEnabled    = false
local monsterEnabled = false
local playerEnabled  = false

local doorHighlights    = {}
local doorLabels        = {}
local monsterHighlights = {}
local playerHighlights  = {}
local playerTracers     = {}

local function clearTable(t)
    for k, v in pairs(t) do
        if v.Remove then
            pcall(function() v:Remove() end)
        else
            pcall(function() v:Destroy() end)
        end
        t[k] = nil
    end
end

-- ===== 门透视 =====
local function extractDoorNumber(model)
    local name = model.Name
    local digits = string.match(name, "(%d+)")
    if digits then
        return tonumber(digits)
    end
    return nil
end

local function scanDoors()
    local list = {}
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if obj:IsA("Model") and (string.find(obj.Name, "Door") or string.find(obj.Name, "door")) then
            local num = extractDoorNumber(obj)
            if num then
                table.insert(list, { model = obj, num = num })
            end
        end
    end
    table.sort(list, function(a, b) return a.num < b.num end)

    local seen = {}
    for idx, entry in ipairs(list) do
        local obj = entry.model
        seen[obj] = true
        if not doorHighlights[obj] then
            local h = Instance.new("Highlight")
            h.Name                = "DoorESP"
            h.FillColor           = Color3.fromRGB(0, 170, 255)
            h.OutlineColor        = Color3.fromRGB(0, 170, 255)
            h.FillTransparency    = 0.45
            h.OutlineTransparency = 0
            h.DepthMode           = Enum.HighlightDepthMode.AlwaysOnTop
            h.Adornee             = obj
            h.Parent              = obj
            doorHighlights[obj]   = h
        end
        if not doorLabels[obj] then
            local lbl = Drawing.new("Text")
            lbl.Size       = 14
            lbl.Center     = true
            lbl.Outline    = true
            lbl.Color      = Color3.fromRGB(0, 170, 255)
            lbl.Font       = 2
            lbl.Visible    = false
            doorLabels[obj] = lbl
        end
        doorLabels[obj].Text = "门" .. tostring(entry.num)
    end

    for obj, h in pairs(doorHighlights) do
        if not seen[obj] then
            pcall(function() h:Destroy() end)
            doorHighlights[obj] = nil
            if doorLabels[obj] then
                pcall(function() doorLabels[obj]:Remove() end)
                doorLabels[obj] = nil
            end
        end
    end
end

local function updateDoorLabels()
    local cam = Workspace.CurrentCamera
    if not cam then return end
    for obj, lbl in pairs(doorLabels) do
        if obj and obj.Parent then
            local part = obj:FindFirstChildWhichIsA("BasePart")
            if part then
                local pos, onScreen = cam:WorldToViewportPoint(part.Position + Vector3.new(0, part.Size.Y / 2 + 1, 0))
                if onScreen then
                    lbl.Position = Vector2.new(pos.X, pos.Y)
                    lbl.Visible  = true
                else
                    lbl.Visible  = false
                end
            else
                lbl.Visible = false
            end
        else
            lbl.Visible = false
        end
    end
end

-- ===== 怪物透视 =====
local MONSTER_NAMES = {
    "Rush", "Ambush", "Figure", "Seek", "Halt", "Jack",
    "Screech", "Hide", "Glitch", "Timmy", "Bobbie", "Backdoor"
}

local function isMonsterName(n)
    for _, name in ipairs(MONSTER_NAMES) do
        if n == name or string.find(n, name) then
            return true
        end
    end
    return false
end

local function scanMonsters()
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if obj:IsA("Model") and isMonsterName(obj.Name) and not monsterHighlights[obj] then
            local h = Instance.new("Highlight")
            h.Name                = "MonsterESP"
            h.FillColor           = Color3.fromRGB(255, 0, 0)
            h.OutlineColor        = Color3.fromRGB(255, 0, 0)
            h.FillTransparency    = 0.45
            h.OutlineTransparency = 0
            h.DepthMode           = Enum.HighlightDepthMode.AlwaysOnTop
            h.Adornee             = obj
            h.Parent              = obj
            monsterHighlights[obj] = h
        end
    end
    for obj, h in pairs(monsterHighlights) do
        if not obj.Parent then
            pcall(function() h:Destroy() end)
            monsterHighlights[obj] = nil
        end
    end
end

-- ===== 玩家透视 + 天线 =====
local function updatePlayers()
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            local char = player.Character
            if char then
                if not playerHighlights[player] then
                    local h = Instance.new("Highlight")
                    h.Name                = "PlayerESP"
                    h.FillColor           = Color3.fromRGB(0, 255, 255)
                    h.OutlineColor        = Color3.fromRGB(0, 255, 255)
                    h.FillTransparency    = 0.45
                    h.OutlineTransparency = 0
                    h.DepthMode           = Enum.HighlightDepthMode.AlwaysOnTop
                    h.Adornee             = char
                    h.Parent              = char
                    playerHighlights[player] = h
                end
                if not playerTracers[player] then
                    local line = Drawing.new("Line")
                    line.Thickness    = 2
                    line.Color        = Color3.fromRGB(0, 255, 255)
                    line.Transparency = 1
                    line.Visible      = false
                    playerTracers[player] = line
                end
            end
        end
    end

    for player, h in pairs(playerHighlights) do
        if not player.Parent or not player.Character then
            pcall(function() h:Destroy() end)
            playerHighlights[player] = nil
            if playerTracers[player] then
                pcall(function() playerTracers[player]:Remove() end)
                playerTracers[player] = nil
            end
        end
    end

    local cam = Workspace.CurrentCamera
    if not cam then return end
    local vp = cam.ViewportSize
    local origin = Vector2.new(vp.X / 2, vp.Y)

    for player, line in pairs(playerTracers) do
        local char = player.Character
        local head = char and char:FindFirstChild("Head")
        if head then
            local pos, onScreen = cam:WorldToViewportPoint(head.Position)
            if onScreen then
                line.From    = origin
                line.To      = Vector2.new(pos.X, pos.Y)
                line.Visible = true
            else
                line.Visible = false
            end
        else
            line.Visible = false
        end
    end
end

-- ===== 三个开关 =====
Tab:Toggle({
    Title = "门透视",
    Value = false,
    Callback = function(state)
        doorEnabled = state
        if state then
            task.spawn(function()
                while doorEnabled do
                    scanDoors()
                    task.wait(0.3)
                end
            end)
        else
            clearTable(doorHighlights)
            clearTable(doorLabels)
        end
    end
})

Tab:Toggle({
    Title = "怪物透视",
    Value = false,
    Callback = function(state)
        monsterEnabled = state
        if state then
            task.spawn(function()
                while monsterEnabled do
                    scanMonsters()
                    task.wait(0.3)
                end
            end)
        else
            clearTable(monsterHighlights)
        end
    end
})

Tab:Toggle({
    Title = "玩家透视",
    Value = false,
    Callback = function(state)
        playerEnabled = state
        if not state then
            clearTable(playerHighlights)
            for _, line in pairs(playerTracers) do
                pcall(function() line:Remove() end)
            end
            playerTracers = {}
        end
    end
})

-- ===== 主循环 =====
RunService.RenderStepped:Connect(function()
    if doorEnabled then
        updateDoorLabels()
    end
    if playerEnabled then
        updatePlayers()
    end
end)
