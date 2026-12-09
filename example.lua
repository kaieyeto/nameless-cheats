local Library = loadstring(game:HttpGet("https://raw.githubusercontent.com/kaieyeto/nameless-cheats/refs/heads/main/message%20(77).txt"))() or getgenv().Library

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local VirtualUser = game:GetService("VirtualUser")
local Workspace = game:GetService("Workspace")
local Camera = Workspace.CurrentCamera

local LocalPlayer = Players.LocalPlayer

local function getChar()
    return LocalPlayer.Character
end

local function getHRP()
    local c = getChar()
    return c and c:FindFirstChild("HumanoidRootPart")
end

local function getHumanoid()
    local c = getChar()
    return c and c:FindFirstChildOfClass("Humanoid")
end

local State = {
    WalkSpeed = 16,
    JumpPower = 50,
    Fly = false,
    FlySpeed = 60,
    Noclip = false,
    InfJump = false,
    AntiAFK = false,
    ESP = false,
    Fullbright = false,
    _flyConn = nil,
    _flyBV = nil,
    _flyBG = nil,
    _noclipConn = nil,
    _infJumpConn = nil,
    _antiAfkConn = nil,
    _espConns = {},
    _espDraw = {},
}

local function applyWalkSpeed(v)
    State.WalkSpeed = v
    local hum = getHumanoid()
    if hum then
        hum.WalkSpeed = v
    end
end

local function applyJumpPower(v)
    State.JumpPower = v
    local hum = getHumanoid()
    if not hum then return end
    pcall(function()
        hum.UseJumpPower = true
    end)
    hum.JumpPower = v
end

local function startFly()
    local hrp = getHRP()
    if not hrp then return end

    local bg = Instance.new("BodyGyro")
    bg.P = 9e4
    bg.MaxTorque = Vector3.new(9e9, 9e9, 9e9)
    bg.CFrame = hrp.CFrame
    bg.Parent = hrp

    local bv = Instance.new("BodyVelocity")
    bv.Velocity = Vector3.zero
    bv.MaxForce = Vector3.new(9e9, 9e9, 9e9)
    bv.Parent = hrp

    State._flyBG = bg
    State._flyBV = bv

    State._flyConn = RunService.Heartbeat:Connect(function()
        local h = getHRP()
        if not h or not State._flyBV or not State._flyBG then return end

        local dir = Vector3.zero
        local cf = Camera.CFrame

        if UserInputService:IsKeyDown(Enum.KeyCode.W) then dir += cf.LookVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.S) then dir -= cf.LookVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.A) then dir -= cf.RightVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.D) then dir += cf.RightVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.Space) then dir += Vector3.yAxis end
        if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then dir -= Vector3.yAxis end

        if dir.Magnitude > 0 then
            dir = dir.Unit * State.FlySpeed
        end

        State._flyBV.Velocity = dir
        State._flyBG.CFrame = cf
    end)
end

local function stopFly()
    if State._flyConn then
        State._flyConn:Disconnect()
        State._flyConn = nil
    end
    if State._flyBV then
        State._flyBV:Destroy()
        State._flyBV = nil
    end
    if State._flyBG then
        State._flyBG:Destroy()
        State._flyBG = nil
    end
end

local function startNoclip()
    if State._noclipConn then return end
    State._noclipConn = RunService.Stepped:Connect(function()
        local char = getChar()
        if not char then return end
        for _, part in ipairs(char:GetDescendants()) do
            if part:IsA("BasePart") and part.CanCollide then
                part.CanCollide = false
            end
        end
    end)
end

local function stopNoclip()
    if State._noclipConn then
        State._noclipConn:Disconnect()
        State._noclipConn = nil
    end

    local char = getChar()
    if char then
        for _, part in ipairs(char:GetDescendants()) do
            if part:IsA("BasePart") then
                pcall(function()
                    part.CanCollide = true
                end)
            end
        end
    end
end

local function startInfJump()
    if State._infJumpConn then return end
    State._infJumpConn = UserInputService.JumpRequest:Connect(function()
        local hum = getHumanoid()
        if hum then
            hum:ChangeState(Enum.HumanoidStateType.Jumping)
        end
    end)
end

local function stopInfJump()
    if State._infJumpConn then
        State._infJumpConn:Disconnect()
        State._infJumpConn = nil
    end
end

local function startAntiAFK()
    if State._antiAfkConn then return end
    State._antiAfkConn = LocalPlayer.Idled:Connect(function()
        VirtualUser:CaptureController()
        VirtualUser:ClickButton2(Vector2.zero)
    end)
end

local function stopAntiAFK()
    if State._antiAfkConn then
        State._antiAfkConn:Disconnect()
        State._antiAfkConn = nil
    end
end

