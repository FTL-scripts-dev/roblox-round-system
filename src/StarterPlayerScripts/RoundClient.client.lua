-- RoundClient (LocalScript in StarterPlayerScripts)
-- Builds the HUD in code: round status at the top, a map vote panel and announcements.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("RoundRemotes")

local DARK = Color3.fromRGB(28, 28, 38)
local SELECTED = Color3.fromRGB(70, 130, 255)

local gui = Instance.new("ScreenGui")
gui.Name = "RoundHUD"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local function addCorner(instance: GuiObject)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = instance
end

local function makeLabel(props): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundColor3 = DARK
	label.BackgroundTransparency = 0.25
	label.TextColor3 = Color3.new(1, 1, 1)
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	for key, value in props do
		label[key] = value
	end
	addCorner(label)
	return label
end

---------------------------------------------------------------- status bar

local status = makeLabel({
	Size = UDim2.fromScale(0.4, 0.06),
	Position = UDim2.fromScale(0.5, 0.02),
	AnchorPoint = Vector2.new(0.5, 0),
	Parent = gui,
})

local function refreshStatus()
	local text = remotes:GetAttribute("Status") or ""
	local timeLeft = remotes:GetAttribute("TimeLeft") or 0
	status.Text = if timeLeft > 0 then string.format("%s - %d", text, timeLeft) else text
end

remotes:GetAttributeChangedSignal("Status"):Connect(refreshStatus)
remotes:GetAttributeChangedSignal("TimeLeft"):Connect(refreshStatus)
refreshStatus()

---------------------------------------------------------------- announcements

local announcement = makeLabel({
	Size = UDim2.fromScale(0.5, 0.05),
	Position = UDim2.fromScale(0.5, 0.1),
	AnchorPoint = Vector2.new(0.5, 0),
	BackgroundTransparency = 1,
	TextTransparency = 1,
	TextStrokeTransparency = 1,
	Parent = gui,
})

local fadeTween: Tween? = nil
remotes.Announce.OnClientEvent:Connect(function(message: string)
	if fadeTween then
		fadeTween:Cancel()
	end
	announcement.Text = message
	announcement.TextTransparency = 0
	announcement.TextStrokeTransparency = 0.5

	-- stay visible for 3 seconds, then fade out over 1 second
	fadeTween = TweenService:Create(
		announcement,
		TweenInfo.new(1, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 3),
		{ TextTransparency = 1, TextStrokeTransparency = 1 }
	)
	fadeTween:Play()
end)

---------------------------------------------------------------- vote panel

local votePanel = Instance.new("Frame")
votePanel.Size = UDim2.fromScale(0.5, 0.15)
votePanel.Position = UDim2.fromScale(0.5, 0.8)
votePanel.AnchorPoint = Vector2.new(0.5, 0.5)
votePanel.BackgroundTransparency = 1
votePanel.Visible = false
votePanel.Parent = gui

local layout = Instance.new("UIListLayout")
layout.FillDirection = Enum.FillDirection.Horizontal
layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
layout.Padding = UDim.new(0.02, 0)
layout.Parent = votePanel

local buttons: { TextButton } = {}

local function clearButtons()
	for _, button in buttons do
		button:Destroy() -- also disconnects the button's events
	end
	table.clear(buttons)
end

remotes.VoteStarted.OnClientEvent:Connect(function(options: { string })
	clearButtons()

	for index, mapName in options do
		local button = Instance.new("TextButton")
		button.Size = UDim2.fromScale(0.3, 1)
		button.BackgroundColor3 = DARK
		button.TextColor3 = Color3.new(1, 1, 1)
		button.Font = Enum.Font.GothamBold
		button.TextScaled = true
		button.Text = mapName .. "\n0 votes"
		button:SetAttribute("MapName", mapName)
		addCorner(button)
		button.Parent = votePanel

		button.Activated:Connect(function()
			remotes.CastVote:FireServer(index)
			for i, other in buttons do
				other.BackgroundColor3 = if i == index then SELECTED else DARK
			end
		end)

		buttons[index] = button
	end

	votePanel.Visible = true
end)

remotes.VoteUpdated.OnClientEvent:Connect(function(counts: { number })
	for index, button in buttons do
		local votes = counts[index] or 0
		button.Text = string.format("%s\n%d vote%s", button:GetAttribute("MapName"), votes, votes == 1 and "" or "s")
	end
end)

remotes.VoteEnded.OnClientEvent:Connect(function()
	votePanel.Visible = false
	clearButtons()
end)
