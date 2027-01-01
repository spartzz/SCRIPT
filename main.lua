--[[
	Cokeboys — LocalScript (Galaxy Edition · Happy New Year! 2027)
	Put this in: StarterPlayer > StarterPlayerScripts

	Controls
	  RightShift ........ show / hide the window
	  Hold Left Mouse ... head lock aimbot (M1)
	  Header drag ....... move the window
	  "–" button ........ minimize / restore

	Config tab:
	  Save Config ....... writes cokeboys_config.json
	  Load Config ....... restores Settings + Excluded
	  Delete Config ..... removes saved file
	  Auto Load on Join . automatically loads saved config on execute/rejoin
	  Auto Save on Change saves automatically 0.7s after any change

	Skin Changer tab:
	  Get All Skins ..... loads ScriptBlox RIVALS Open Source Skin Changer
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local HttpService = game:GetService("HttpService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local Camera = Workspace.CurrentCamera

local CONFIG_FILE = "cokeboys_config.json"
local ConfigControls = {}
local ConfigOnChange = nil

Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
	Camera = Workspace.CurrentCamera
end)

pcall(function()
	RunService:UnbindFromRenderStep("CokeboysLock")
end)
pcall(function()
	RunService:UnbindFromRenderStep("AimHubLock")
end)
for _, name in ipairs({ "CokeboysUI", "CokeboysKey", "CokeboysESP", "AimHubUI", "AimHubKey", "AimHubESP" }) do
	local old = PlayerGui:FindFirstChild(name)
	if old then
		old:Destroy()
	end
end

----------------------------------------------------------------------
-- SETTINGS
----------------------------------------------------------------------
local Settings = {
	-- Combat
	Aimbot = true,
	FOVCircle = true,
	FOVRadius = 250,
	AimSpeed = 100,
	AimPart = "Head",
	AimKey = "M1",
	Sticky = true,
	Prediction = 0,

	-- Visuals
	ESP = false,
	ESPNames = true,
	ESPHealth = true,
	ESPDistance = true,
	ESPTeam = true,
	ESPRange = 5000,

	-- General
	TeamCheck = true,
	TargetNPCs = true,
	ShowStatus = true,
	WallCheck = true,
	MaxDistance = 3000,

	-- Config
	AutoLoad = true,
	AutoSave = true,
}

local THEME = {
	Background = Color3.fromRGB(14, 8, 32),
	Surface = Color3.fromRGB(30, 19, 62),
	Surface2 = Color3.fromRGB(46, 29, 92),
	Stroke = Color3.fromRGB(84, 58, 150),
	Accent = Color3.fromRGB(168, 85, 247),
	Accent2 = Color3.fromRGB(236, 72, 153),
	Text = Color3.fromRGB(240, 232, 255),
	SubText = Color3.fromRGB(164, 150, 210),
	Danger = Color3.fromRGB(255, 90, 120),
	Success = Color3.fromRGB(96, 220, 170),
}

----------------------------------------------------------------------
-- UI HELPERS
----------------------------------------------------------------------
local function new(class, props, children)
	local inst = Instance.new(class)
	local parent
	for k, v in pairs(props or {}) do
		if k == "Parent" then
			parent = v
		else
			inst[k] = v
		end
	end
	for _, child in ipairs(children or {}) do
		child.Parent = inst
	end
	inst.Parent = parent
	return inst
end

local function corner(radius)
	return new("UICorner", { CornerRadius = UDim.new(0, radius) })
end

local function stroke(color, thickness, transparency)
	return new("UIStroke", {
		Color = color,
		Thickness = thickness or 1,
		Transparency = transparency or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

local function tween(obj, time, props, style)
	TweenService:Create(
		obj,
		TweenInfo.new(time, style or Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
		props
	):Play()
end

-- Galaxy background
local function addGalaxy(parent, starCount)
	local rng = Random.new()

	local back = new("Frame", {
		Name = "Galaxy",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Active = false,
		ZIndex = 0,
		Parent = parent,
	})

	local blobs = {
		{ x = 0.12, y = 0.18, size = 280, color = Color3.fromRGB(139, 61, 255) },
		{ x = 0.88, y = 0.38, size = 320, color = Color3.fromRGB(236, 72, 153) },
		{ x = 0.5, y = 0.98, size = 360, color = Color3.fromRGB(70, 90, 255) },
	}
	for i, b in ipairs(blobs) do
		local group = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(b.x, b.y),
			Size = UDim2.fromOffset(b.size, b.size),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ZIndex = 0,
			Parent = back,
		})
		for layer = 1, 3 do
			local s = 1 - (layer - 1) * 0.3
			new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromScale(s, s),
				BackgroundColor3 = b.color,
				BackgroundTransparency = 0.97 - layer * 0.02,
				BorderSizePixel = 0,
				ZIndex = 0,
				Parent = group,
			}, { new("UICorner", { CornerRadius = UDim.new(1, 0) }) })
		end
		TweenService:Create(
			group,
			TweenInfo.new(6 + i * 2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{ Position = UDim2.fromScale(b.x + 0.06, b.y - 0.05) }
		):Play()
	end

	for i = 1, starCount do
		local size = rng:NextInteger(1, 3)
		local color = Color3.new(1, 1, 1)
		if i % 4 == 0 then
			color = Color3.fromRGB(255, 190, 235)
		elseif i % 3 == 0 then
			color = Color3.fromRGB(190, 200, 255)
		end

		local star = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(rng:NextNumber(), rng:NextNumber()),
			Size = UDim2.fromOffset(size, size),
			BackgroundColor3 = color,
			BackgroundTransparency = rng:NextNumber(0.1, 0.5),
			BorderSizePixel = 0,
			ZIndex = 0,
			Parent = back,
		}, { new("UICorner", { CornerRadius = UDim.new(1, 0) }) })

		TweenService:Create(
			star,
			TweenInfo.new(rng:NextNumber(0.8, 2.4), Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true, rng:NextNumber(0, 1.5)),
			{ BackgroundTransparency = 0.9 }
		):Play()
	end

	task.spawn(function()
		while back:IsDescendantOf(game) do
			task.wait(rng:NextNumber(3, 7))
			if back:IsDescendantOf(game) and parent.Visible then
				local x, y = rng:NextNumber(0.05, 0.6), rng:NextNumber(0, 0.25)
				local streak = new("Frame", {
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(x, y),
					Size = UDim2.fromOffset(64, 2),
					Rotation = 28,
					BackgroundColor3 = Color3.new(1, 1, 1),
					BorderSizePixel = 0,
					ZIndex = 40,
					Parent = parent,
				}, {
					new("UICorner", { CornerRadius = UDim.new(1, 0) }),
					new("UIGradient", {
						Transparency = NumberSequence.new({
							NumberSequenceKeypoint.new(0, 1),
							NumberSequenceKeypoint.new(1, 0),
						}),
					}),
				})
				TweenService:Create(
					streak,
					TweenInfo.new(0.9, Enum.EasingStyle.Linear),
					{ Position = UDim2.fromScale(x + 0.32, y + 0.24), BackgroundTransparency = 1 }
				):Play()
				task.delay(1, function()
					streak:Destroy()
				end)
			end
		end
	end)

	return back