local originalLighting = {
    Ambient = game.Lighting.Ambient,
    OutdoorAmbient = game.Lighting.OutdoorAmbient,
    Brightness = game.Lighting.Brightness,
    ClockTime = game.Lighting.ClockTime,
    FogEnd = game.Lighting.FogEnd,
}

local function setFullbright(on)
    State.Fullbright = on
    if on then
        game.Lighting.Ambient = Color3.fromRGB(178, 178, 178)
        game.Lighting.OutdoorAmbient = Color3.fromRGB(178, 178, 178)
        game.Lighting.Brightness = 3
        game.Lighting.ClockTime = 14
        game.Lighting.FogEnd = 1e6
    else
        for k, v in pairs(originalLighting) do
            pcall(function()
                game.Lighting[k] = v
            end)
        end
    end
end

local function clearESP()
    for player, data in pairs(State._espDraw) do
        for _, draw in pairs(data) do
            pcall(function()
                draw:Remove()
            end)
        end
    end
    State._espDraw = {}
    for _, conn in ipairs(State._espConns) do
        pcall(function()
            conn:Disconnect()
        end)
    end
    State._espConns = {}
end

local function setupESPFor(player)
    if player == LocalPlayer then return end

    local data = {
        box = Drawing.new("Square"),
        name = Drawing.new("Text"),
        health = Drawing.new("Square"),
        healthTx = Drawing.new("Text"),
    }

    data.box.Thickness = 1
    data.box.Color = Color3.fromRGB(209, 37, 109)
    data.box.Filled = false
    data.box.Visible = false

    data.name.Size = 14
    data.name.Center = true
    data.name.Outline = true
    data.name.Color = Color3.fromRGB(255, 255, 255)
    data.name.Visible = false

    data.health.Thickness = 1
    data.health.Color = Color3.fromRGB(0, 255, 0)
    data.health.Filled = true
    data.health.Visible = false

    data.healthTx.Size = 12
    data.healthTx.Center = false
    data.healthTx.Outline = true
    data.healthTx.Color = Color3.fromRGB(255, 255, 255)
    data.healthTx.Visible = false

    State._espDraw[player] = data
end

local function espRenderLoop()
    for player, data in pairs(State._espDraw) do
        if not player or not player.Parent or not player.Character then
            data.box.Visible = false
            data.name.Visible = false
            data.health.Visible = false
            data.healthTx.Visible = false
            continue
        end

        local hrp = player.Character:FindFirstChild("HumanoidRootPart")
        local hum = player.Character:FindFirstChildOfClass("Humanoid")
        if not hrp or not hum then
            data.box.Visible = false
            data.name.Visible = false
            data.health.Visible = false
            data.healthTx.Visible = false
            continue
        end

        local pos, onScreen = Camera:WorldToViewportPoint(hrp.Position)
        if not onScreen then
            data.box.Visible = false
            data.name.Visible = false
            data.health.Visible = false
            data.healthTx.Visible = false
            continue
        end

        local head = player.Character:FindFirstChild("Head")
        if not head then continue end

        local topPos = Camera:WorldToViewportPoint(head.Position + Vector3.new(0, 0.5, 0))
        local botPos = Camera:WorldToViewportPoint(hrp.Position - Vector3.new(0, 3, 0))

        local height = math.abs(topPos.Y - botPos.Y)
        local width = height * 0.55

        data.box.Size = Vector2.new(width, height)
        data.box.Position = Vector2.new(pos.X - width / 2, topPos.Y)
        data.box.Visible = true

        data.name.Text = player.Name
        data.name.Position = Vector2.new(pos.X, topPos.Y - 18)
        data.name.Visible = true

        local hp = math.clamp(hum.Health / hum.MaxHealth, 0, 1)
        local barH = height * hp
        data.health.Size = Vector2.new(3, barH)
        data.health.Position = Vector2.new(pos.X - width / 2 - 6, topPos.Y + (height - barH))
        data.health.Color = Color3.fromRGB(math.floor(255 * (1 - hp)), math.floor(255 * hp), 0)
        data.health.Visible = true

        data.healthTx.Text = ("%d/%d"):format(math.floor(hum.Health), math.floor(hum.MaxHealth))
        data.healthTx.Position = Vector2.new(pos.X + width / 2 + 6, topPos.Y)
        data.healthTx.Visible = true
    end
end

local function startESP()
    clearESP()
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer then
            setupESPFor(p)
        end
    end

    table.insert(State._espConns, Players.PlayerAdded:Connect(function(p)
        if p ~= LocalPlayer then
            setupESPFor(p)
        end
    end))

    table.insert(State._espConns, Players.PlayerRemoving:Connect(function(p)
        local data = State._espDraw[p]
        if data then
            for _, d in pairs(data) do
                pcall(function()
                    d:Remove()
                end)
            end
            State._espDraw[p] = nil
        end
    end))

    table.insert(State._espConns, RunService.RenderStepped:Connect(espRenderLoop))
