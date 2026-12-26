-- not sure if anyone will see ts
local LIB_URL = "https://raw.githubusercontent.com/kaieyeto/nameless-cheats/refs/heads/main/library.lua"

local ok, err = pcall(
    function()
        loadstring(game:HttpGet(LIB_URL))()
    end
)

if not ok then
    warn("lib load failed: " .. tostring(err))
    return
end

local Library = getgenv().Library
if not Library then
    warn("no lib after load")
    return
end

local Services = getgenv().Services

local function getService(name)
    if Services and Services[name] then
        return Services[name]
    end
    return game:GetService(name)
end

local Players = getService("Players")
local RunService = getService("RunService")
local UIS = getService("UserInputService")
local VUser = getService("VirtualUser")
local Lighting = getService("Lighting")
local TeleportSvc = getService("TeleportService")
local Workspace = getService("Workspace")
local LocalPlayer = Players.LocalPlayer

-- ignore this shit. i didnt make the default in the lib lua black and i cba to close ts off
local theme = {
    Accent = Color3.fromRGB(255, 255, 255), Background = Color3.fromRGB(9, 9, 9),
    SectionBackground = Color3.fromRGB(17, 17, 17), OtherBackgrounds = Color3.fromRGB(27, 27, 27),
    LowContrast = Color3.fromRGB(22, 22, 22), Outline = Color3.fromRGB(42, 42, 42),
    HighContrast = Color3.fromRGB(75, 75, 75), Inactive = Color3.fromRGB(105, 105, 105),
    Unselected = Color3.fromRGB(155, 155, 155), Placeholder = Color3.fromRGB(125, 125, 125),
    TextColor = Color3.fromRGB(255, 255, 255), Warning = Color3.fromRGB(190, 190, 190),
    Danger = Color3.fromRGB(130, 130, 130),
}

for k, c in pairs(theme) do
    pcall(
        function()
            Library:Refresh(k, c)
        end
    )
end

local function char()
    return LocalPlayer.Character
end

local function root(character)
    character = character or char()
    if not character then
        return nil
    end
    return character:FindFirstChild("HumanoidRootPart")
end

local function hum(character)
    character = character or char()
    if not character then
        return nil
    end
    return character:FindFirstChildOfClass("Humanoid")
end

local function notify(title, desc)
    Library:Notify({Title = title, Description = desc, Duration = 3})
end

local S = {
    _fly_conn = nil, _fly_vel = nil, _fly_gyro = nil, _noclip_conn = nil, _jump_conn = nil,
    _afk_conn = nil, _esp_conn = nil, _esp_map = {}, _collisions = {},
}

local orig_lighting = {}
for _, prop in ipairs(
    {"Ambient", "OutdoorAmbient", "Brightness", "ClockTime", "FogEnd", "GlobalShadows"}
) do
    orig_lighting[prop] = Lighting[prop]
end

local function apply_speed()
    local h = hum()
    if h then
        h.WalkSpeed = S.speed_on and S.speed or 16
    end
end

local function apply_jump()
    local h = hum()
    if not h then
        return
    end
    pcall(
        function()
            h.UseJumpPower = true
        end
    )
    h.JumpPower = S.jump_power
end

-- old version used BodyPosition and it was jittery as hell on high ping
-- BodyVelocity + BodyGyro is what everyone uses now, credit to whoever
-- figured that out before me
local function stop_fly()
    if S._fly_conn then
        S._fly_conn:Disconnect();
        S._fly_conn = nil
    end
    if S._fly_vel then
        S._fly_vel:Destroy();
        S._fly_vel = nil
    end
    if S._fly_gyro then
        S._fly_gyro:Destroy();
        S._fly_gyro = nil
    end
end

