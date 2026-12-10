--load it first then get it to read getgenv or it won't work

loadstring(game:HttpGet("https://raw.githubusercontent.com/kaieyeto/nameless-cheats/refs/heads/main/ui-library"))()
local Library = getgenv().Library
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local VirtualUser = game:GetService("VirtualUser")
local Lighting = game:GetService("Lighting")
local TeleportService = game:GetService("TeleportService")
local Workspace = game:GetService("Workspace")
local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

local function getCharacter()
    return LocalPlayer.Character
end

local function getRoot(character)
    character = character or getCharacter()
    return character and character:FindFirstChild("HumanoidRootPart")
end

local function getHumanoid(character)
    character = character or getCharacter()
    return character and character:FindFirstChildOfClass("Humanoid")
end

local function notify(title, message, duration)
    if Library and Library.Notify then
        Library:Notify(title, message, duration or 3)
    end
end

local State = {
    WalkSpeed = 16,
    JumpPower = 50,
    Fly = false,
    FlySpeed = 60,
    FlyMode = "Camera",
    Noclip = false,
    InfJump = false,
    AntiAFK = false,
    Fullbright = false,
    ESP = false,
    ESPBoxes = true,
    ESPNames = true,
    ESPHealth = true,
    ESPDistance = false,
    ESPTeamCheck = false,
    ESPMaxDistance = 1500,
    ESPColor = Color3.fromRGB(209, 37, 109),
    PlayerTPPosition = "Beside",
    _connections = {},
    _flyConnection = nil,
    _flyVelocity = nil,
    _flyGyro = nil,
    _noclipConnection = nil,
    _jumpConnection = nil,
    _afkConnection = nil,
    _espConnection = nil,
    _espPlayers = {},
    _savedCollisions = {},
}

local function applyWalkSpeed(value)
    State.WalkSpeed = value
    local humanoid = getHumanoid()
    if humanoid then
        humanoid.WalkSpeed = value
    end
end

local function applyJumpPower(value)
    State.JumpPower = value
    local humanoid = getHumanoid()
    if humanoid then
        pcall(function()
            humanoid.UseJumpPower = true
        end)
        humanoid.JumpPower = value
    end
end

local function stopFly()
    if State._flyConnection then
        State._flyConnection:Disconnect()
        State._flyConnection = nil
    end
    if State._flyVelocity then
        State._flyVelocity:Destroy()
        State._flyVelocity = nil
    end
    if State._flyGyro then
        State._flyGyro:Destroy()
        State._flyGyro = nil
    end
end

local function startFly()
    stopFly()

    local root = getRoot()
    if not root then
        notify("Fly", "Your character is not ready.")
        return
    end

    local gyro = Instance.new("BodyGyro")
    gyro.P = 90000
    gyro.MaxTorque = Vector3.new(9e9, 9e9, 9e9)
    gyro.CFrame = root.CFrame
    gyro.Parent = root

    local velocity = Instance.new("BodyVelocity")
    velocity.MaxForce = Vector3.new(9e9, 9e9, 9e9)
    velocity.Velocity = Vector3.zero
    velocity.Parent = root

    State._flyGyro = gyro
    State._flyVelocity = velocity

    State._flyConnection = RunService.Heartbeat:Connect(function()
        local currentRoot = getRoot()
        if not currentRoot or not velocity.Parent or not gyro.Parent then
            stopFly()
            return
        end

        local cameraFrame = Workspace.CurrentCamera.CFrame
        local forward = State.FlyMode == "Camera" and cameraFrame.LookVector or currentRoot.CFrame.LookVector
        local right = State.FlyMode == "Camera" and cameraFrame.RightVector or currentRoot.CFrame.RightVector
        local direction = Vector3.zero

        if UserInputService:IsKeyDown(Enum.KeyCode.W) then direction += forward end
        if UserInputService:IsKeyDown(Enum.KeyCode.S) then direction -= forward end
        if UserInputService:IsKeyDown(Enum.KeyCode.D) then direction += right end
        if UserInputService:IsKeyDown(Enum.KeyCode.A) then direction -= right end
        if UserInputService:IsKeyDown(Enum.KeyCode.Space) then direction += Vector3.yAxis end
        if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then direction -= Vector3.yAxis end

        velocity.Velocity = direction.Magnitude > 0 and direction.Unit * State.FlySpeed or Vector3.zero
        gyro.CFrame = cameraFrame
    end)
