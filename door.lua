-- 基础服务定义
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")
local UserInputService = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")
local SoundService = game:GetService("SoundService")

local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

local Window -- 前向声明

local function GetCamera()
    return Workspace.CurrentCamera
end

-- 安全加载 UI 库
local UI_Library_URL = "https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"
local Library
do
    local ok, src = pcall(function()
        return game:HttpGet(UI_Library_URL)
    end)
    if not ok or type(src) ~= "string" or src == "" then
        warn("[Doors] WindUI 下载失败，请检查网络或链接")
        return
    end
    local ok2, res = pcall(function()
        return loadstring(src)()
    end)
    if not ok2 or not res then
        warn("[Doors] WindUI 加载失败: " .. tostring(res))
        return
    end
    Library = res
end

-- 背景图解析
local BG_URL = "https://raw.githubusercontent.com/ylt410/Liquid-glass-script/refs/heads/main/E7B068E4-0859-420F-A6B1-AF519C804C39.png"

local function ResolveBg(url)
    if not url or url == "" then return nil end
    if string.find(url, "rbxassetid://") or string.find(url, "rbxasset://") then
        return url
    end
    if string.find(url, "http") then
        local ok, body = pcall(function()
            return game:HttpGet(url)
        end)
        if ok and type(body) == "string" and #body > 0 then
            local name = "doors_bg.png"
            local wrote = pcall(function()
                writefile(name, body)
            end)
            if wrote then
                local ok2, asset = pcall(function()
                    return getcustomasset(name)
                end)
                if ok2 and asset then
                    return asset
                end
            end
        end
    end
    return nil
end

local BG_ASSET = ResolveBg(BG_URL)
warn("[Doors] BG_ASSET =", tostring(BG_ASSET))

-- 创建窗口
Window = Library:CreateWindow({
    ["Folder"] = "Doors",
    ["Title"] = "Doors",
    ["Author"] = "作者：无解",
    ["Icon"] = "rbxassetid://7734068321",
    HideSearchBar = false,
    ["Background"] = BG_ASSET,
    BackgroundImageTransparency = 0.25,
    User = {
        Enabled = false,
    }
})

local function FindMainContainer()
    local container = nil
    if Window and Window.UIElements then
        container = Window.UIElements.Main or Window.UIElements.MainContainer
    end
    if not container then
        local root = game:GetService("CoreGui")
        local folder = root:FindFirstChild("Doors") or root
        for _, v in ipairs(folder:GetDescendants()) do
            if v:IsA("Frame") and (v.Name == "Main" or v.Name == "MainFrame" or v.Name == "Window") then
                container = v
                break
            end
        end
    end
    return container
end

-- 底图兜底
task.spawn(function()
    if not BG_ASSET then
        warn("[Doors] BG_ASSET 为 nil，底图未插入")
        return
    end
    local container = nil
    for i = 1, 40 do
        container = FindMainContainer()
        if container then break end
        task.wait(0.1)
    end
    if not container then return end
    if container:FindFirstChild("Doors_Background") then return end

    local bg = Instance.new("ImageLabel")
    bg.Name = "Doors_Background"
    bg.Image = BG_ASSET
    bg.BackgroundTransparency = 1
    bg.ImageTransparency = 0
    bg.Size = UDim2.fromScale(1, 1)
    bg.Position = UDim2.fromScale(0, 0)
    bg.ZIndex = 0
    bg.ScaleType = Enum.ScaleType.Crop
    bg.ClipsDescendants = true
    bg.Parent = container

    local bgCorner = Instance.new("UICorner")
    local mainCorner = container:FindFirstChildOfClass("UICorner")
    bgCorner.CornerRadius = mainCorner and mainCorner.CornerRadius or UDim.new(0, 10)
    bgCorner.Parent = bg
end)

local function CopyText(text)
    local fn = setclipboard or toclipboard
    if fn then pcall(fn, text) end
end

-------------------------------------------------------------------------
-- 门透视
-------------------------------------------------------------------------
local DoorESP = {
    Enabled = false,
    Color = Color3.fromRGB(0, 120, 255),
    Highlights = {},
    Lines = {},
    Labels = {},
    Conn = nil,
}

local function getCurrentRoomNumber()
    local rooms = workspace:FindFirstChild("CurrentRooms")
    if not rooms then return 0 end
    local best = 0
    for _, room in ipairs(rooms:GetChildren()) do
        local n = tonumber(room.Name:match("%d+"))
        if n and n > best then best = n end
    end
    return best