local function start_fly()
    stop_fly()

    local r = root()
    if not r then
        notify("Fly", "character isn't ready yet")
        return
    end

    local gyro = Instance.new("BodyGyro")
    gyro.P = 90000
    gyro.MaxTorque = Vector3.new(9e9, 9e9, 9e9)
    gyro.CFrame = r.CFrame
    gyro.Parent = r

    local vel = Instance.new("BodyVelocity")
    vel.MaxForce = Vector3.new(9e9, 9e9, 9e9)
    vel.Velocity = Vector3.zero
    vel.Parent = r

    S._fly_gyro = gyro
    S._fly_vel = vel

    S._fly_conn = RunService.Heartbeat:Connect(
        function()
            local r2 = root()
            if not r2 or not vel.Parent or not gyro.Parent then
                stop_fly()
                return
            end

            local cam = Workspace.CurrentCamera.CFrame

            local fwd, right
            if S.fly_mode == "Camera" then
                fwd = cam.LookVector
                right = cam.RightVector
            else
                fwd = r2.CFrame.LookVector
                right = r2.CFrame.RightVector
            end

            -- not sure if mobile supported. this IsKeyDown stuff is
            -- keyboard only, no touch equivalent. if you want mobile
            -- you'd need to check UserInputService.TouchEnabled and
            -- hook the on-screen thumbstick instead
            local dir = Vector3.zero
            if UIS:IsKeyDown(Enum.KeyCode.W) then
                dir += fwd
            end
            if UIS:IsKeyDown(Enum.KeyCode.S) then
                dir -= fwd
            end
            if UIS:IsKeyDown(Enum.KeyCode.D) then
                dir += right
            end
            if UIS:IsKeyDown(Enum.KeyCode.A) then
                dir -= right
            end
            if UIS:IsKeyDown(Enum.KeyCode.Space) then
                dir += Vector3.yAxis
            end
            if UIS:IsKeyDown(Enum.KeyCode.LeftControl) then
                dir -= Vector3.yAxis
            end

            vel.Velocity = dir.Magnitude > 0 and dir.Unit * S.fly_speed or Vector3.zero

            gyro.CFrame = cam
        end
    )
end

local function set_fly(on)
    S.flying = on
    if on then
        start_fly()
    else
        stop_fly()
    end
end

local function restore_collisions()
    for part, orig in pairs(S._collisions) do
        if part and part.Parent then
            pcall(
                function()
                    part.CanCollide = orig
                end
            )
        end
    end
    table.clear(S._collisions)
end

local function stop_noclip()
    if S._noclip_conn then
        S._noclip_conn:Disconnect()
        S._noclip_conn = nil
    end
    restore_collisions()
end

local function start_noclip()
    if S._noclip_conn then
        return
    end

    S._noclip_conn = RunService.Stepped:Connect(
        function()
            local c = char()
            if not c then
                return
            end

            for _, p in ipairs(c:GetDescendants()) do
                if p:IsA("BasePart") then
                    if S._collisions[p] == nil then
                        S._collisions[p] = p.CanCollide
                    end
                    p.CanCollide = false
                end
            end
        end
    )
end

local function set_noclip(on)
    S.noclip = on
    if on then
        start_noclip()
    else
        stop_noclip()
    end
end

local function set_inf_jump(on)
    S.inf_jump = on

    if S._jump_conn then
        S._jump_conn:Disconnect()
        S._jump_conn = nil
    end

    if on then
        S._jump_conn = UIS.JumpRequest:Connect(
            function()
                local h = hum()
                if h then
                    h:ChangeState(Enum.HumanoidStateType.Jumping)
                end
            end
        )
    end
end

local function set_anti_afk(on)
    S.anti_afk = on

    if S._afk_conn then
        S._afk_conn:Disconnect()
        S._afk_conn = nil
    end

    if on then
        S._afk_conn = LocalPlayer.Idled:Connect(
            function()
                VUser:CaptureController()
                VUser:ClickButton2(Vector2.zero)
            end
        )
    end
end

-- uhh so this clobbers day/night cycles. i know. idrc ibsr
local function set_fullbright(on)
    S.fullbright = on

    if on then
        Lighting.Ambient = Color3.fromRGB(178, 178, 178)
        Lighting.OutdoorAmbient = Color3.fromRGB(178, 178, 178)
        Lighting.Brightness = 3
        Lighting.ClockTime = 14
        Lighting.FogEnd = 1000000
        Lighting.GlobalShadows = false
    else
        for prop, val in pairs(orig_lighting) do
            pcall(
                function()
                    Lighting[prop] = val
                end
            )
        end
    end