end

local function setFly(enabled)
    State.Fly = enabled
    if enabled then
        startFly()
    else
        stopFly()
    end
end

local function restoreCollisions()
    for part, canCollide in pairs(State._savedCollisions) do
        if part and part.Parent then
            pcall(function()
                part.CanCollide = canCollide
            end)
        end
    end
    table.clear(State._savedCollisions)
end

local function stopNoclip()
    if State._noclipConnection then
        State._noclipConnection:Disconnect()
        State._noclipConnection = nil
    end
    restoreCollisions()
end

local function startNoclip()
    if State._noclipConnection then return end
    State._noclipConnection = RunService.Stepped:Connect(function()
        local character = getCharacter()
        if not character then return end
        for _, part in ipairs(character:GetDescendants()) do
            if part:IsA("BasePart") then
                if State._savedCollisions[part] == nil then
                    State._savedCollisions[part] = part.CanCollide
                end
                part.CanCollide = false
            end
        end
    end)
end

local function setNoclip(enabled)
    State.Noclip = enabled
    if enabled then
        startNoclip()
    else
        stopNoclip()
    end
end

local function setInfiniteJump(enabled)
    State.InfJump = enabled
    if State._jumpConnection then
        State._jumpConnection:Disconnect()
        State._jumpConnection = nil
    end
    if enabled then
        State._jumpConnection = UserInputService.JumpRequest:Connect(function()
            local humanoid = getHumanoid()
            if humanoid then
                humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
            end
        end)
    end
end

local function setAntiAFK(enabled)
    State.AntiAFK = enabled
    if State._afkConnection then
        State._afkConnection:Disconnect()
        State._afkConnection = nil
    end
    if enabled then
        State._afkConnection = LocalPlayer.Idled:Connect(function()
            VirtualUser:CaptureController()
            VirtualUser:ClickButton2(Vector2.zero)
        end)
    end
end

local originalLighting = {
    Ambient = Lighting.Ambient,
    OutdoorAmbient = Lighting.OutdoorAmbient,
    Brightness = Lighting.Brightness,
    ClockTime = Lighting.ClockTime,
    FogEnd = Lighting.FogEnd,
    GlobalShadows = Lighting.GlobalShadows,
}

local function setFullbright(enabled)
    State.Fullbright = enabled
    if enabled then
        Lighting.Ambient = Color3.fromRGB(178, 178, 178)
        Lighting.OutdoorAmbient = Color3.fromRGB(178, 178, 178)
        Lighting.Brightness = 3
        Lighting.ClockTime = 14
        Lighting.FogEnd = 1000000
        Lighting.GlobalShadows = false
    else
        for property, value in pairs(originalLighting) do
            pcall(function()
                Lighting[property] = value
            end)
        end
    end
end

local function getPlayerNames()
    local names = {}
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            table.insert(names, player.Name)
        end
    end
    table.sort(names)
    return names
end

local function getPlayerFromName(name)
    if not name or name == "None" then return nil end
    return Players:FindFirstChild(name)
end

local function removeESPFor(player)
    local drawings = State._espPlayers[player]
    if not drawings then return end
    for _, drawing in pairs(drawings) do
        pcall(function() drawing:Remove() end)
    end
    State._espPlayers[player] = nil
end

local function makeDrawing(kind)
    local drawing = Drawing.new(kind)
    drawing.Visible = false
    return drawing
end

local function addESPFor(player)
    if player == LocalPlayer or State._espPlayers[player] then return end

    local drawings = {
        box = makeDrawing("Square"),
        name = makeDrawing("Text"),
        health = makeDrawing("Square"),
        distance = makeDrawing("Text"),
    }

    drawings.box.Thickness = 1
    drawings.box.Filled = false
    drawings.box.Color = State.ESPColor

    drawings.name.Size = 14
    drawings.name.Center = true
    drawings.name.Outline = true
    drawings.name.Color = Color3.new(1, 1, 1)

    drawings.health.Thickness = 1
    drawings.health.Filled = true

    drawings.distance.Size = 12
    drawings.distance.Center = true
    drawings.distance.Outline = true
    drawings.distance.Color = Color3.new(1, 1, 1)

    State._espPlayers[player] = drawings
end

local function hideESP(drawings)
    for _, drawing in pairs(drawings) do
        drawing.Visible = false
    end
end

