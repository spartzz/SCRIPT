--[[
	AimHub — LocalScript
	Put this in: StarterPlayer > StarterPlayerScripts

	Controls
	  RightShift ........ show / hide the window
	  Hold Right Mouse .. aimbot (when enabled)
	  Header drag ....... move the window
	  "–" button ........ minimize / restore
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local Camera = Workspace.CurrentCamera

Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
	Camera = Workspace.CurrentCamera
end)

----------------------------------------------------------------------
-- SETTINGS
----------------------------------------------------------------------
local Settings = {
	-- Combat
	Aimbot = false,
	FOVCircle = false,
	FOVRadius = 150,
	AimSpeed = 35, -- percent, higher = snappier
	AimPart = "Head",

	-- Visuals
	ESP = false,
	ESPNames = true,
	ESPHealth = true,
	ESPDistance = true,

	-- General
	TeamCheck = true,
	WallCheck = true,
	MaxDistance = 1000,
}

local THEME = {
	Background = Color3.fromRGB(10, 11, 16),
	Surface = Color3.fromRGB(19, 21, 29),
	Surface2 = Color3.fromRGB(28, 31, 43),
	Stroke = Color3.fromRGB(40, 44, 60),
	Accent = Color3.fromRGB(124, 92, 255),
	Accent2 = Color3.fromRGB(255, 92, 170),
	Text = Color3.fromRGB(236, 238, 246),
	SubText = Color3.fromRGB(138, 144, 166),
	Danger = Color3.fromRGB(255, 82, 100),
	Success = Color3.fromRGB(80, 220, 140),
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

----------------------------------------------------------------------
-- KEY SYSTEM  (built into this script, no other scripts needed)
----------------------------------------------------------------------
-- ["KEY"] = seconds the key lasts once entered (0 = permanent)
local KEYS = {
	-- 24 hours
	["AIM-989-435"] = 24 * 60 * 60,
	["AIM-409-324"] = 24 * 60 * 60,
	["AIM-414-780"] = 24 * 60 * 60,
	["AIM-901-480"] = 24 * 60 * 60,
	["AIM-509-138"] = 24 * 60 * 60,
	["AIM-983-158"] = 24 * 60 * 60,
	["AIM-528-072"] = 24 * 60 * 60,
	["AIM-833-179"] = 24 * 60 * 60,
	["AIM-282-155"] = 24 * 60 * 60,
	["AIM-541-492"] = 24 * 60 * 60,
	-- 7 days
	["AIM-214-769"] = 7 * 24 * 60 * 60,
	["AIM-466-277"] = 7 * 24 * 60 * 60,
	["AIM-700-660"] = 7 * 24 * 60 * 60,
	["AIM-703-515"] = 7 * 24 * 60 * 60,
	["AIM-300-466"] = 7 * 24 * 60 * 60,
	-- permanent
	["AIM-608-227"] = 0,
	["AIM-395-595"] = 0,
	["AIM-199-854"] = 0,
	["AIM-109-668"] = 0,
	["AIM-099-739"] = 0,
}

local GET_KEY_TEXT = "Open a ticket in our Discord server to get a key" -- hint shown under the button
local MAX_ATTEMPTS = 5 -- wrong tries before a lockout
local LOCKOUT_SECONDS = 30

local Expired = false
local keyRemaining = 0 -- seconds left on the key (0 = permanent)

local failedAttempts = 0
local lockedUntil = 0

local function checkKey(input)
	if os.clock() < lockedUntil then
		return {
			ok = false,
			message = ("Too many attempts. Try again in %ds."):format(math.ceil(lockedUntil - os.clock())),
		}
	end

	local key = (input:upper():gsub("%s+", ""))
	local duration = KEYS[key]

	if duration == nil then
		failedAttempts += 1
		if failedAttempts >= MAX_ATTEMPTS then
			failedAttempts = 0
			lockedUntil = os.clock() + LOCKOUT_SECONDS
			return { ok = false, message = ("Too many attempts. Try again in %ds."):format(LOCKOUT_SECONDS) }
		end
		return { ok = false, message = "Invalid key." }
	end

	failedAttempts = 0
	return { ok = true, remaining = duration }
end

local function runKeyGate()
	local startMessage = ""

	local blur = new("BlurEffect", { Size = 0, Parent = Lighting })
	tween(blur, 0.5, { Size = 20 })

	local keyGui = new("ScreenGui", {
		Name = "AimHubKey",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 200,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = PlayerGui,
	})

	local dim = new("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Parent = keyGui,
	})
	tween(dim, 0.5, { BackgroundTransparency = 0.45 })

	local card = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(360, 252),
		BackgroundColor3 = THEME.Background,
		ClipsDescendants = true,
		Parent = keyGui,
	}, { corner(14), stroke(THEME.Stroke, 1, 0) })

	local cardScale = new("UIScale", { Scale = 0.88, Parent = card })
	tween(cardScale, 0.5, { Scale = 1 }, Enum.EasingStyle.Back)

	-- accent bar
	new("Frame", {
		Size = UDim2.new(1, 0, 0, 3),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		Parent = card,
	}, { new("UIGradient", { Color = ColorSequence.new(THEME.Accent, THEME.Accent2) }) })

	new("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 22),
		Size = UDim2.new(1, 0, 0, 26),
		Font = Enum.Font.GothamBold,
		TextSize = 20,
		TextColor3 = THEME.Text,
		Text = "AimHub",
		Parent = card,
	})

	new("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 50),
		Size = UDim2.new(1, 0, 0, 18),
		Font = Enum.Font.Gotham,
		TextSize = 13,
		TextColor3 = THEME.SubText,
		Text = "Enter your key to continue",
		Parent = card,
	})

	local boxStroke = stroke(THEME.Stroke, 1, 0)
	local box = new("TextBox", {
		Position = UDim2.fromOffset(24, 88),
		Size = UDim2.new(1, -48, 0, 42),
		BackgroundColor3 = THEME.Surface,
		ClearTextOnFocus = false,
		Font = Enum.Font.GothamMedium,
		TextSize = 14,
		TextColor3 = THEME.Text,
		PlaceholderText = "XXX-XXX-0000",
		PlaceholderColor3 = THEME.SubText,
		Text = "",
		Parent = card,
	}, { corner(10), boxStroke })

	box.Focused:Connect(function()
		tween(boxStroke, 0.2, { Color = THEME.Accent })
	end)
	box.FocusLost:Connect(function()
		tween(boxStroke, 0.2, { Color = THEME.Stroke })
	end)

	local button = new("TextButton", {
		Position = UDim2.fromOffset(24, 142),
		Size = UDim2.new(1, -48, 0, 42),
		BackgroundColor3 = Color3.new(1, 1, 1),
		AutoButtonColor = false,
		Font = Enum.Font.GothamBold,
		TextSize = 14,
		TextColor3 = Color3.new(1, 1, 1),
		Text = "Verify Key",
		Parent = card,
	}, {
		corner(10),
		new("UIGradient", { Color = ColorSequence.new(THEME.Accent, THEME.Accent2) }),
	})

	button.MouseEnter:Connect(function()
		tween(button, 0.15, { BackgroundTransparency = 0.15 })
	end)
	button.MouseLeave:Connect(function()
		tween(button, 0.2, { BackgroundTransparency = 0 })
	end)

	local status = new("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(24, 192),
		Size = UDim2.new(1, -48, 0, 18),
		Font = Enum.Font.GothamMedium,
		TextSize = 12,
		TextColor3 = THEME.Danger,
		Text = startMessage,
		Parent = card,
	})

	new("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(24, 214),
		Size = UDim2.new(1, -48, 0, 18),
		Font = Enum.Font.Gotham,
		TextSize = 11,
		TextColor3 = THEME.SubText,
		Text = GET_KEY_TEXT,
		Parent = card,
	})

	local function setStatus(text, color)
		status.Text = text
		status.TextColor3 = color
	end

	local function shake()
		local base = card.Position
		for i = 1, 4 do
			tween(card, 0.04, { Position = base + UDim2.fromOffset(i % 2 == 0 and 9 or -9, 0) }, Enum.EasingStyle.Sine)
			task.wait(0.04)
		end
		tween(card, 0.08, { Position = base })
	end

	local done = Instance.new("BindableEvent")
	local busy = false

	local function submit()
		if busy then return end

		if (box.Text:gsub("%s", "")) == "" then
			setStatus("Enter a key first.", THEME.Danger)
			shake()
			return
		end

		busy = true
		button.Text = "Verifying..."
		setStatus("", THEME.SubText)

		local res = checkKey(box.Text)

		if res.ok then
			keyRemaining = res.remaining or 0
			button.Text = "Unlocked"
			setStatus("Key accepted. Welcome!", THEME.Success)
			task.wait(0.7)
			tween(cardScale, 0.3, { Scale = 0.88 })
			tween(dim, 0.3, { BackgroundTransparency = 1 })
			tween(blur, 0.3, { Size = 0 })
			task.wait(0.35)
			blur:Destroy()
			keyGui:Destroy()
			done:Fire()
		else
			button.Text = "Verify Key"
			setStatus(res.message or "Invalid key.", THEME.Danger)
			busy = false
			shake()
		end
	end

	button.MouseButton1Click:Connect(submit)
	box.FocusLost:Connect(function(enterPressed)
		if enterPressed then
			submit()
		end
	end)

	done.Event:Wait() -- the script stays here until a valid key is entered