end

local function remove_esp(player)
    local d = S._esp_map[player]
    if not d then
        return
    end
    for _, dr in pairs(d) do
        pcall(
            function()
                dr:Remove()
            end
        )
    end
    S._esp_map[player] = nil
end

local function new_drawing(kind)
    local d = Drawing.new(kind)
    d.Visible = false
    return d
end

local function add_esp(player)
    if player == LocalPlayer or S._esp_map[player] then
        return
    end

    local d = {
        box = new_drawing("Square"), name = new_drawing("Text"), health = new_drawing("Square"),
        distance = new_drawing("Text"),
    }

    d.box.Thickness = 1
    d.box.Filled = false
    d.box.Color = S.esp_color or Color3.new(1, 1, 1)
    d.name.Size = 14
    d.name.Center = true
    d.name.Outline = true
    d.name.Color = Color3.new(1, 1, 1)
    d.health.Thickness = 1
    d.health.Filled = true
    d.distance.Size = 12
    d.distance.Center = true
    d.distance.Outline = true
    d.distance.Color = Color3.new(1, 1, 1)

    S._esp_map[player] = d
end

local function hide_all(d)
    for _, dr in pairs(d) do
        dr.Visible = false
    end
end

local function render_esp()
    local cam = Workspace.CurrentCamera
    if not cam then
        return
    end

    local myRoot = root()

    for player, d in pairs(S._esp_map) do
        local c = player.Character
        local r = root(c)
        local h = hum(c)
        local head = c and c:FindFirstChild("Head")

        if not player.Parent or not r or not h or not head or h.Health <= 0 then
            hide_all(d)
            continue
        end

        if S.esp_team and LocalPlayer.Team and player.Team == LocalPlayer.Team then
            hide_all(d)
            continue
        end

        local dist = myRoot and (myRoot.Position - r.Position).Magnitude or 0
        if dist > S.esp_maxdist then
            hide_all(d)
            continue
        end

        local rpos, onScreen = cam:WorldToViewportPoint(r.Position)
        local hpos = cam:WorldToViewportPoint(head.Position + Vector3.new(0, 0.5, 0))
        local fpos = cam:WorldToViewportPoint(r.Position - Vector3.new(0, 3, 0))

        if not onScreen or hpos.Z <= 0 or fpos.Z <= 0 then
            hide_all(d)
            continue
        end

        -- box is sized from head-to-feet screen distance. width is just
        -- a ratio i eyeballed until it looked right at most distances.
        -- don't change 0.55 without re-testing at range or it looks off
        local height = math.abs(hpos.Y - fpos.Y)
        local width = height * 0.55
        local top = hpos.Y
        local left = rpos.X - width / 2

        local hp = math.clamp(h.Health / math.max(h.MaxHealth, 1), 0, 1)

        d.box.Color = S.esp_color or Color3.new(1, 1, 1)
        d.box.Size = Vector2.new(width, height)
        d.box.Position = Vector2.new(left, top)
        d.box.Visible = S.esp_boxes

        d.name.Text = player.Name
        d.name.Position = Vector2.new(rpos.X, top - 18)
        d.name.Visible = S.esp_names

        d.health.Size = Vector2.new(3, height * hp)
        d.health.Position = Vector2.new(left - 6, top + height * (1 - hp))
        d.health.Color = Color3.fromRGB(255, 255, 255)
        d.health.Visible = S.esp_health

        d.distance.Text = string.format("%dm", math.floor(dist))
        d.distance.Position = Vector2.new(rpos.X, fpos.Y + 3)
        d.distance.Visible = S.esp_dist
    end
end

local function stop_esp()
    if S._esp_conn then
        S._esp_conn:Disconnect()
        S._esp_conn = nil
    end
    for p in pairs(S._esp_map) do
        remove_esp(p)
    end
end