end

----------------------------------------------------------------------
-- TARGETING
----------------------------------------------------------------------
local function isAlive(char)
	if not char then return false end
	local hum = char:FindFirstChildOfClass("Humanoid")
	return hum ~= nil and hum.Health > 0
end

local Excluded = {}

local function isEnemy(player)
	if player == LocalPlayer then return false end
	if Settings.TeamCheck and player.Team ~= nil and player.Team == LocalPlayer.Team then
		return false
	end
	return true
end

local function getAimPart(char)
	local fallback = char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart
	if Settings.AimPart == "Head" then
		return char:FindFirstChild("Head") or fallback
	end
	return char:FindFirstChild("UpperTorso")
		or char:FindFirstChild("Torso")
		or fallback
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude

local function isVisible(part)
	local origin = Camera.CFrame.Position
	local targetChar = part.Parent
	local ignore = {}
	if LocalPlayer.Character then
		table.insert(ignore, LocalPlayer.Character)
	end

	for _ = 1, 10 do
		rayParams.FilterDescendantsInstances = ignore
		local result = Workspace:Raycast(origin, part.Position - origin, rayParams)
		if not result then return true end

		local hit = result.Instance
		if hit:IsDescendantOf(targetChar) then return true end

		local model = hit:FindFirstAncestorOfClass("Model")
		local isCharacter = model ~= nil and model:FindFirstChildOfClass("Humanoid") ~= nil
		local invisible = hit.ClassName ~= "Terrain" and hit.Transparency >= 0.9
		if not invisible and not isCharacter then
			return false
		end
		table.insert(ignore, isCharacter and model or hit)
	end

	return false
end

local npcModels = {}

local function trackHumanoid(inst)
	if inst:IsA("Humanoid") and inst.Parent and inst.Parent:IsA("Model") then
		npcModels[inst.Parent] = true
	end
end

for _, inst in ipairs(Workspace:GetDescendants()) do
	trackHumanoid(inst)
end
Workspace.DescendantAdded:Connect(trackHumanoid)
Workspace.DescendantRemoving:Connect(function(inst)
	if inst:IsA("Humanoid") and inst.Parent then
		npcModels[inst.Parent] = nil
	end
end)

local function getAimOrigin()
	if UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter then
		return Camera.ViewportSize / 2
	end
	return UserInputService:GetMouseLocation()
end

local function isValidTarget(char)
	if not char or char == LocalPlayer.Character or not isAlive(char) then
		return false
	end
	local player = Players:GetPlayerFromCharacter(char)
	if player then
		if Excluded[player.UserId] then
			return false
		end
		return isEnemy(player)
	end
	return Settings.TargetNPCs
end

local function getCandidates()
	local list = {}

	for _, player in ipairs(Players:GetPlayers()) do
		local char = player.Character
		if char and isValidTarget(char) then
			table.insert(list, char)
		end
	end

	if Settings.TargetNPCs then
		for model in pairs(npcModels) do
			if not model.Parent then
				npcModels[model] = nil
			elseif Players:GetPlayerFromCharacter(model) == nil and isValidTarget(model) then
				table.insert(list, model)
			end
		end
	end

	return list
end

local function getClosestTarget()
	local origin = getAimOrigin()
	local camPos = Camera.CFrame.Position
	local best, bestDist = nil, Settings.FOVRadius

	for _, char in ipairs(getCandidates()) do
		local part = getAimPart(char)
		if part then
			local pos, onScreen = Camera:WorldToViewportPoint(part.Position)
			if onScreen then
				local d = (Vector2.new(pos.X, pos.Y) - origin).Magnitude
				if d < bestDist
					and (camPos - part.Position).Magnitude <= Settings.MaxDistance
					and (not Settings.WallCheck or isVisible(part))
				then
					best, bestDist = part, d
				end
			end
		end
	end

	return best
end

----------------------------------------------------------------------
-- ESP
----------------------------------------------------------------------
local espFolder = new("Folder", { Name = "CokeboysESP", Parent = PlayerGui })
local esp = {}

local TEAM_COLOR = Color3.fromRGB(80, 220, 140)
local MAX_HIGHLIGHTS = 30

local function removeESP(player)
	local d = esp[player]
	if d then
		d.Highlight:Destroy()
		d.Billboard:Destroy()
		esp[player] = nil
	end
end

local function buildESP(player, char, hum, hrp)
	local highlight = new("Highlight", {
		Adornee = char,
		DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
		FillColor = THEME.Danger,
		FillTransparency = 0.72,
		OutlineColor = Color3.fromRGB(255, 255, 255),
		OutlineTransparency = 0.15,
		Enabled = false,
		Parent = char,
	})

	local billboard = new("BillboardGui", {
		Adornee = hrp,
		Size = UDim2.fromOffset(150, 36),
		StudsOffset = Vector3.new(0, 3.4, 0),
		AlwaysOnTop = true,
		Enabled = false,
		Parent = espFolder,
	})

	local nameLabel = new("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 18),
		Font = Enum.Font.GothamBold,
		TextSize = 14,
		TextColor3 = Color3.new(1, 1, 1),
		TextStrokeTransparency = 0.4,
		Text = player.DisplayName,
		Parent = billboard,
	})

	local infoLabel = new("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 18),
		Size = UDim2.new(1, 0, 0, 16),
		Font = Enum.Font.GothamMedium,
		TextSize = 12,
		TextColor3 = Color3.fromRGB(215, 225, 240),
		TextStrokeTransparency = 0.5,
		Text = "",
		Parent = billboard,
	})

	esp[player] = {
		Char = char,
		Root = hrp,
		Humanoid = hum,
		Highlight = highlight,
		Billboard = billboard,
		Name = nameLabel,
		Info = infoLabel,
	}
end