local function renderESP()
    local camera = Workspace.CurrentCamera
    if not camera then return end

    local localRoot = getRoot()
    for player, drawings in pairs(State._espPlayers) do
        local character = player.Character
        local root = getRoot(character)
        local humanoid = getHumanoid(character)
        local head = character and character:FindFirstChild("Head")

        if not player.Parent or not root or not humanoid or not head or humanoid.Health <= 0 then
            hideESP(drawings)
            continue
        end

        if State.ESPTeamCheck and LocalPlayer.Team and player.Team == LocalPlayer.Team then
            hideESP(drawings)
            continue
        end

        local distance = localRoot and (localRoot.Position - root.Position).Magnitude or 0
        if distance > State.ESPMaxDistance then
            hideESP(drawings)
            continue
        end

        local rootPosition, onScreen = camera:WorldToViewportPoint(root.Position)
        local headPosition = camera:WorldToViewportPoint(head.Position + Vector3.new(0, 0.5, 0))
        local feetPosition = camera:WorldToViewportPoint(root.Position - Vector3.new(0, 3, 0))
        if not onScreen or headPosition.Z <= 0 or feetPosition.Z <= 0 then
            hideESP(drawings)
            continue
        end

        local height = math.abs(headPosition.Y - feetPosition.Y)
        local width = height * 0.55
        local top = headPosition.Y
        local left = rootPosition.X - width / 2
        local healthRatio = math.clamp(humanoid.Health / math.max(humanoid.MaxHealth, 1), 0, 1)

        drawings.box.Color = State.ESPColor
        drawings.box.Size = Vector2.new(width, height)
        drawings.box.Position = Vector2.new(left, top)
        drawings.box.Visible = State.ESPBoxes

        drawings.name.Text = player.Name
        drawings.name.Position = Vector2.new(rootPosition.X, top - 18)
        drawings.name.Visible = State.ESPNames

        drawings.health.Size = Vector2.new(3, height * healthRatio)
        drawings.health.Position = Vector2.new(left - 6, top + height * (1 - healthRatio))
        drawings.health.Color = Color3.fromRGB(255 * (1 - healthRatio), 255 * healthRatio, 0)
        drawings.health.Visible = State.ESPHealth

        drawings.distance.Text = string.format("%dm", math.floor(distance))
        drawings.distance.Position = Vector2.new(rootPosition.X, feetPosition.Y + 3)
        drawings.distance.Visible = State.ESPDistance
    end
end

local function stopESP()
    if State._espConnection then
        State._espConnection:Disconnect()
        State._espConnection = nil
    end
    for player in pairs(State._espPlayers) do
        removeESPFor(player)
    end
end

local function startESP()
    stopESP()
    for _, player in ipairs(Players:GetPlayers()) do
        addESPFor(player)
    end
    State._espConnection = RunService.RenderStepped:Connect(renderESP)
end

local function setESP(enabled)
    State.ESP = enabled
    if enabled then startESP() else stopESP() end
end

local function refreshDropdown(dropdown, options, fallback)
    if not dropdown then return end
    if dropdown.Refresh then
        pcall(function() dropdown:Refresh(options) end)
    end
    if dropdown.SetValue and fallback then
        pcall(function() dropdown:SetValue(fallback) end)
    end
end

local Window = Library:Window({
    Name = "Solix Hub",
    Size = UDim2.new(0, 780, 0, 540),
    FadeSpeed = 0.2,
})

Library:Watermark("Solix | Utility Hub")
Library:KeybindList()

local PlayerPage = Window:Page({ Name = "Player", Columns = 2 })
local MovementSection = PlayerPage:Section({ Name = "Movement", Side = 1 })
local MovementOptions = PlayerPage:Section({ Name = "Movement Options", Side = 1 })
local PlayerListSection = PlayerPage:Section({ Name = "Players", Side = 2 })
local CharacterSection = PlayerPage:Section({ Name = "Character", Side = 2 })

MovementSection:Slider({
    Name = "Walk Speed", Flag = "WalkSpeed", Min = 16, Max = 500, Default = 16,
    Callback = applyWalkSpeed,
})

MovementSection:Dropdown({
    Name = "Speed Preset", Flag = "SpeedPreset",
    Options = { "Default", "Fast", "Very Fast", "Custom" }, Default = "Default",
    Callback = function(value)
        local presets = { Default = 16, Fast = 32, ["Very Fast"] = 60 }
        if presets[value] then applyWalkSpeed(presets[value]) end
    end,
})