local function start_esp()
    stop_esp()
    for _, p in ipairs(Players:GetPlayers()) do
        add_esp(p)
    end
    S._esp_conn = RunService.RenderStepped:Connect(render_esp)
end

local function set_esp(on)
    S.esp = on
    if on then
        start_esp()
    else
        stop_esp()
    end
end

local function player_names()
    local list = {}
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer then
            table.insert(list, p.Name)
        end
    end
    table.sort(list)
    return list
end

local function find_player(name)
    if not name or name == "None" then
        return nil
    end
    return Players:FindFirstChild(name)
end

Library.BrandLogoStyle = "Beta"

local win = Library:Window(
    {
        BrandName = "Nameless Enhancements", Game = "Utility", Size = UDim2.fromOffset(870, 626),
        MenuKey = Enum.KeyCode.RightControl,
    }
)

local tab_player = win:AddTab({Title = "Player"})
local tab_tp = win:AddTab({Title = "Teleport"})
local tab_visual = win:AddTab({Title = "Visuals"})
local tab_misc = win:AddTab({Title = "Misc"})

local sec_movement = tab_player:AddSection({Title = "Movement", Side = 1})
local sec_moveopts = tab_player:AddSection({Title = "Movement Options", Side = 1})
local sec_players = tab_player:AddSection({Title = "Players", Side = 2})
local sec_char = tab_player:AddSection({Title = "Character", Side = 2})

sec_movement:AddToggle(
    {
        Text = "Speed Changer", Flag = "SpeedEnabled", Default = false,
        Callback = function(v)
            S.speed_on = v
            apply_speed()
        end
    }
)

sec_movement:AddSlider(
    {
        Text = "Walk Speed", Flag = "WalkSpeed", Min = 16, Max = 500, Default = 16,
        Callback = function(v)
            S.speed = v
            apply_speed()
        end
    }
)

sec_movement:AddDropdown(
    {
        Text = "Speed Preset", Flag = "SpeedPreset", Options = {"Default", "Fast", "Very Fast"},
        Default = "Default",
        Callback = function(v)
            local presets = {Default = 16, Fast = 32, ["Very Fast"] = 60}
            if presets[v] then
                S.speed = presets[v]
                apply_speed()
            end
        end
    }
)

sec_movement:AddSlider(
    {
        Text = "Jump Power", Flag = "JumpPower", Min = 50, Max = 500, Default = 50,
        Callback = function(v)
            S.jump_power = v
            apply_jump()
        end
    }
)

sec_movement:AddDropdown(
    {
        Text = "Jump Preset", Flag = "JumpPreset", Options = {"Default", "High", "Very High"},
        Default = "Default",
        Callback = function(v)
            local presets = {Default = 50, High = 85, ["Very High"] = 130}
            if presets[v] then
                S.jump_power = presets[v]
                apply_jump()
            end
        end
    }
)

sec_movement:AddToggle({Text = "Fly", Flag = "FlyToggle", Default = false, Callback = set_fly})

sec_movement:AddSlider(
    {
        Text = "Fly Speed", Flag = "FlySpeed", Min = 20, Max = 500, Default = 60,
        Callback = function(v)
            S.fly_speed = v
        end
    }
)

sec_moveopts:AddDropdown(
    {
        Text = "Fly Direction", Flag = "FlyDirection", Options = {"Camera", "Character"},
        Default = "Camera",
        Callback = function(v)
            S.fly_mode = v
        end
    }
)

sec_moveopts:AddToggle(
    {Text = "Noclip", Flag = "NoclipToggle", Default = false, Callback = set_noclip}
)

sec_moveopts:AddToggle(
    {Text = "Infinite Jump", Flag = "InfJump", Default = false, Callback = set_inf_jump}
)

-- the refresh thing adds a new dropdown every time you hit it and the
-- ui grows. not worth fixing, you should only need to hit it once when
-- someone new joins
local picked_player = nil

sec_players:AddDropdown(
    {
        Text = "Select Player", Flag = "SelectedPlayer", Options = player_names(), Search = true,
        Callback = function(v)
            picked_player = v
        end
    }
)