end

local function stopESP()
    clearESP()
end

local function hookCharacter()
    LocalPlayer.CharacterAdded:Connect(function()
        task.wait(1)
        applyWalkSpeed(State.WalkSpeed)
        applyJumpPower(State.JumpPower)
        if State.Noclip then
            stopNoclip()
            startNoclip()
        end
        if State.Fly then
            stopFly()
            startFly()
        end
    end)
end

hookCharacter()

local Window = Library:Window({
    Name = "Solix Example Hub",
    Size = UDim2.new(0, 780, 0, 540),
    FadeSpeed = 0.2,
})

Library:Watermark("Solix Example | Demo Build")
Library:KeybindList()

local PlayerPage = Window:Page({ Name = "Player", Columns = 2 })

local MovementSection = PlayerPage:Section({ Name = "Movement", Side = 1 })
local CombatSection = PlayerPage:Section({ Name = "Combat", Side = 2 })
local PlayerListSec = PlayerPage:Section({ Name = "Players", Side = 2 })

MovementSection:Slider({
    Name = "WalkSpeed",
    Flag = "WalkSpeed",
    Min = 16,
    Max = 500,
    Default = 16,
    Callback = function(v)
        applyWalkSpeed(v)
    end,
})

MovementSection:Slider({
    Name = "JumpPower",
    Flag = "JumpPower",
    Min = 50,
    Max = 500,
    Default = 50,
    Callback = function(v)
        applyJumpPower(v)
    end,
})

MovementSection:Toggle({
    Name = "Fly",
    Flag = "FlyToggle",
    Default = false,
    Callback = function(on)
        State.Fly = on
        if on then
            startFly()
        else
            stopFly()
        end
    end,
}):Keybind({ Flag = "FlyKeybind", Default = Enum.KeyCode.F, Mode = "Toggle" })

MovementSection:Slider({
    Name = "Fly Speed",
    Flag = "FlySpeed",
    Min = 20,
    Max = 500,
    Default = 60,
    Callback = function(v)
        State.FlySpeed = v
    end,
})

MovementSection:Toggle({
    Name = "Noclip",
    Flag = "NoclipToggle",
    Default = false,
    Callback = function(on)
        State.Noclip = on
        if on then
            startNoclip()
        else
            stopNoclip()
        end
    end,
}):Keybind({ Flag = "NoclipKeybind", Default = Enum.KeyCode.N, Mode = "Toggle" })

CombatSection:Toggle({
    Name = "Infinite Jump",
    Flag = "InfJump",
    Default = false,
    Callback = function(on)
        State.InfJump = on
        if on then
            startInfJump()
        else
            stopInfJump()
        end
    end,
})

CombatSection:Button({
    Name = "Respawn Character",
    Callback = function()
        local hum = getHumanoid()
        if hum then
            hum.Health = 0
            Library:Notify("Respawn", "Character respawned.", 3)
        end
    end,
})

CombatSection:Button({
    Name = "Full Heal",
    Callback = function()
        local hum = getHumanoid()
        if hum then
            hum.Health = hum.MaxHealth
            Library:Notify("Heal", "Health restored.", 2)
        end
    end,
})

local playerNames = {}
for _, p in ipairs(Players:GetPlayers()) do
    if p ~= LocalPlayer then
        table.insert(playerNames, p.Name)
    end
end

local TeleportDropdown = PlayerListSec:Dropdown({
    Name = "Player to Teleport To",
    Flag = "TPPlayer",
    Options = playerNames,
    Default = playerNames[1] or "None",
    Callback = function() end,
})