end

runKeyGate()

----------------------------------------------------------------------
-- TARGETING
----------------------------------------------------------------------
local function isAlive(char)
	if not char then return false end
	local hum = char:FindFirstChildOfClass("Humanoid")
	return hum ~= nil and hum.Health > 0 and char:FindFirstChild("HumanoidRootPart") ~= nil
end

local function isEnemy(player)
	if player == LocalPlayer then return false end
	if Settings.TeamCheck and player.Team ~= nil and player.Team == LocalPlayer.Team then
		return false
	end
	return true
end

local function getAimPart(char)
	if Settings.AimPart == "Head" then
		return char:FindFirstChild("Head")
	end
	return char:FindFirstChild("UpperTorso")
		or char:FindFirstChild("Torso")
		or char:FindFirstChild("HumanoidRootPart")
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude

local function isVisible(part)
	local myChar = LocalPlayer.Character
	rayParams.FilterDescendantsInstances = myChar and { myChar } or {}
	local origin = Camera.CFrame.Position
	local result = Workspace:Raycast(origin, part.Position - origin, rayParams)
	return result == nil or result.Instance:IsDescendantOf(part.Parent)
end

local function getClosestTarget()
	local mouse = UserInputService:GetMouseLocation()
	local camPos = Camera.CFrame.Position
	local best, bestDist = nil, Settings.FOVRadius

	for _, player in ipairs(Players:GetPlayers()) do
		if isEnemy(player) and isAlive(player.Character) then
			local part = getAimPart(player.Character)
			if part then
				local pos, onScreen = Camera:WorldToViewportPoint(part.Position)
				if onScreen then
					local d = (Vector2.new(pos.X, pos.Y) - mouse).Magnitude
					if d < bestDist
						and (camPos - part.Position).Magnitude <= Settings.MaxDistance
						and (not Settings.WallCheck or isVisible(part))
					then
						best, bestDist = part, d
					end
				end
			end
		end
	end

	return best
