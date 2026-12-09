-- Main (Script)
-- Entry point: creates the remotes and leaderstats, then starts the round loop.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RoundService = require(script.Parent:WaitForChild("Services"):WaitForChild("RoundService"))

-- Remotes
local remotes = Instance.new("Folder")
remotes.Name = "RoundRemotes"
for _, name in { "CastVote", "VoteStarted", "VoteUpdated", "VoteEnded", "Announce" } do
	local remote = Instance.new("RemoteEvent")
	remote.Name = name
	remote.Parent = remotes
end
remotes.Parent = ReplicatedStorage

-- Leaderstats
local function onPlayerAdded(player: Player)
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"

	local wins = Instance.new("IntValue")
	wins.Name = "Wins"
	wins.Parent = leaderstats

	leaderstats.Parent = player
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
	onPlayerAdded(player)
end

RoundService.Init(remotes)
RoundService.Start()