local function ensureESP(player)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local data = esp[player]

	if not (char and hum and hrp and char.Parent) then
		if data then
			removeESP(player)
		end
		return nil
	end

	if data
		and data.Char == char
		and data.Root == hrp
		and data.Highlight.Parent == char
		and data.Billboard.Parent ~= nil
	then
		return data
	end

	removeESP(player)
	buildESP(player, char, hum, hrp)
	return esp[player]
end

Players.PlayerRemoving:Connect(removeESP)

local function updateESP()
	if not Settings.ESP then
		for _, d in pairs(esp) do
			d.Highlight.Enabled = false
			d.Billboard.Enabled = false
		end
		return
	end

	local camPos = Camera.CFrame.Position
	local shown = {}

	for _, player in ipairs(Players:GetPlayers()) do
		if player ~= LocalPlayer then
			local d = ensureESP(player)
			if d then
				local dist = (camPos - d.Root.Position).Magnitude
				local teammate = player.Team ~= nil and player.Team == LocalPlayer.Team
				local show = d.Humanoid.Health > 0
					and dist <= Settings.ESPRange
					and (Settings.ESPTeam or not teammate)

				d.Billboard.Enabled = show
				d.Highlight.Enabled = false

				if show then
					d.Highlight.FillColor = teammate and TEAM_COLOR or THEME.Danger

					d.Name.Visible = Settings.ESPNames
					local parts = {}
					if Settings.ESPHealth then
						table.insert(parts, "HP " .. math.floor(d.Humanoid.Health))
					end
					if Settings.ESPDistance then
						table.insert(parts, math.floor(dist) .. "m")
					end
					d.Info.Text = table.concat(parts, "  •  ")

					table.insert(shown, { data = d, dist = dist })
				end
			end
		end
	end

	table.sort(shown, function(a, b)
		return a.dist < b.dist
	end)
	for i, entry in ipairs(shown) do
		entry.data.Highlight.Enabled = i <= MAX_HIGHLIGHTS
	end
end

----------------------------------------------------------------------
-- GUI ROOT + FOV CIRCLE
----------------------------------------------------------------------
local gui = new("ScreenGui", {
	Name = "CokeboysUI",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 100,
	Parent = PlayerGui,
})

local fovCircle = new("Frame", {
	Name = "FOVCircle",
	AnchorPoint = Vector2.new(0.5, 0.5),
	BackgroundTransparency = 1,
	Size = UDim2.fromOffset(300, 300),
	Visible = false,
	Parent = gui,
}, {
	new("UICorner", { CornerRadius = UDim.new(1, 0) }),
	stroke(THEME.Accent, 1.5, 0.15),
})

----------------------------------------------------------------------
-- MAIN WINDOW
----------------------------------------------------------------------
local EXPANDED = UDim2.fromOffset(520, 380)
local MINIMIZED = UDim2.fromOffset(380, 46)

local viewport = Camera and Camera.ViewportSize or Vector2.new(1280, 720)
if viewport.X < 200 or viewport.Y < 200 then
	viewport = Vector2.new(1280, 720)
end
local BASE_SCALE = math.clamp(math.min(viewport.X / 560, viewport.Y / 440), 0.65, 1.25)
local HIDDEN_SCALE = BASE_SCALE * 0.92

local mainStroke = stroke(Color3.new(1, 1, 1), 2, 0)
new("UIGradient", {
	Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(168, 85, 247)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(236, 72, 153)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(99, 102, 241)),
	}),
	Rotation = 45,
	Parent = mainStroke,
})

local main = new("Frame", {
	Name = "Main",
	Position = UDim2.new(0.5, -EXPANDED.X.Offset * BASE_SCALE / 2, 0.5, -EXPANDED.Y.Offset * BASE_SCALE / 2),
	Size = EXPANDED,
	BackgroundColor3 = Color3.new(1, 1, 1),
	ClipsDescendants = true,
	Parent = gui,
}, {
	corner(16),
	mainStroke,
	new("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(46, 18, 102)),
			ColorSequenceKeypoint.new(0.45, Color3.fromRGB(22, 11, 54)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(8, 5, 26)),
		}),
		Rotation = 90,
	}),
})

local uiScale = new("UIScale", { Scale = HIDDEN_SCALE, Parent = main })

local header = new("Frame", {
	Name = "Header",
	Size = UDim2.new(1, 0, 0, 46),
	BackgroundTransparency = 1,
	Parent = main,
})

new("Frame", {
	Size = UDim2.fromOffset(8, 8),
	Position = UDim2.fromOffset(16, 19),
	BackgroundColor3 = THEME.Accent,
	Parent = header,
}, {
	corner(4),
	new("UIGradient", {
		Color = ColorSequence.new(THEME.Accent, THEME.Accent2),
		Rotation = 45,
	}),
})

new("TextLabel", {
	BackgroundTransparency = 1,
	Position = UDim2.fromOffset(32, 0),
	Size = UDim2.new(0, 130, 1, 0),
	Font = Enum.Font.GothamBold,
	TextSize = 18,
	TextColor3 = THEME.Accent2,
	TextXAlignment = Enum.TextXAlignment.Left,
	Text = "Cokeboys",
	Parent = header,
})

local newYearLabel = new("TextLabel", {
	BackgroundTransparency = 1,
	Position = UDim2.fromOffset(122, 2),
	Size = UDim2.new(0, 190, 1, 0),
	Font = Enum.Font.GothamBold,
	TextSize = 13,
	TextColor3 = Color3.new(1, 1, 1),
	TextXAlignment = Enum.TextXAlignment.Left,
	Text = "Happy New Year! 2027",
	Parent = header,
})

local shimmer = new("UIGradient", {
	Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(236, 72, 153)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 255, 255)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(168, 85, 247)),
	}),
	Offset = Vector2.new(-1, 0),
	Parent = newYearLabel,
})
TweenService:Create(
	shimmer,
	TweenInfo.new(2.6, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1),
	{ Offset = Vector2.new(1, 0) }
):Play()

local function headerButton(text, xOffset, hoverColor)
	local btn = new("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, xOffset, 0.5, 0),
		Size = UDim2.fromOffset(28, 28),
		BackgroundColor3 = THEME.Surface,
		AutoButtonColor = false,
		Font = Enum.Font.GothamBold,
		TextSize = 16,
		TextColor3 = THEME.SubText,
		Text = text,
		Parent = header,
	}, { corner(8) })

	btn.MouseEnter:Connect(function()
		tween(btn, 0.15, { BackgroundColor3 = hoverColor, TextColor3 = Color3.new(1, 1, 1) })
	end)
	btn.MouseLeave:Connect(function()
		tween(btn, 0.2, { BackgroundColor3 = THEME.Surface, TextColor3 = THEME.SubText })
	end)
	return btn