end

----------------------------------------------------------------------
-- ESP
----------------------------------------------------------------------
local espFolder = new("Folder", { Name = "AimHubESP", Parent = PlayerGui })
local esp = {}

local function removeESP(player)
	local d = esp[player]
	if d then
		d.Highlight:Destroy()
		d.Billboard:Destroy()
		esp[player] = nil
	end
end

local function buildESP(player, char)
	if Expired then return end
	removeESP(player)
	local hum = char:WaitForChild("Humanoid", 10)
	local hrp = char:WaitForChild("HumanoidRootPart", 10)
	if not (hum and hrp) or not char.Parent then return end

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
		TextColor3 = THEME.Text,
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
		TextColor3 = THEME.SubText,
		TextStrokeTransparency = 0.5,
		Text = "",
		Parent = billboard,
	})

	esp[player] = {
		Highlight = highlight,
		Billboard = billboard,
		Name = nameLabel,
		Info = infoLabel,
		Humanoid = hum,
		Root = hrp,
	}
end

local function trackPlayer(player)
	if player == LocalPlayer then return end
	if player.Character then
		task.spawn(buildESP, player, player.Character)
	end
	player.CharacterAdded:Connect(function(char)
		buildESP(player, char)
	end)
	player.CharacterRemoving:Connect(function()
		removeESP(player)
	end)