end

local function isRealNextDoor(door)
    if not door or not door.Parent then return false end
    local room = door.Parent
    local roomNum = tonumber(room.Name:match("%d+"))
    if not roomNum then return false end
    local current = getCurrentRoomNumber()
    if roomNum ~= current + 1 then return false end
    local name = door.Name:lower()
    if name:find("dupe") or name:find("fake") then return false end
    return true
end

local function clearDoorESP()
    for _, h in pairs(DoorESP.Highlights) do
        if h and h.Parent then h:Destroy() end
    end
    for _, l in pairs(DoorESP.Lines) do
        if l then l:Remove() end
    end
    for _, t in pairs(DoorESP.Labels) do
        if t then t:Remove() end
    end
    DoorESP.Highlights = {}
    DoorESP.Lines = {}
    DoorESP.Labels = {}
end

local function startDoorESP()
    if DoorESP.Conn then DoorESP.Conn:Disconnect() end
    DoorESP.Conn = RunService.RenderStepped:Connect(function()
        if not DoorESP.Enabled then return end
        local cam = workspace.CurrentCamera
        if not cam then return end
        local rooms = workspace:FindFirstChild("CurrentRooms")
        if not rooms then return end

        local activeDoors = {}

        for _, room in ipairs(rooms:GetChildren()) do
            local door = room:FindFirstChild("Door") or room:FindFirstChild("DoorEntrance")
            if door and isRealNextDoor(door) then
                activeDoors[door] = true

                if not DoorESP.Highlights[door] or not DoorESP.Highlights[door].Parent then
                    local h = Instance.new("Highlight")
                    h.Name = "__DoorESP"
                    h.FillColor = DoorESP.Color
                    h.FillTransparency = 0.55
                    h.OutlineColor = DoorESP.Color
                    h.OutlineTransparency = 0
                    h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                    h.Adornee = door
                    h.Parent = door
                    DoorESP.Highlights[door] = h
                end

                local doorNum = tonumber(room.Name:match("%d+")) or 0
                if not DoorESP.Labels[door] then
                    local txt = Drawing.new("Text")
                    txt.Size = 18
                    txt.Center = true
                    txt.Outline = true
                    txt.Color = DoorESP.Color
                    txt.Font = 2
                    DoorESP.Labels[door] = txt
                end
                local label = DoorESP.Labels[door]
                local part = door:FindFirstChildWhichIsA("BasePart") or door
                local pos, onScreen = cam:WorldToViewportPoint(part.Position + Vector3.new(0, 3, 0))
                if onScreen and pos.Z > 0 then
                    label.Text = "#" .. tostring(doorNum)
                    label.Position = Vector2.new(pos.X, pos.Y)
                    label.Visible = true
                else
                    label.Visible = false
                end

                if not DoorESP.Lines[door] then
                    local line = Drawing.new("Line")
                    line.Thickness = 1.5
                    line.Color = DoorESP.Color
                    DoorESP.Lines[door] = line
                end
                local line = DoorESP.Lines[door]
                local screenPos, visible = cam:WorldToViewportPoint(part.Position)
                if visible and screenPos.Z > 0 then
                    line.From = Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y)
                    line.To = Vector2.new(screenPos.X, screenPos.Y)
                    line.Visible = true
                else
                    line.Visible = false
                end
            end
        end

        for door, h in pairs(DoorESP.Highlights) do
            if not activeDoors[door] then
                if h and h.Parent then h:Destroy() end
                DoorESP.Highlights[door] = nil
                if DoorESP.Lines[door] then DoorESP.Lines[door]:Remove(); DoorESP.Lines[door] = nil end
                if DoorESP.Labels[door] then DoorESP.Labels[door]:Remove(); DoorESP.Labels[door] = nil end
            end
        end
    end)
end

-------------------------------------------------------------------------
-- 怪物透视
-------------------------------------------------------------------------
local MonsterESP = {
    Enabled = false,
    Color = Color3.fromRGB(255, 40, 40),
    Highlights = {},
    Lines = {},
    Labels = {},
    Conn = nil,
}

local function clearMonsterESP()
    for _, h in pairs(MonsterESP.Highlights) do
        if h and h.Parent then h:Destroy() end
    end
    for _, l in pairs(MonsterESP.Lines) do
        if l then l:Remove() end
    end
    for _, t in pairs(MonsterESP.Labels) do
        if t then t:Remove() end
    end
    MonsterESP.Highlights = {}
    MonsterESP.Lines = {}
    MonsterESP.Labels = {}