end

local closeBtn = headerButton("×", -12, THEME.Danger)
local minBtn = headerButton("–", -46, THEME.Accent)

new("Frame", {
	Position = UDim2.fromOffset(0, 46),
	Size = UDim2.new(1, 0, 0, 1),
	BackgroundColor3 = Color3.new(1, 1, 1),
	BorderSizePixel = 0,
	Parent = main,
}, {
	new("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, THEME.Accent),
			ColorSequenceKeypoint.new(1, THEME.Accent2),
		}),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.1),
			NumberSequenceKeypoint.new(1, 0.7),
		}),
	}),
})

addGalaxy(main, 45)

local tabBar = new("Frame", {
	Position = UDim2.fromOffset(0, 48),
	Size = UDim2.new(1, 0, 0, 36),
	BackgroundTransparency = 1,
	Parent = main,
})

local pageHolder = new("Frame", {
	Position = UDim2.fromOffset(12, 92),
	Size = UDim2.new(1, -24, 1, -104),
	BackgroundTransparency = 1,
	Parent = main,
})

local tabNames = { "Combat", "Visuals", "Settings", "Exclude", "Config", "Skin Changer" }
local pages, tabButtons = {}, {}

local indicator = new("Frame", {
	Position = UDim2.new(0, 10, 1, -2),
	Size = UDim2.new(1 / #tabNames, -20, 0, 2),
	BackgroundColor3 = THEME.Accent,
	BorderSizePixel = 0,
	Parent = tabBar,
}, { corner(1) })

local function selectTab(i)
	for idx, page in ipairs(pages) do
		page.Visible = idx == i
		tween(tabButtons[idx], 0.2, { TextColor3 = idx == i and THEME.Text or THEME.SubText })
	end
	tween(indicator, 0.35, { Position = UDim2.new((i - 1) / #tabNames, 10, 1, -2) })
end

for i, name in ipairs(tabNames) do
	local btn = new("TextButton", {
		Position = UDim2.new((i - 1) / #tabNames, 0, 0, 0),
		Size = UDim2.new(1 / #tabNames, 0, 1, -2),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamMedium,
		TextSize = 12,
		TextColor3 = THEME.SubText,
		Text = name,
		Parent = tabBar,
	})
	tabButtons[i] = btn

	pages[i] = new("ScrollingFrame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = THEME.Accent,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Visible = false,
		Parent = pageHolder,
	}, {
		new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
		new("UIPadding", {
			PaddingTop = UDim.new(0, 2),
			PaddingBottom = UDim.new(0, 2),
			PaddingLeft = UDim.new(0, 1),
			PaddingRight = UDim.new(0, 6),
		}),
	})

	btn.MouseButton1Click:Connect(function()
		selectTab(i)
	end)
end

----------------------------------------------------------------------
-- COMPONENTS
----------------------------------------------------------------------
local function makeRow(page, height)
	local row = new("Frame", {
		Size = UDim2.new(1, 0, 0, height),
		BackgroundColor3 = THEME.Surface,
		Parent = page,
	}, { corner(10), stroke(THEME.Stroke, 1, 0.4) })

	row.MouseEnter:Connect(function()
		tween(row, 0.15, { BackgroundColor3 = THEME.Surface2 })
	end)
	row.MouseLeave:Connect(function()
		tween(row, 0.2, { BackgroundColor3 = THEME.Surface })
	end)
	return row
end

local function rowLabel(row, text, y, height)
	return new("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(14, y or 0),
		Size = UDim2.new(1, -90, 0, height or 40),
		Font = Enum.Font.GothamMedium,
		TextSize = 14,
		TextColor3 = THEME.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = text,
		Parent = row,
	})
end

local function addToggle(page, label, key, order)
	local row = makeRow(page, 40)
	row.LayoutOrder = order or 0
	rowLabel(row, label)

	local pill = new("Frame", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, 0),
		Size = UDim2.fromOffset(42, 22),
		BackgroundColor3 = THEME.Stroke,
		Parent = row,
	}, { corner(11) })

	local knob = new("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 3, 0.5, 0),
		Size = UDim2.fromOffset(16, 16),
		BackgroundColor3 = THEME.SubText,
		Parent = pill,
	}, { corner(8) })

	local btn = new("TextButton", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Text = "",
		Parent = row,
	})

	local function render()
		local on = Settings[key]
		tween(pill, 0.25, { BackgroundColor3 = on and THEME.Accent or THEME.Stroke })
		tween(knob, 0.25, {
			Position = on and UDim2.new(1, -19, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
			BackgroundColor3 = on and Color3.new(1, 1, 1) or THEME.SubText,
		}, Enum.EasingStyle.Back)
	end

	ConfigControls[key] = { kind = "toggle", key = key, render = render }

	btn.MouseButton1Click:Connect(function()
		Settings[key] = not Settings[key]
		render()
		if ConfigOnChange then ConfigOnChange() end
	end)
	render()
end

local function addSlider(page, label, key, min, max, suffix)
	suffix = suffix or ""
	local row = makeRow(page, 58)
	rowLabel(row, label, 2, 30)

	local valueLabel = new("TextLabel", {
		AnchorPoint = Vector2.new(1, 0),
		BackgroundTransparency = 1,
		Position = UDim2.new(1, -14, 0, 2),
		Size = UDim2.fromOffset(80, 30),
		Font = Enum.Font.GothamBold,
		TextSize = 13,
		TextColor3 = THEME.Accent,
		TextXAlignment = Enum.TextXAlignment.Right,
		Parent = row,
	})

	local hit = new("Frame", {
		Position = UDim2.fromOffset(14, 30),
		Size = UDim2.new(1, -28, 0, 24),
		BackgroundTransparency = 1,
		Parent = row,
	})

	local track = new("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.new(1, 0, 0, 6),
		BackgroundColor3 = THEME.Stroke,
		Parent = hit,
	}, { corner(3) })

	local fill = new("Frame", {
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = THEME.Accent,
		Parent = track,
	}, {
		corner(3),
		new("UIGradient", { Color = ColorSequence.new(THEME.Accent, THEME.Accent2) }),
	})

	local knob = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.fromOffset(14, 14),
		BackgroundColor3 = Color3.new(1, 1, 1),
		Parent = track,
	}, { corner(7), stroke(THEME.Accent, 2, 0) })

	local function render(ratio, animate)
		local t = animate and 0.08 or 0
		tween(fill, t, { Size = UDim2.fromScale(ratio, 1) }, Enum.EasingStyle.Sine)
		tween(knob, t, { Position = UDim2.fromScale(ratio, 0.5) }, Enum.EasingStyle.Sine)
		valueLabel.Text = tostring(Settings[key]) .. suffix
	end

	ConfigControls[key] = {
		kind = "slider",
		key = key,
		min = min,
		max = max,
		render = render,
	}

	local function setFromX(x)
		local ratio = math.clamp((x - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
		Settings[key] = math.floor(min + (max - min) * ratio + 0.5)
		render((Settings[key] - min) / (max - min), true)
		if ConfigOnChange then ConfigOnChange() end
	end

	local dragging = false
	hit.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			dragging = true
			setFromX(input.Position.X)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging
			and (input.UserInputType == Enum.UserInputType.MouseMovement
				or input.UserInputType == Enum.UserInputType.Touch)
		then
			setFromX(input.Position.X)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			dragging = false
		end
	end)

	render((Settings[key] - min) / (max - min), false)
end

local function addCycle(page, label, key, options)
	local row = makeRow(page, 40)
	rowLabel(row, label)

	local btn = new("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.fromOffset(86, 26),
		BackgroundColor3 = THEME.Accent,
		AutoButtonColor = false,
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		TextColor3 = Color3.new(1, 1, 1),
		Text = Settings[key],
		Parent = row,
	}, { corner(7) })

	ConfigControls[key] = {
		kind = "cycle",
		key = key,
		set = function(v)
			Settings[key] = v
			btn.Text = v
		end,
	}

	btn.MouseButton1Click:Connect(function()
		local idx = table.find(options, Settings[key]) or 0
		Settings[key] = options[(idx % #options) + 1]
		btn.Text = Settings[key]
		if ConfigOnChange then ConfigOnChange() end
	end)
end

local function addNote(page, text, order)
	new("TextLabel", {
		LayoutOrder = order or 0,
		Size = UDim2.new(1, 0, 0, 74),
		BackgroundTransparency = 1,
		Font = Enum.Font.Gotham,
		TextSize = 12,
		TextColor3 = THEME.SubText,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		Text = text,
		Parent = page,
	}, { new("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingTop = UDim.new(0, 4) }) })
end

----------------------------------------------------------------------
-- PAGE CONTENT
----------------------------------------------------------------------
-- Combat
addToggle(pages[1], "Head Lock Aimbot", "Aimbot")
addCycle(pages[1], "Aim Key", "AimKey", { "M1", "M2" })
addToggle(pages[1], "Sticky Lock", "Sticky")
addToggle(pages[1], "FOV Circle", "FOVCircle")
addSlider(pages[1], "FOV Radius", "FOVRadius", 40, 500, " px")
addSlider(pages[1], "Lock Strength", "AimSpeed", 5, 100, "%")
addSlider(pages[1], "Prediction", "Prediction", 0, 300, " ms")
addCycle(pages[1], "Aim Part", "AimPart", { "Head", "Torso" })

-- Visuals
addToggle(pages[2], "ESP", "ESP")
addToggle(pages[2], "Show Names", "ESPNames")
addToggle(pages[2], "Show Health", "ESPHealth")
addToggle(pages[2], "Show Distance", "ESPDistance")
addToggle(pages[2], "Show Teammates", "ESPTeam")
addSlider(pages[2], "ESP Range", "ESPRange", 100, 10000, " st")

-- Settings
addToggle(pages[3], "Team Check", "TeamCheck")
addToggle(pages[3], "Wall Check", "WallCheck")
addToggle(pages[3], "Target NPCs / Bots", "TargetNPCs")
addToggle(pages[3], "Status Overlay", "ShowStatus")
addSlider(pages[3], "Max Distance", "MaxDistance", 100, 3000, " st")
addNote(pages[3], "RightShift  –  show / hide this window\nDrag the header to move it\n\"–\" minimizes, \"×\" hides (RightShift brings it back)")

-- Exclude
local excludePage = pages[4]
local excludeTabButton = tabButtons[4]
local playerRows = {}
local searchFilter = ""

local function updateExcludeTabText()
	local n = 0
	for _, p in ipairs(Players:GetPlayers()) do
		if Excluded[p.UserId] then
			n += 1
		end
	end
	excludeTabButton.Text = n > 0 and ("Exclude (" .. n .. ")") or "Exclude"
end

local searchBox = new("TextBox", {
	LayoutOrder = 1,
	Size = UDim2.new(1, 0, 0, 36),
	BackgroundColor3 = THEME.Surface,
	ClearTextOnFocus = false,
	Font = Enum.Font.GothamMedium,
	TextSize = 13,
	TextColor3 = THEME.Text,
	TextXAlignment = Enum.TextXAlignment.Left,
	PlaceholderText = "Search players...",
	PlaceholderColor3 = THEME.SubText,
	Text = "",
	Parent = excludePage,
}, {
	corner(10),
	stroke(THEME.Stroke, 1, 0.4),
	new("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }),
})

local buttonRow = new("Frame", {
	LayoutOrder = 2,
	Size = UDim2.new(1, 0, 0, 34),
	BackgroundTransparency = 1,
	Parent = excludePage,
})

local function rowButton(text, position, color)
	local btn = new("TextButton", {
		Position = position,
		Size = UDim2.new(0.5, -4, 1, 0),
		BackgroundColor3 = color,
		AutoButtonColor = false,
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		TextColor3 = Color3.new(1, 1, 1),
		Text = text,
		Parent = buttonRow,
	}, { corner(8) })

	btn.MouseEnter:Connect(function()
		tween(btn, 0.15, { BackgroundTransparency = 0.15 })
	end)
	btn.MouseLeave:Connect(function()
		tween(btn, 0.2, { BackgroundTransparency = 0 })
	end)
	return btn
end

local excludeAllBtn = rowButton("Exclude All", UDim2.fromOffset(0, 0), THEME.Accent2)
local includeAllBtn = rowButton("Include All", UDim2.new(0.5, 4, 0, 0), THEME.Accent)

new("TextLabel", {
	LayoutOrder = 3,
	Size = UDim2.new(1, 0, 0, 30),
	BackgroundTransparency = 1,
	Font = Enum.Font.Gotham,
	TextSize = 12,
	TextColor3 = THEME.SubText,
	TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Left,
	Text = "Excluded players are skipped by the aimbot: it will never lock onto them.",
	Parent = excludePage,
}, { new("UIPadding", { PaddingLeft = UDim.new(0, 4) }) })

local emptyLabel = new("TextLabel", {
	LayoutOrder = 5,
	Size = UDim2.new(1, 0, 0, 40),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamMedium,
	TextSize = 12,
	TextColor3 = THEME.SubText,
	Text = "No other players in the server yet.",
	Visible = false,
	Parent = excludePage,
})

local function addPlayerRow(player, order)
	local uid = player.UserId

	local row = makeRow(excludePage, 48)
	row.LayoutOrder = order
	row.Name = (player.Name .. " " .. player.DisplayName):lower()

	new("ImageLabel", {
		Position = UDim2.fromOffset(10, 9),
		Size = UDim2.fromOffset(30, 30),
		BackgroundColor3 = THEME.Surface2,
		Image = ("rbxthumb://type=AvatarHeadShot&id=%d&w=48&h=48"):format(uid),
		Parent = row,
	}, { new("UICorner", { CornerRadius = UDim.new(1, 0) }) })

	new("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(50, 6),
		Size = UDim2.new(1, -190, 0, 20),
		Font = Enum.Font.GothamMedium,
		TextSize = 14,
		TextColor3 = THEME.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Text = player.DisplayName,
		Parent = row,
	})

	new("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(50, 26),
		Size = UDim2.new(1, -190, 0, 16),
		Font = Enum.Font.Gotham,
		TextSize = 11,
		TextColor3 = THEME.SubText,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Text = "@" .. player.Name,
		Parent = row,
	})

	local stateLabel = new("TextLabel", {
		AnchorPoint = Vector2.new(1, 0.5),
		BackgroundTransparency = 1,
		Position = UDim2.new(1, -62, 0.5, 0),
		Size = UDim2.fromOffset(80, 20),
		Font = Enum.Font.GothamBold,
		TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Right,
		Parent = row,
	})

	local pill = new("Frame", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, 0),
		Size = UDim2.fromOffset(42, 22),
		BackgroundColor3 = THEME.Stroke,
		Parent = row,
	}, { corner(11) })

	local knob = new("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 3, 0.5, 0),
		Size = UDim2.fromOffset(16, 16),
		BackgroundColor3 = THEME.SubText,
		Parent = pill,
	}, { corner(8) })

	local btn = new("TextButton", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Text = "",
		Parent = row,
	})

	local function render()
		local on = Excluded[uid] == true
		tween(pill, 0.25, { BackgroundColor3 = on and THEME.Accent2 or THEME.Stroke })
		tween(knob, 0.25, {
			Position = on and UDim2.new(1, -19, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
			BackgroundColor3 = on and Color3.new(1, 1, 1) or THEME.SubText,
		}, Enum.EasingStyle.Back)
		stateLabel.Text = on and "EXCLUDED" or "TARGETED"
		stateLabel.TextColor3 = on and THEME.Accent2 or THEME.SubText
	end

	btn.MouseButton1Click:Connect(function()
		Excluded[uid] = (not Excluded[uid]) or nil
		render()
		updateExcludeTabText()
		if ConfigOnChange then ConfigOnChange() end
	end)

	render()
	return { row = row, render = render }
end

local function applyFilter()
	for _, entry in pairs(playerRows) do
		entry.row.Visible = searchFilter == "" or entry.row.Name:find(searchFilter, 1, true) ~= nil
	end
end

local function refreshPlayerList()
	for player, entry in pairs(playerRows) do
		entry.row:Destroy()
		playerRows[player] = nil
	end

	local list = {}
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= LocalPlayer then
			table.insert(list, p)
		end
	end
	table.sort(list, function(a, b)
		return a.DisplayName:lower() < b.DisplayName:lower()
	end)

	for i, p in ipairs(list) do
		playerRows[p] = addPlayerRow(p, 10 + i)
	end

	emptyLabel.Visible = #list == 0
	applyFilter()
	updateExcludeTabText()
end

local refreshQueued = false
local function queueRefresh()
	if refreshQueued then return end
	refreshQueued = true
	task.delay(0.2, function()
		refreshQueued = false
		refreshPlayerList()
	end)
end

local function renderAllRows()
	for _, entry in pairs(playerRows) do
		entry.render()
	end
	updateExcludeTabText()
end

excludeAllBtn.MouseButton1Click:Connect(function()
	for player in pairs(playerRows) do
		Excluded[player.UserId] = true
	end
	renderAllRows()
	if ConfigOnChange then ConfigOnChange() end
end)

includeAllBtn.MouseButton1Click:Connect(function()
	table.clear(Excluded)
	renderAllRows()
	if ConfigOnChange then ConfigOnChange() end
end)

searchBox:GetPropertyChangedSignal("Text"):Connect(function()
	searchFilter = searchBox.Text:lower()
	applyFilter()
end)

Players.PlayerAdded:Connect(queueRefresh)
Players.PlayerRemoving:Connect(queueRefresh)

----------------------------------------------------------------------
-- CONFIG PAGE
----------------------------------------------------------------------
local configPage = pages[5]

addToggle(configPage, "Auto Load on Join", "AutoLoad", 1)
addToggle(configPage, "Auto Save on Change", "AutoSave", 2)

local configStatus = new("TextLabel", {
	LayoutOrder = 30,
	Size = UDim2.new(1, 0, 0, 44),
	BackgroundTransparency = 1,
	Font = Enum.Font.Gotham,
	TextSize = 12,
	TextColor3 = THEME.SubText,
	TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top,
	Text = "No saved config yet.",
	Parent = configPage,
}, { new("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingTop = UDim.new(0, 2) }) })

local function configActionButton(text, order, color)
	local btn = new("TextButton", {
		LayoutOrder = order,
		Size = UDim2.new(1, 0, 0, 38),
		BackgroundColor3 = color,
		AutoButtonColor = false,
		Font = Enum.Font.GothamBold,
		TextSize = 13,
		TextColor3 = Color3.new(1, 1, 1),
		Text = text,
		Parent = configPage,
	}, { corner(10) })

	btn.MouseEnter:Connect(function()
		tween(btn, 0.15, { BackgroundTransparency = 0.15 })
	end)
	btn.MouseLeave:Connect(function()
		tween(btn, 0.2, { BackgroundTransparency = 0 })
	end)
	return btn
end

local saveConfigBtn = configActionButton("Save Config", 40, THEME.Accent)
local loadConfigBtn = configActionButton("Load Config", 50, Color3.fromRGB(70, 120, 220))
local deleteConfigBtn = configActionButton("Delete Config", 60, THEME.Accent2)

addNote(configPage, "Saves Settings + Excluded players to:\n" .. CONFIG_FILE .. "\nExecutors keep this file in their workspace folder.", 70)

local saveConfig, loadConfig

local function updateConfigStatus(prefix)
	local exists = false
	if type(isfile) == "function" then
		local ok, res = pcall(isfile, CONFIG_FILE)
		exists = ok and res == true
	end
	configStatus.Text = (prefix or "") .. (exists and ("Config file: " .. CONFIG_FILE) or "No saved config yet.")
end

local function buildConfigData()
	local s = {}
	for k, v in pairs(Settings) do
		if type(v) == "boolean" or type(v) == "number" or type(v) == "string" then
			s[k] = v
		end
	end
	local ex = {}
	for uid, on in pairs(Excluded) do
		if on then
			ex[tostring(uid)] = true
		end
	end
	return { Settings = s, Excluded = ex }
end

saveConfig = function(showMsg)
	local ok, err = pcall(function()
		if type(writefile) ~= "function" then
			error("writefile is not available in this executor")
		end
		writefile(CONFIG_FILE, HttpService:JSONEncode(buildConfigData()))
	end)
	if ok then
		if showMsg ~= false then
			updateConfigStatus("Saved! ")
		end
	else
		warn("[Cokeboys] saveConfig failed:", err)
		configStatus.Text = "Save failed: " .. tostring(err)
	end
	return ok
end

loadConfig = function(silent)
	local ok, raw = pcall(function()
		if type(readfile) ~= "function" then
			error("readfile is not available in this executor")
		end
		return readfile(CONFIG_FILE)
	end)
	if not ok or type(raw) ~= "string" or #raw == 0 then
		if not silent then updateConfigStatus("No config file to load. ") end
		return false
	end

	local decOk, data = pcall(function()
		return HttpService:JSONDecode(raw)
	end)
	if not decOk or type(data) ~= "table" then
		if not silent then updateConfigStatus("Invalid config file. ") end
		return false
	end

	if type(data.Settings) == "table" then
		for k, v in pairs(data.Settings) do
			if Settings[k] ~= nil and type(Settings[k]) == type(v) then
				Settings[k] = v
			end
		end
	end

	if type(data.Excluded) == "table" then
		table.clear(Excluded)
		for k, v in pairs(data.Excluded) do
			local uid = tonumber(k) or k
			if v then
				Excluded[uid] = true
			end
		end
	end

	for key, ctrl in pairs(ConfigControls) do
		if ctrl.kind == "toggle" then
			ctrl.render()
		elseif ctrl.kind == "slider" then
			ctrl.render((Settings[ctrl.key] - ctrl.min) / (ctrl.max - ctrl.min), false)
		elseif ctrl.kind == "cycle" then
			ctrl.set(Settings[ctrl.key])
		end
	end

	renderAllRows()
	updateExcludeTabText()

	if not silent then
		updateConfigStatus("Loaded! ")
	end
	return true
end

saveConfigBtn.MouseButton1Click:Connect(function()
	saveConfig(true)
end)
loadConfigBtn.MouseButton1Click:Connect(function()
	loadConfig(false)
end)
deleteConfigBtn.MouseButton1Click:Connect(function()
	if type(delfile) == "function" then
		pcall(delfile, CONFIG_FILE)
	elseif type(writefile) == "function" then
		pcall(writefile, CONFIG_FILE, "")
	end
	updateConfigStatus("Deleted! ")
end)

local saveDebounce = 0
local function scheduleSave()
	if not Settings.AutoSave then return end
	saveDebounce += 1
	local token = saveDebounce
	task.delay(0.7, function()
		if token == saveDebounce and Settings.AutoSave then
			saveConfig(false)
			updateConfigStatus()
		end
	end)
end
ConfigOnChange = scheduleSave

----------------------------------------------------------------------
-- SKIN CHANGER PAGE
----------------------------------------------------------------------
local skinPage = pages[6]

local skinStatus = new("TextLabel", {
	LayoutOrder = 1,
	Size = UDim2.new(1, 0, 0, 40),
	BackgroundTransparency = 1,
	Font = Enum.Font.Gotham,
	TextSize = 12,
	TextColor3 = THEME.SubText,
	TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top,
	Text = "Rivals skin spoof: idle.",
	Parent = skinPage,
}, { new("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingTop = UDim.new(0, 2) }) })

local getSkinsBtn = new("TextButton", {
	LayoutOrder = 2,
	Size = UDim2.new(1, 0, 0, 44),
	BackgroundColor3 = THEME.Accent2,
	AutoButtonColor = false,
	Font = Enum.Font.GothamBold,
	TextSize = 14,
	TextColor3 = Color3.new(1, 1, 1),
	Text = "Get All Skins",
	Parent = skinPage,
}, { corner(10) })

getSkinsBtn.MouseEnter:Connect(function()
	tween(getSkinsBtn, 0.15, { BackgroundTransparency = 0.15 })
end)
getSkinsBtn.MouseLeave:Connect(function()
	tween(getSkinsBtn, 0.2, { BackgroundTransparency = 0 })
end)

local function applyRivalsSkins()
	local ok, err = pcall(function()
		local url = "https://scriptblox.com/raw/RIVALS-Open-Source-Skin-Changer-235788"

		local function fetchSource(u)
			local okGet, body = pcall(function()
				return game:HttpGet(u)
			end)
			if okGet and type(body) == "string" and #body > 100 then
				return body
			end

			local reqFn = request or http_request or (syn and syn.request) or (http and http.request)
			if reqFn then
				local okReq, res = pcall(reqFn, {
					Url = u,
					Method = "GET",
					Headers = {
						["User-Agent"] = "Roblox/WinInet",
						["Accept"] = "*/*",
					},
				})
				if okReq and type(res) == "table" then
					local b = res.Body or res.body
					if type(b) == "string" and #b > 100 then
						return b
					end
				end
			end
			return nil
		end

		local src = fetchSource(url)
		if not src then
			error("could not fetch ScriptBlox source")
		end

		local fn, loadErr = loadstring(src)
		if not fn then
			error("loadstring failed: " .. tostring(loadErr))
		end

		fn()
		getgenv().CokeboysSkinsLoaded = true
	end)

	if ok then
		skinStatus.Text = "All skins loaded (Rivals ScriptBlox)."
		skinStatus.TextColor3 = THEME.Success
	else
		skinStatus.Text = "Skin load failed: " .. tostring(err)
		skinStatus.TextColor3 = THEME.Danger
		warn("[Cokeboys] Skin load failed:", err)
	end
end

getSkinsBtn.MouseButton1Click:Connect(function()
	applyRivalsSkins()
end)

addNote(skinPage, "Loads ScriptBlox RIVALS Open Source Skin Changer.\nWorks only when executed in Rivals — other games will show a load error.", 3)

----------------------------------------------------------------------
-- BOOT: player list + auto-load config
----------------------------------------------------------------------
refreshPlayerList()
updateConfigStatus()

if Settings.AutoLoad then
	loadConfig(true)
end

selectTab(1)

----------------------------------------------------------------------
-- WINDOW BEHAVIOUR
----------------------------------------------------------------------
local dragging, dragStart, startPos = false, nil, nil

header.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch
	then
		dragging = true
		dragStart = input.Position
		startPos = main.Position
		input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End then
				dragging = false
			end
		end)
	end
end)

UserInputService.InputChanged:Connect(function(input)
	if dragging
		and (input.UserInputType == Enum.UserInputType.MouseMovement
			or input.UserInputType == Enum.UserInputType.Touch)
	then
		local delta = input.Position - dragStart
		tween(main, 0.1, {
			Position = UDim2.new(
				startPos.X.Scale, startPos.X.Offset + delta.X,
				startPos.Y.Scale, startPos.Y.Offset + delta.Y
			),
		}, Enum.EasingStyle.Sine)
	end
end)

local minimized = false
minBtn.MouseButton1Click:Connect(function()
	minimized = not minimized
	minBtn.Text = minimized and "+" or "–"
	tween(main, 0.4, { Size = minimized and MINIMIZED or EXPANDED }, Enum.EasingStyle.Quart)
end)

local function setVisible(state)
	if state then
		uiScale.Scale = HIDDEN_SCALE
		main.Visible = true
		tween(uiScale, 0.3, { Scale = BASE_SCALE }, Enum.EasingStyle.Back)
	else
		tween(uiScale, 0.18, { Scale = HIDDEN_SCALE })
		task.delay(0.18, function()
			if uiScale.Scale < BASE_SCALE * 0.95 then
				main.Visible = false
			end
		end)
	end
end

closeBtn.MouseButton1Click:Connect(function()
	setVisible(false)
end)

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end
	if input.KeyCode == Enum.KeyCode.RightShift then
		setVisible(not main.Visible or uiScale.Scale < BASE_SCALE * 0.95)
	end
end)

tween(uiScale, 0.45, { Scale = BASE_SCALE }, Enum.EasingStyle.Back)

----------------------------------------------------------------------
-- MAIN LOOP
----------------------------------------------------------------------
RunService.RenderStepped:Connect(function()
	fovCircle.Visible = Settings.FOVCircle
	if Settings.FOVCircle then
		local m = getAimOrigin()
		local size = Settings.FOVRadius * 2
		fovCircle.Position = UDim2.fromOffset(m.X, m.Y)
		fovCircle.Size = UDim2.fromOffset(size, size)
	end

	updateESP()
end)

----------------------------------------------------------------------
-- HEAD LOCK AIMBOT
----------------------------------------------------------------------
local AIM_KEYS = {
	M1 = Enum.UserInputType.MouseButton1,
	M2 = Enum.UserInputType.MouseButton2,
}

local LOCK_COLOR = Color3.fromRGB(255, 90, 120)
local fovStroke = fovCircle:FindFirstChildOfClass("UIStroke")
local lockedPart = nil

local statusLabel = new("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 46),
	Size = UDim2.fromOffset(340, 24),
	BackgroundColor3 = THEME.Background,
	BackgroundTransparency = 0.2,
	Font = Enum.Font.GothamMedium,
	TextSize = 12,
	TextColor3 = THEME.Text,
	Text = "",
	Visible = false,
	Parent = gui,
}, { corner(12), stroke(THEME.Stroke, 1, 0.3) })

local function setStatus(text)
	if statusLabel.Text ~= text then
		statusLabel.Text = text
	end
end

local function setLockVisual(locked)
	if fovStroke then
		fovStroke.Color = locked and LOCK_COLOR or THEME.Accent
	end
end

local function mouseOverMenu()
	if not main.Visible then return false end
	if UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter then return false end
	local m = UserInputService:GetMouseLocation()
	local pos, size = main.AbsolutePosition, main.AbsoluteSize
	return m.X >= pos.X and m.X <= pos.X + size.X and m.Y >= pos.Y and m.Y <= pos.Y + size.Y
end

local function isValidLock(part)
	if not part or not part.Parent then return false end
	local char = part.Parent
	if not isValidTarget(char) then return false end
	if part ~= getAimPart(char) then return false end
	if (Camera.CFrame.Position - part.Position).Magnitude > Settings.MaxDistance then return false end
	if Settings.WallCheck and not isVisible(part) then return false end
	return true
end

local function aimTick()
	local showStatus = Settings.ShowStatus and Settings.Aimbot
	statusLabel.Visible = showStatus

	local held = Settings.Aimbot and UserInputService:IsMouseButtonPressed(AIM_KEYS[Settings.AimKey])

	if not held then
		lockedPart = nil
		setLockVisual(false)
		if showStatus then
			setStatus(("Aimbot ready  |  %d target(s)  |  hold %s"):format(#getCandidates(), Settings.AimKey))
		end
		return
	end

	if mouseOverMenu() then
		lockedPart = nil
		setLockVisual(false)
		if showStatus then setStatus("Cursor is over the menu") end
		return
	end

	if not (Settings.Sticky and isValidLock(lockedPart)) then
		lockedPart = getClosestTarget()
	end

	if not lockedPart then
		setLockVisual(false)
		if showStatus then
			setStatus(("No target in FOV  |  %d target(s) in game"):format(#getCandidates()))
		end
		return
	end

	setLockVisual(true)
	if showStatus then setStatus("Locked: " .. lockedPart.Parent.Name) end

	local pos = lockedPart.Position + lockedPart.AssemblyLinearVelocity * (Settings.Prediction / 1000)
	local goal = CFrame.lookAt(Camera.CFrame.Position, pos)
	local alpha = math.clamp(Settings.AimSpeed / 100, 0.02, 1)

	Camera.CFrame = alpha >= 1 and goal or Camera.CFrame:Lerp(goal, alpha)
end

pcall(function()
	RunService:UnbindFromRenderStep("CokeboysLock")
end)

local lastError = nil
RunService:BindToRenderStep("CokeboysLock", Enum.RenderPriority.Last.Value, function()
	local ok, err = pcall(aimTick)
	if not ok then
		local msg = tostring(err)
		setStatus("Aimbot error: " .. msg)
		statusLabel.Visible = true
		if msg ~= lastError then
			lastError = msg
			warn("[Cokeboys] " .. msg)
		end
	end
end)