MovementSection:Slider({
    Name = "Jump Power", Flag = "JumpPower", Min = 50, Max = 500, Default = 50,
    Callback = applyJumpPower,
})

MovementSection:Dropdown({
    Name = "Jump Preset", Flag = "JumpPreset",
    Options = { "Default", "High", "Very High", "Custom" }, Default = "Default",
    Callback = function(value)
        local presets = { Default = 50, High = 85, ["Very High"] = 130 }
        if presets[value] then applyJumpPower(presets[value]) end
    end,
})

MovementSection:Toggle({
    Name = "Fly", Flag = "FlyToggle", Default = false,
    Callback = setFly,
}):Keybind({ Flag = "FlyKeybind", Default = Enum.KeyCode.F, Mode = "Toggle" })

MovementSection:Slider({
    Name = "Fly Speed", Flag = "FlySpeed", Min = 20, Max = 500, Default = 60,
    Callback = function(value) State.FlySpeed = value end,
})

MovementOptions:Dropdown({
    Name = "Fly Direction", Flag = "FlyDirection",
    Options = { "Camera", "Character" }, Default = "Camera",
    Callback = function(value) State.FlyMode = value end,
})

MovementOptions:Toggle({
    Name = "Noclip", Flag = "NoclipToggle", Default = false,
    Callback = setNoclip,
}):Keybind({ Flag = "NoclipKeybind", Default = Enum.KeyCode.N, Mode = "Toggle" })

MovementOptions:Toggle({
    Name = "Infinite Jump", Flag = "InfJump", Default = false,
    Callback = setInfiniteJump,
})

local initialPlayerNames = getPlayerNames()
local playerDropdown = PlayerListSection:Dropdown({
    Name = "Select Player", Flag = "SelectedPlayer",
    Options = #initialPlayerNames > 0 and initialPlayerNames or { "None" }, Default = initialPlayerNames[1] or "None",
    Callback = function() end,
})