end

local function startMonsterESP()
    if MonsterESP.Conn then MonsterESP.Conn:Disconnect() end
    MonsterESP.Conn = RunService.RenderStepped:Connect(function()
        if not MonsterESP.Enabled then return end
        local cam = workspace.CurrentCamera
        if not cam then return end

        local active = {}

        for _, obj in ipairs(workspace:GetDescendants()) do
            if obj:IsA("Model") then
                local hum = obj:FindFirstChildOfClass("Humanoid")
                local hrp = obj:FindFirstChild("HumanoidRootPart") or obj:FindFirstChild("Head")
                local isPlayer = false
                for _, p in ipairs(Players:GetPlayers()) do
                    if p.Character == obj then isPlayer = true; break end
                end
                if not isPlayer and (hum or hrp) then
                    local name = obj.Name:lower()
                    local known = name:find("rush") or name:find("ambush") or name:find("figure")
                        or name:find("seek") or name:find("screech") or name:find("eyes")
                        or name:find("halt") or name:find("hide") or name:find("dupe")
                    if known then
                        active[obj] = true

                        if not MonsterESP.Highlights[obj] or not MonsterESP.Highlights[obj].Parent then
                            local h = Instance.new("Highlight")
                            h.Name = "__MonsterESP"
                            h.FillColor = MonsterESP.Color
                            h.FillTransparency = 0.5
                            h.OutlineColor = MonsterESP.Color
                            h.OutlineTransparency = 0
                            h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                            h.Adornee = obj
                            h.Parent = obj
                            MonsterESP.Highlights[obj] = h
                        end

                        if not MonsterESP.Labels[obj] then
                            local txt = Drawing.new("Text")
                            txt.Size = 16
                            txt.Center = true
                            txt.Outline = true
                            txt.Color = MonsterESP.Color
                            txt.Font = 2
                            MonsterESP.Labels[obj] = txt
                        end
                        local label = MonsterESP.Labels[obj]
                        local part = hrp or obj:FindFirstChildWhichIsA("BasePart")
                        if part then
                            local pos, onScreen = cam:WorldToViewportPoint(part.Position + Vector3.new(0, 2.5, 0))
                            if onScreen and pos.Z > 0 then
                                label.Text = obj.Name
                                label.Position = Vector2.new(pos.X, pos.Y)
                                label.Visible = true
                            else
                                label.Visible = false
                            end

                            if not MonsterESP.Lines[obj] then
                                local line = Drawing.new("Line")
                                line.Thickness = 1.5
                                line.Color = MonsterESP.Color
                                MonsterESP.Lines[obj] = line
                            end
                            local line = MonsterESP.Lines[obj]
                            local sp, vis = cam:WorldToViewportPoint(part.Position)
                            if vis and sp.Z > 0 then
                                line.From = Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y)
                                line.To = Vector2.new(sp.X, sp.Y)
                                line.Visible = true
                            else
                                line.Visible = false
                            end
                        end
                    end
                end
            end
        end

        for obj, h in pairs(MonsterESP.Highlights) do
            if not active[obj] then
                if h and h.Parent then h:Destroy() end
                MonsterESP.Highlights[obj] = nil
                if MonsterESP.Lines[obj] then MonsterESP.Lines[obj]:Remove(); MonsterESP.Lines[obj] = nil end
                if MonsterESP.Labels[obj] then MonsterESP.Labels[obj]:Remove(); MonsterESP.Labels[obj] = nil end
            end
        end
    end)
end

-------------------------------------------------------------------------
-- 左栏 Tab：只有功能
-------------------------------------------------------------------------
local Tab_Main = Window:Tab({ ["Locked"] = false, ["Title"] = " 功能" })

Tab_Main:Toggle({
    ["Title"] = "门透视",
    ["Callback"] = function(v)
        DoorESP.Enabled = v
        if v then
            startDoorESP()
        else
            clearDoorESP()
            if DoorESP.Conn then DoorESP.Conn:Disconnect(); DoorESP.Conn = nil end
        end
    end
})

Tab_Main:Toggle({
    ["Title"] = "怪物透视",
    ["Callback"] = function(v)
        MonsterESP.Enabled = v
        if v then
            startMonsterESP()
        else
            clearMonsterESP()
            if MonsterESP.Conn then MonsterESP.Conn:Disconnect(); MonsterESP.Conn = nil end
        end
    end
})