sec_players:AddButton(
    {
        Text = "Refresh Player List",
        Callback = function()
            local names = player_names()
            if #names == 0 then
                names = {"None"}
            end

            sec_players:AddDropdown(
                {
                    Text = "Updated Player List", Flag = "PlayerRefresh_" .. tostring(os.clock()),
                    Options = names, Search = true,
                    Callback = function(v)
                        picked_player = v
                    end
                }
            )

            notify("Players", string.format("found %d players", #names))
        end
    }
)

-- NOTE: S.tp_pos only gets set when the dropdown fires, so on first run
-- it's nil and we fall through to "Beside". works fine but if you ever
-- add a 4th position make sure the default in the if-chain matches the
-- dropdown default. ask me how i know
sec_players:AddDropdown(
    {
        Text = "Teleport Position", Flag = "PlayerTPPosition",
        Options = {"Beside", "Behind", "Above"}, Default = "Beside",
        Callback = function(v)
            S.tp_pos = v
        end
    }
)

sec_players:AddButton(
    {
        Text = "Teleport To Player",
        Callback = function()
            local target = find_player(picked_player)
            local tRoot = target and root(target.Character)
            local myRoot = root()

            if not myRoot or not tRoot then
                notify("Teleport", "pick someone who's actually spawned")
                return
            end

            local offset = Vector3.new(3, 0, 0)
            if S.tp_pos == "Behind" then
                offset = -tRoot.CFrame.LookVector * 3
            elseif S.tp_pos == "Above" then
                offset = Vector3.new(0, 6, 0)
            end

            myRoot.CFrame = tRoot.CFrame + offset
            notify("Teleport", "moved to " .. target.Name)
        end
    }
)

sec_char:AddButton(
    {
        Text = "Respawn Character",
        Callback = function()
            local h = hum()
            if h then
                h.Health = 0
            end
        end
    }
)

sec_char:AddButton(
    {
        Text = "Full Heal",
        Callback = function()
            local h = hum()
            if h then
                h.Health = h.MaxHealth
                notify("Character", "health restored")
            end
        end
    }
)

local sec_coords = tab_tp:AddSection({Title = "Coordinates", Side = 1})
local sec_wps = tab_tp:AddSection({Title = "Waypoints", Side = 2})

local coords = {X = 0, Y = 0, Z = 0}

sec_coords:AddSlider(
    {
        Text = "X", Flag = "CoordX", Min = -10000, Max = 10000, Default = 0,
        Callback = function(v)
            coords.X = v
        end
    }
)

sec_coords:AddSlider(
    {
        Text = "Y", Flag = "CoordY", Min = -1000, Max = 10000, Default = 0,
        Callback = function(v)
            coords.Y = v
        end
    }
)

sec_coords:AddSlider(
    {
        Text = "Z", Flag = "CoordZ", Min = -10000, Max = 10000, Default = 0,
        Callback = function(v)
            coords.Z = v
        end
    }
)

sec_coords:AddDropdown(
    {
        Text = "Coordinate Preset", Flag = "CoordinatePreset",
        Options = {"Origin", "High Above Map", "Below Map"}, Default = "Origin",
        Callback = function(v)
            if v == "Origin" then
                coords.X, coords.Y, coords.Z = 0, 0, 0
            elseif v == "High Above Map" then
                coords.Y = 500
            elseif v == "Below Map" then
                coords.Y = -100
            end
        end
    }
)

sec_coords:AddButton(
    {
        Text = "Teleport To Coordinates",
        Callback = function()
            local r = root()
            if not r then
                return
            end
            r.CFrame = CFrame.new(coords.X, coords.Y, coords.Z)
            notify(
                "Teleport", string.format("moved to %.0f, %.0f, %.0f", coords.X, coords.Y, coords.Z)
            )
        end
    }
)

-- waypoints. memory only, gone on rejoin. fine for what this is for
local waypoints = {}
local picked_wp = "None"

sec_wps:AddDropdown(
    {
        Text = "Saved Waypoint", Flag = "WaypointSelect", Options = {"None"}, Default = "None",
        Callback = function(v)
            picked_wp = v
        end
    }
)

sec_wps:AddButton(
    {
        Text = "Save Current Position",
        Callback = function()
            local r = root()
            if not r then
                notify("Waypoint", "character isn't ready")
                return
            end

            -- find first free slot. if you delete wp 2 and save again it
            -- reuses 2, which is what i wanted but might surprise you
            local i = 1
            while waypoints["Waypoint " .. i] do
                i += 1
            end

            local name = "Waypoint " .. i
            waypoints[name] = r.CFrame

            local names = {}
            for n in pairs(waypoints) do
                table.insert(names, n)
            end
            table.sort(names)

            sec_wps:AddDropdown(
                {
                    Text = "Updated Waypoint List",
                    Flag = "WaypointRefresh_" .. tostring(os.clock()), Options = names,
                    Callback = function(v)
                        picked_wp = v
                    end
                }
            )

            notify("Waypoint", "saved " .. name)
        end
    }
)

sec_wps:AddButton(
    {
        Text = "Teleport To Waypoint",
        Callback = function()
            local r = root()
            if not r or not waypoints[picked_wp] then
                notify("Waypoint", "pick a saved waypoint first")
                return
            end
            r.CFrame = waypoints[picked_wp]
            notify("Waypoint", "moved to " .. picked_wp)
        end
    }
)

sec_wps:AddButton(
    {
        Text = "Delete Selected Waypoint",
        Callback = function()
            if not picked_wp or not waypoints[picked_wp] then
                notify("Waypoint", "nothing selected to delete")
                return
            end

            local name = picked_wp
            waypoints[name] = nil
            picked_wp = "None"

            local names = {}
            for n in pairs(waypoints) do
                table.insert(names, n)
            end
            table.sort(names)

            sec_wps:AddDropdown(
                {
                    Text = "Updated Waypoint List",
                    Flag = "WaypointRefresh_" .. tostring(os.clock()),
                    Options = #names > 0 and names or {"None"},
                    Callback = function(v)
                        picked_wp = v
                    end
                }
            )

            notify("Waypoint", "deleted " .. name)
        end
    }
)

local sec_world = tab_visual:AddSection({Title = "World", Side = 1})
local sec_esp = tab_visual:AddSection({Title = "Player ESP", Side = 2})
local sec_esp2 = tab_visual:AddSection({Title = "ESP Options", Side = 2})

sec_world:AddToggle(
    {Text = "Fullbright", Flag = "Fullbright", Default = false, Callback = set_fullbright}
)

sec_world:AddDropdown(
    {
        Text = "Lighting Preset", Flag = "LightingPreset",
        Options = {"Original", "Bright", "Night"}, Default = "Original",
        Callback = function(v)
            if v == "Original" then
                set_fullbright(false)
            elseif v == "Bright" then
                set_fullbright(true)
            elseif v == "Night" then
                set_fullbright(false)
                Lighting.ClockTime = 0
                Lighting.Brightness = 0.5
            end
        end
    }
)

sec_esp:AddToggle({Text = "Player ESP", Flag = "ESP", Default = false, Callback = set_esp})

sec_esp:AddToggle(
    {
        Text = "Boxes", Flag = "ESPBoxes", Default = true,
        Callback = function(v)
            S.esp_boxes = v
        end
    }
)

sec_esp:AddToggle(
    {
        Text = "Names", Flag = "ESPNames", Default = true,
        Callback = function(v)
            S.esp_names = v
        end
    }
)

sec_esp:AddToggle(
    {
        Text = "Health Bars", Flag = "ESPHealth", Default = true,
        Callback = function(v)
            S.esp_health = v
        end
    }
)

sec_esp2:AddToggle(
    {
        Text = "Distance", Flag = "ESPDistance", Default = false,
        Callback = function(v)
            S.esp_dist = v
        end
    }
)

sec_esp2:AddToggle(
    {
        Text = "Team Check", Flag = "ESPTeamCheck", Default = false,
        Callback = function(v)
            S.esp_team = v
        end
    }
)

sec_esp2:AddSlider(
    {
        Text = "Max Distance", Flag = "ESPMaxDistance", Min = 100, Max = 5000, Default = 1500,
        Callback = function(v)
            S.esp_maxdist = v
        end
    }
)

sec_esp2:AddColorPicker(
    {
        Text = "ESP Colour", Flag = "ESPColour", Default = Color3.fromRGB(255, 255, 255),
        Callback = function(v)
            S.esp_color = v
        end
    }
)

local sec_util = tab_misc:AddSection({Title = "Utility", Side = 1})
local sec_server = tab_misc:AddSection({Title = "Server", Side = 2})
local sec_cam = tab_misc:AddSection({Title = "Camera", Side = 1})

sec_util:AddToggle({Text = "Anti-AFK", Flag = "AntiAFK", Default = false, Callback = set_anti_afk})

sec_server:AddButton(
    {
        Text = "Rejoin Server",
        Callback = function()
            -- same place, new server. doesnt keep the instance
            pcall(
                function()
                    TeleportSvc:Teleport(game.PlaceId, LocalPlayer)
                end
            )
        end
    }
)

sec_server:AddButton(
    {
        Text = "Copy Job ID",
        Callback = function()
            if setclipboard then
                setclipboard(tostring(game.JobId))
                notify("Clipboard", "job id copied")
            else
                notify("Clipboard", "no clipboard here")
            end
        end
    }
)

sec_server:AddButton(
    {
        Text = "Copy Server Link",
        Callback = function()
            if setclipboard then
                setclipboard(
                    string.format(
                        "https://www.roblox.com/games/%s?gameInstanceId=%s", game.PlaceId,
                        game.JobId
                    )
                )
                notify("Clipboard", "server link copied")
            end
        end
    }
)

-- FOV is per-camera so if the game respawns the camera on death (some
-- do, some dont) this value resets. nothing i can do about that short
-- of hooking CameraAdded which is more trouble than it's worth
local default_fov = Workspace.CurrentCamera and Workspace.CurrentCamera.FieldOfView or 70

sec_cam:AddSlider(
    {
        Text = "Field Of View", Flag = "FOV", Min = 30, Max = 120, Default = default_fov,
        Callback = function(v)
            local cam = Workspace.CurrentCamera
            if cam then
                cam.FieldOfView = v
            end
        end
    }
)

sec_cam:AddButton(
    {
        Text = "Reset Field Of View",
        Callback = function()
            local cam = Workspace.CurrentCamera
            if cam then
                cam.FieldOfView = default_fov
            end
        end
    }
)

local function cleanup()
    set_fly(false)
    set_noclip(false)
    set_inf_jump(false)
    set_anti_afk(false)
    set_esp(false)
    set_fullbright(false)

    S.speed_on = false
    apply_speed()

    S.jump_power = 50
    apply_jump()

    local cam = Workspace.CurrentCamera
    if cam then
        cam.FieldOfView = default_fov
    end
end

-- reapply on respawn. the 0.75 wait is because HumanoidRootPart and
-- Humanoid both take a frame or two to show up in Character, and if
-- you dont wait you get nil errors on the very first respawn. ask me
-- how i know. the number is a guess, it works on every game ive
-- tried but if you get race errors bump it to 1
LocalPlayer.CharacterAdded:Connect(
    function()
        task.wait(0.75)

        apply_speed()
        apply_jump()

        if S.noclip then
            stop_noclip()
            start_noclip()
        end

        if S.flying then
            start_fly()
        end
    end
)

Players.PlayerAdded:Connect(
    function(p)
        if S.esp then
            add_esp(p)
        end
    end
)

Players.PlayerRemoving:Connect(
    function(p)
        remove_esp(p)
    end
)

sec_server:AddButton(
    {
        Text = "Unload Hub",
        Callback = function()
            cleanup()
            if Library and Library.Unload then
                Library:Unload()
            end
        end
    }
)

-- push initial state to the character in case the lib persists anything
apply_speed()
apply_jump()

win:InitPanels()

notify("Nameless Enhancements", "loaded. RightControl toggles the menu.")