PlayerListSection:Button({
    Name = "Refresh Player List",
    Callback = function()
        local names = getPlayerNames()
        refreshDropdown(playerDropdown, #names > 0 and names or { "None" })
        notify("Players", string.format("Found %d players.", #names))
    end,
})

PlayerListSection:Dropdown({
    Name = "Teleport Position", Flag = "PlayerTPPosition",
    Options = { "Beside", "Behind", "Above" }, Default = "Beside",
    Callback = function(value) State.PlayerTPPosition = value end,
})

PlayerListSection:Button({
    Name = "Teleport To Player",
    Callback = function()
        local targetName = playerDropdown and playerDropdown.Value
        local target = getPlayerFromName(targetName)
        local targetRoot = target and getRoot(target.Character)
        local root = getRoot()
        if not root or not targetRoot then
            return notify("Teleport", "Select a player who has spawned.")
        end

        local offset = Vector3.new(3, 0, 0)
        if State.PlayerTPPosition == "Behind" then
            offset = -targetRoot.CFrame.LookVector * 3
        elseif State.PlayerTPPosition == "Above" then
            offset = Vector3.new(0, 6, 0)
        end
        root.CFrame = targetRoot.CFrame + offset
        notify("Teleport", "Moved to " .. target.Name .. ".")
    end,
})

CharacterSection:Button({
    Name = "Respawn Character",
    Callback = function()
        local humanoid = getHumanoid()
        if humanoid then humanoid.Health = 0 end
    end,
})

CharacterSection:Button({
    Name = "Full Heal",
    Callback = function()
        local humanoid = getHumanoid()
        if humanoid then
            humanoid.Health = humanoid.MaxHealth
            notify("Character", "Health restored.")
        end
    end,
})

local TPPage = Window:Page({ Name = "Teleport", Columns = 2 })
local CoordinateSection = TPPage:Section({ Name = "Coordinates", Side = 1 })
local WaypointSection = TPPage:Section({ Name = "Waypoints", Side = 2 })

local coordinates = { X = 0, Y = 0, Z = 0 }
for _, axis in ipairs({ "X", "Y", "Z" }) do
    CoordinateSection:Slider({
        Name = axis, Flag = "Coord" .. axis,
        Min = axis == "Y" and -1000 or -10000,
        Max = 10000, Default = 0,
        Callback = function(value) coordinates[axis] = value end,
    })
end

CoordinateSection:Dropdown({
    Name = "Coordinate Preset", Flag = "CoordinatePreset",
    Options = { "Origin", "High Above Map", "Below Map" }, Default = "Origin",
    Callback = function(value)
        if value == "Origin" then
            coordinates.X, coordinates.Y, coordinates.Z = 0, 0, 0
        elseif value == "High Above Map" then
            coordinates.Y = 500
        elseif value == "Below Map" then
            coordinates.Y = -100
        end
    end,
})

CoordinateSection:Button({
    Name = "Teleport To Coordinates",
    Callback = function()
        local root = getRoot()
        if root then
            root.CFrame = CFrame.new(coordinates.X, coordinates.Y, coordinates.Z)
            notify("Teleport", string.format("Moved to %.0f, %.0f, %.0f.", coordinates.X, coordinates.Y, coordinates.Z))
        end
    end,
})

local waypoints = {}
local waypointDropdown = WaypointSection:Dropdown({
    Name = "Saved Waypoint", Flag = "WaypointSelect",
    Options = { "None" }, Default = "None", Callback = function() end,
})

local function refreshWaypoints()
    local names = {}
    for name in pairs(waypoints) do table.insert(names, name) end
    table.sort(names)
    refreshDropdown(waypointDropdown, #names > 0 and names or { "None" })
end

WaypointSection:Button({
    Name = "Save Current Position",
    Callback = function()
        local root = getRoot()
        if not root then return notify("Waypoint", "Character is not ready.") end
        local index = 1
        while waypoints["Waypoint " .. index] do index += 1 end
        local name = "Waypoint " .. index
        waypoints[name] = root.CFrame
        refreshWaypoints()
        notify("Waypoint", "Saved " .. name .. ".")
    end,
})

WaypointSection:Button({
    Name = "Teleport To Waypoint",
    Callback = function()
        local selected = waypointDropdown and waypointDropdown.Value
        local root = getRoot()
        if not root or not waypoints[selected] then
            return notify("Waypoint", "Choose a saved waypoint first.")
        end
        root.CFrame = waypoints[selected]
        notify("Waypoint", "Moved to " .. selected .. ".")
    end,
})

WaypointSection:Button({
    Name = "Delete Selected Waypoint",
    Callback = function()
        local selected = waypointDropdown and waypointDropdown.Value
        if not selected or not waypoints[selected] then
            return notify("Waypoint", "Choose a waypoint to delete.")
        end
        waypoints[selected] = nil
        refreshWaypoints()
        notify("Waypoint", "Deleted " .. selected .. ".")
    end,
})

local VisualPage = Window:Page({ Name = "Visuals", Columns = 2 })
local WorldSection = VisualPage:Section({ Name = "World", Side = 1 })
local ESPSection = VisualPage:Section({ Name = "Player ESP", Side = 2 })
local ESPOptions = VisualPage:Section({ Name = "ESP Options", Side = 2 })

WorldSection:Toggle({
    Name = "Fullbright", Flag = "Fullbright", Default = false,
    Callback = setFullbright,
})

WorldSection:Dropdown({
    Name = "Lighting Preset", Flag = "LightingPreset",
    Options = { "Original", "Bright", "Night" }, Default = "Original",
    Callback = function(value)
        if value == "Original" then
            setFullbright(false)
        elseif value == "Bright" then
            setFullbright(true)
        elseif value == "Night" then
            setFullbright(false)
            Lighting.ClockTime = 0
            Lighting.Brightness = 0.5
        end
    end,
})

ESPSection:Toggle({
    Name = "Player ESP", Flag = "ESP", Default = false,
    Callback = setESP,
})

ESPSection:Toggle({
    Name = "Boxes", Flag = "ESPBoxes", Default = true,
    Callback = function(value) State.ESPBoxes = value end,
})

ESPSection:Toggle({
    Name = "Names", Flag = "ESPNames", Default = true,
    Callback = function(value) State.ESPNames = value end,
})

ESPSection:Toggle({
    Name = "Health Bars", Flag = "ESPHealth", Default = true,
    Callback = function(value) State.ESPHealth = value end,
})

ESPOptions:Toggle({
    Name = "Distance", Flag = "ESPDistance", Default = false,
    Callback = function(value) State.ESPDistance = value end,
})

ESPOptions:Toggle({
    Name = "Team Check", Flag = "ESPTeamCheck", Default = false,
    Callback = function(value) State.ESPTeamCheck = value end,
})

ESPOptions:Slider({
    Name = "Max Distance", Flag = "ESPMaxDistance", Min = 100, Max = 5000, Default = 1500,
    Callback = function(value) State.ESPMaxDistance = value end,
})

ESPOptions:Dropdown({
    Name = "ESP Colour", Flag = "ESPColour",
    Options = { "Pink", "White", "Red", "Cyan", "Green" }, Default = "Pink",
    Callback = function(value)
        local colours = {
            Pink = Color3.fromRGB(209, 37, 109),
            White = Color3.new(1, 1, 1),
            Red = Color3.fromRGB(255, 65, 65),
            Cyan = Color3.fromRGB(70, 220, 255),
            Green = Color3.fromRGB(80, 255, 120),
        }
        State.ESPColor = colours[value] or State.ESPColor
    end,
})

local MiscPage = Window:Page({ Name = "Misc", Columns = 2 })
local UtilitySection = MiscPage:Section({ Name = "Utility", Side = 1 })
local ServerSection = MiscPage:Section({ Name = "Server", Side = 2 })

UtilitySection:Toggle({
    Name = "Anti-AFK", Flag = "AntiAFK", Default = false,
    Callback = setAntiAFK,
})

UtilitySection:Dropdown({
    Name = "Anti-AFK Behaviour", Flag = "AntiAFKMode",
    Options = { "Mouse Activity", "Disabled" }, Default = "Mouse Activity",
    Callback = function(value)
        setAntiAFK(value == "Mouse Activity")
    end,
})

ServerSection:Button({
    Name = "Rejoin Server",
    Callback = function()
        pcall(function() TeleportService:Teleport(game.PlaceId, LocalPlayer) end)
    end,
})

ServerSection:Button({
    Name = "Copy Job ID",
    Callback = function()
        if setclipboard then
            setclipboard(tostring(game.JobId))
            notify("Clipboard", "Job ID copied.")
        else
            notify("Clipboard", "Clipboard function is unavailable.")
        end
    end,
})

ServerSection:Button({
    Name = "Copy Server Link",
    Callback = function()
        if setclipboard then
            setclipboard(string.format("https://www.roblox.com/games/%s?gameInstanceId=%s", game.PlaceId, game.JobId))
            notify("Clipboard", "Server link copied.")
        end
    end,
})

local defaultFOV = Camera and Camera.FieldOfView or 70
local CameraSection = MiscPage:Section({ Name = "Camera", Side = 1 })
CameraSection:Slider({
    Name = "Field Of View", Flag = "FOV", Min = 30, Max = 120, Default = defaultFOV,
    Callback = function(value)
        local camera = Workspace.CurrentCamera
        if camera then camera.FieldOfView = value end
    end,
})

CameraSection:Button({
    Name = "Reset Field Of View",
    Callback = function()
        local camera = Workspace.CurrentCamera
        if camera then camera.FieldOfView = defaultFOV end
    end,
})

local function cleanup()
    setFly(false)
    setNoclip(false)
    setInfiniteJump(false)
    setAntiAFK(false)
    setESP(false)
    setFullbright(false)
    applyWalkSpeed(16)
    applyJumpPower(50)
    local camera = Workspace.CurrentCamera
    if camera then camera.FieldOfView = defaultFOV end
end

LocalPlayer.CharacterAdded:Connect(function()
    task.wait(0.75)
    applyWalkSpeed(State.WalkSpeed)
    applyJumpPower(State.JumpPower)
    if State.Noclip then
        stopNoclip()
        startNoclip()
    end
    if State.Fly then
        startFly()
    end
end)

Players.PlayerAdded:Connect(function(player)
    if State.ESP then addESPFor(player) end
    task.defer(function()
        local names = getPlayerNames()
        refreshDropdown(playerDropdown, #names > 0 and names or { "None" })
    end)
end)

Players.PlayerRemoving:Connect(function(player)
    removeESPFor(player)
    task.defer(function()
        local names = getPlayerNames()
        refreshDropdown(playerDropdown, #names > 0 and names or { "None" })
    end)
end)

ServerSection:Button({
    Name = "Unload Hub",
    Callback = function()
        cleanup()
        if Library and Library.Unload then Library:Unload() end
    end,
})

applyWalkSpeed(State.WalkSpeed)
applyJumpPower(State.JumpPower)
notify("Solix Hub", "Loaded. RightControl toggles the UI.", 5)