PlayerListSec:Button({
    Name = "Refresh Player List",
    Callback = function()
        local names = {}
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer then
                table.insert(names, p.Name)
            end
        end
        if TeleportDropdown and TeleportDropdown.Refresh then
            TeleportDropdown:Refresh(names)
        end
        Library:Notify("Players", ("Refreshed (%d players)"):format(#names), 2)
    end,
})

PlayerListSec:Button({
    Name = "Teleport To Selected Player",
    Callback = function()
        local target = TeleportDropdown and TeleportDropdown.Value
        if not target then
            return Library:Notify("Teleport", "No player selected.", 2)
        end
        local p = Players:FindFirstChild(target)
        if not p or not p.Character then
            return Library:Notify("Teleport", "Target has no character.", 2)
        end
        local hrp = getHRP()
        local targetHRP = p.Character:FindFirstChild("HumanoidRootPart")
        if hrp and targetHRP then
            hrp.CFrame = targetHRP.CFrame + Vector3.new(3, 0, 0)
            Library:Notify("Teleport", "Teleported to " .. target, 2)
        end
    end,
})

local TPPage = Window:Page({ Name = "Teleport", Columns = 2 })

local CoordSection = TPPage:Section({ Name = "Coordinates", Side = 1 })
local WaypointSection = TPPage:Section({ Name = "Waypoints", Side = 2 })

local coordX, coordY, coordZ = 0, 0, 0

CoordSection:Slider({
    Name = "X",
    Flag = "CoordX",
    Min = -10000,
    Max = 10000,
    Default = 0,
    Callback = function(v)
        coordX = v
    end,
})

CoordSection:Slider({
    Name = "Y",
    Flag = "CoordY",
    Min = -1000,
    Max = 10000,
    Default = 0,
    Callback = function(v)
        coordY = v
    end,
})

CoordSection:Slider({
    Name = "Z",
    Flag = "CoordZ",
    Min = -10000,
    Max = 10000,
    Default = 0,
    Callback = function(v)
        coordZ = v
    end,
})

CoordSection:Button({
    Name = "Teleport To Coordinates",
    Callback = function()
        local hrp = getHRP()
        if hrp then
            hrp.CFrame = CFrame.new(coordX, coordY, coordZ)
            Library:Notify("Teleport", ("Moved to (%d, %d, %d)"):format(coordX, coordY, coordZ), 2)
        end
    end,
})

local waypoints = {}

WaypointSection:Button({
    Name = "Save Current Position",
    Callback = function()
        local hrp = getHRP()
        if hrp then
            local name = "WP" .. (#waypoints + 1)
            waypoints[name] = hrp.CFrame
            Library:Notify("Waypoint", "Saved " .. name, 2)
        end
    end,
})

local WP_Dropdown = WaypointSection:Dropdown({
    Name = "Select Waypoint",
    Flag = "WPDropdown",
    Options = { "None" },
    Default = "None",
    Callback = function() end,
})

WaypointSection:Button({
    Name = "Teleport To Waypoint",
    Callback = function()
        local sel = WP_Dropdown and WP_Dropdown.Value
        if not sel or sel == "None" or not waypoints[sel] then
            return Library:Notify("Waypoint", "No waypoint selected.", 2)
        end
        local hrp = getHRP()
        if hrp then
            hrp.CFrame = waypoints[sel]
            Library:Notify("Waypoint", "Teleported to " .. sel, 2)
        end
    end,
})

local VisualPage = Window:Page({ Name = "Visuals", Columns = 2 })
local VisSec1 = VisualPage:Section({ Name = "World", Side = 1 })
local VisSec2 = VisualPage:Section({ Name = "Overlay", Side = 2 })

VisSec1:Toggle({
    Name = "Fullbright",
    Flag = "Fullbright",
    Default = false,
    Callback = function(on)
        setFullbright(on)
    end,
})

VisSec2:Toggle({
    Name = "Player ESP",
    Flag = "ESP",
    Default = false,
    Callback = function(on)
        State.ESP = on
        if on then
            startESP()
        else
            stopESP()
        end
    end,
})

local defaultFOV = Camera.FieldOfView

VisSec2:Slider({
    Name = "Camera FOV",
    Flag = "FOV",
    Min = 30,
    Max = 120,
    Default = 70,
    Callback = function(v)
        Camera.FieldOfView = v
    end,
})

VisSec2:Button({
    Name = "Reset FOV",
    Callback = function()
        Camera.FieldOfView = 70
    end,
})

local MiscPage = Window:Page({ Name = "Misc", Columns = 1 })
local MiscSec = MiscPage:Section({ Name = "Utility", Side = 1 })

MiscSec:Toggle({
    Name = "Anti-AFK",
    Flag = "AntiAFK",
    Default = false,
    Callback = function(on)
        State.AntiAFK = on
        if on then
            startAntiAFK()
        else
            stopAntiAFK()
        end
    end,
})

MiscSec:Button({
    Name = "Rejoin Server",
    Callback = function()
        local ts = game:GetService("TeleportService")
        pcall(function()
            ts:Teleport(game.PlaceId, LocalPlayer)
        end)
    end,
})

MiscSec:Button({
    Name = "Copy Job ID",
    Callback = function()
        if setclipboard then
            setclipboard(tostring(game.JobId))
            Library:Notify("Clipboard", "Job ID copied.", 2)
        end
    end,
})

MiscSec:Button({
    Name = "Unload UI",
    Callback = function()
        stopFly()
        stopNoclip()
        stopInfJump()
        stopAntiAFK()
        stopESP()
        setFullbright(false)
        applyWalkSpeed(16)
        applyJumpPower(50)
        Library:Unload()
    end,
})

applyWalkSpeed(State.WalkSpeed)
applyJumpPower(State.JumpPower)

Library:Notify("Solix Example Hub", "Loaded. Press RightControl to toggle.", 5)