end

for _, p in ipairs(Players:GetPlayers()) do
	trackPlayer(p)
end
Players.PlayerAdded:Connect(trackPlayer)
Players.PlayerRemoving:Connect(removeESP)

local function updateESP()
	local camPos = Camera.CFrame.Position
	for player, d in pairs(esp) do
		local alive = d.Humanoid.Health > 0 and d.Root.Parent ~= nil
		local dist = alive and (camPos - d.Root.Position).Magnitude or math.huge
		local show = Settings.ESP and alive and isEnemy(player) and dist <= Settings.MaxDistance

		d.Highlight.Enabled = show
		d.Billboard.Enabled = show

		if show then
			d.Name.Visible = Settings.ESPNames
			local parts = {}
			if Settings.ESPHealth then
				table.insert(parts, "HP " .. math.floor(d.Humanoid.Health))
			end
			if Settings.ESPDistance then
				table.insert(parts, math.floor(dist) .. "m")
			end
			d.Info.Text = table.concat(parts, "  •  ")
		end
	end
end

----------------------------------------------------------------------
-- GUI ROOT + FOV CIRCLE
----------------------------------------------------------------------
local gui = new("ScreenGui", {
	Name = "AimHubUI",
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
local EXPANDED = UDim2.fromOffset(400, 340)
local MINIMIZED = UDim2.fromOffset(250, 46)

local main = new("Frame", {
	Name = "Main",
	Position = UDim2.new(0.5, -200, 0.5, -170),
	Size = EXPANDED,
	BackgroundColor3 = THEME.Background,
	ClipsDescendants = true,
	Parent = gui,
}, {
	corner(14),
	stroke(THEME.Stroke, 1, 0),
})

local uiScale = new("UIScale", { Scale = 0.92, Parent = main })

-- Header (drag handle)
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
	Size = UDim2.new(0, 120, 1, 0),
	Font = Enum.Font.GothamBold,
	TextSize = 16,
	TextColor3 = THEME.Text,
	TextXAlignment = Enum.TextXAlignment.Left,
	Text = "AimHub",
	Parent = header,
})

new("TextLabel", {
	BackgroundTransparency = 1,
	Position = UDim2.fromOffset(92, 1),
	Size = UDim2.new(0, 60, 1, 0),
	Font = Enum.Font.GothamMedium,
	TextSize = 11,
	TextColor3 = THEME.SubText,
	TextXAlignment = Enum.TextXAlignment.Left,
	Text = "v1.0",
	Parent = header,
})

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
		tween(btn, 0.15, { BackgroundColor3 = hoverColor, TextColor3 = THEME.Text })
	end)
	btn.MouseLeave:Connect(function()
		tween(btn, 0.2, { BackgroundColor3 = THEME.Surface, TextColor3 = THEME.SubText })
	end)
	return btn
end

local closeBtn = headerButton("×", -12, THEME.Danger)
local minBtn = headerButton("–", -46, THEME.Surface2)

-- Accent line under the header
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
			NumberSequenceKeypoint.new(0, 0.2),
			NumberSequenceKeypoint.new(1, 0.8),
		}),
	}),
})

-- Tab bar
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

local tabNames = { "Combat", "Visuals", "Settings" }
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
		TextSize = 13,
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

local function addToggle(page, label, key)
	local row = makeRow(page, 40)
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

	btn.MouseButton1Click:Connect(function()
		Settings[key] = not Settings[key]
		render()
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
	}, { corner(7) })

	local function render(ratio, animate)
		local t = animate and 0.08 or 0
		tween(fill, t, { Size = UDim2.fromScale(ratio, 1) }, Enum.EasingStyle.Sine)
		tween(knob, t, { Position = UDim2.fromScale(ratio, 0.5) }, Enum.EasingStyle.Sine)
		valueLabel.Text = tostring(Settings[key]) .. suffix
	end

	local function setFromX(x)
		local ratio = math.clamp((x - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
		Settings[key] = math.floor(min + (max - min) * ratio + 0.5)
		render((Settings[key] - min) / (max - min), true)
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

	btn.MouseButton1Click:Connect(function()
		local idx = table.find(options, Settings[key]) or 0
		Settings[key] = options[(idx % #options) + 1]
		btn.Text = Settings[key]
	end)
end

local function addNote(page, text)
	new("TextLabel", {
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
addToggle(pages[1], "Aimbot  (hold Right Mouse)", "Aimbot")
addToggle(pages[1], "FOV Circle", "FOVCircle")
addSlider(pages[1], "FOV Radius", "FOVRadius", 40, 500, " px")
addSlider(pages[1], "Aim Speed", "AimSpeed", 5, 100, "%")
addCycle(pages[1], "Aim Part", "AimPart", { "Head", "Torso" })

-- Visuals
addToggle(pages[2], "ESP", "ESP")
addToggle(pages[2], "Show Names", "ESPNames")
addToggle(pages[2], "Show Health", "ESPHealth")
addToggle(pages[2], "Show Distance", "ESPDistance")

-- Settings
addToggle(pages[3], "Team Check", "TeamCheck")
addToggle(pages[3], "Wall Check", "WallCheck")
addSlider(pages[3], "Max Distance", "MaxDistance", 100, 3000, " st")
addNote(pages[3], "RightShift  –  show / hide this window\nDrag the header to move it\n\"–\" minimizes, \"×\" hides (RightShift brings it back)")

selectTab(1)

----------------------------------------------------------------------
-- WINDOW BEHAVIOUR: drag, minimize, close, show/hide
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
		uiScale.Scale = 0.92
		main.Visible = true
		tween(uiScale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	else
		tween(uiScale, 0.18, { Scale = 0.92 })
		task.delay(0.18, function()
			if uiScale.Scale < 0.95 then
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
		setVisible(not main.Visible or uiScale.Scale < 0.95)
	end
end)

-- Opening animation
tween(uiScale, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)

----------------------------------------------------------------------
-- MAIN LOOP
----------------------------------------------------------------------
RunService.RenderStepped:Connect(function()
	if Expired then return end

	-- FOV circle follows the cursor
	fovCircle.Visible = Settings.FOVCircle
	if Settings.FOVCircle then
		local m = UserInputService:GetMouseLocation()
		local size = Settings.FOVRadius * 2
		fovCircle.Position = UDim2.fromOffset(m.X, m.Y)
		fovCircle.Size = UDim2.fromOffset(size, size)
	end

	-- Aimbot (smooth camera lock while holding Right Mouse)
	if Settings.Aimbot and UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
		local target = getClosestTarget()
		if target then
			local camPos = Camera.CFrame.Position
			local goal = CFrame.lookAt(camPos, target.Position)
			Camera.CFrame = Camera.CFrame:Lerp(goal, math.clamp(Settings.AimSpeed / 100, 0.02, 1))
		end
	end

	updateESP()
end)

----------------------------------------------------------------------
-- KEY EXPIRY
----------------------------------------------------------------------
if keyRemaining > 0 then
	task.delay(keyRemaining, function()
		Expired = true
		for player in pairs(esp) do
			removeESP(player)
		end
		gui:Destroy()
		warn("[AimHub] Your key expired. Rejoin and enter a new key.")
	end)
end
