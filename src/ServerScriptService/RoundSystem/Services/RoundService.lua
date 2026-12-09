-- RoundService (ModuleScript)
-- The main game loop:
--   wait for players -> intermission -> map vote -> round (eliminations) -> results -> reset

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ReplicatedStorage:WaitForChild("RoundConfig"))
local TeamService = require(script.Parent.TeamService)
local VotingService = require(script.Parent.VotingService)

local RoundService = {}

local mapsFolder = ServerStorage:WaitForChild("Maps")
local remotes: Folder

local alive: { [Player]: boolean } = {}
local connections: { RBXScriptConnection } = {}
local currentMap: Instance? = nil

---------------------------------------------------------------- helpers

local function setStatus(text: string, timeLeft: number?)
	remotes:SetAttribute("Status", text)
	remotes:SetAttribute("TimeLeft", timeLeft or 0)
end

-- Counts down once per second. Returns true if `shouldStop` ended it early.
local function countdown(label: string, seconds: number, shouldStop: (() -> boolean)?): boolean
	for t = seconds, 1, -1 do
		if shouldStop and shouldStop() then
			return true
		end
		setStatus(label, t)
		task.wait(1)
	end
	return false
end

local function shuffle(list)
	for i = #list, 2, -1 do
		local j = math.random(i)
		list[i], list[j] = list[j], list[i]
	end
	return list
end

local function pickMapOptions(): { string }
	local names = {}
	for _, map in mapsFolder:GetChildren() do
		table.insert(names, map.Name)
	end
	shuffle(names)
	return { table.unpack(names, 1, math.min(Config.MapChoices, #names)) }
end

-- Maps can have Spawns/Red, Spawns/Blue for team spawns; otherwise any part in Spawns is used.
local function getSpawns(map: Instance, player: Player): { BasePart }
	local spawnsFolder = map:FindFirstChild("Spawns")
	if not spawnsFolder then
		return {}
	end

	local teamFolder = player.Team and spawnsFolder:FindFirstChild(player.Team.Name)
	local parts = {}
	for _, descendant in (teamFolder or spawnsFolder):GetDescendants() do
		if descendant:IsA("BasePart") then
			table.insert(parts, descendant)
		end
	end
	return parts
end

local function aliveCount(): number
	local count = 0
	for _ in alive do
		count += 1
	end
	return count
end

local function eliminate(player: Player)
	if not alive[player] then
		return
	end
	alive[player] = nil
	remotes.Announce:FireAllClients(player.DisplayName .. " was eliminated!")
end

local function roundIsDecided(): boolean
	if Config.TeamsEnabled then
		local teamsLeft = 0
		for _ in TeamService.CountAlive(alive) do
			teamsLeft += 1
		end
		return teamsLeft <= 1
	end
	return aliveCount() <= 1
end

-- Returns the result message and the players who get rewarded.
local function resolveWinner(): (string, { Player })
	if Config.TeamsEnabled then
		local bestTeam, bestCount, tie = nil, 0, false
		for team, count in TeamService.CountAlive(alive) do
			if count > bestCount then
				bestTeam, bestCount, tie = team, count, false
			elseif count == bestCount then
				tie = true
			end
		end
		if not bestTeam or tie then
			return "It's a draw!", {}
		end

		local winners = {}
		for player in alive do
			if player.Team == bestTeam then
				table.insert(winners, player)
			end
		end
		return bestTeam.Name .. " team wins!", winners
	end

	local survivors = {}
	for player in alive do
		table.insert(survivors, player)
	end
	if #survivors == 0 then
		return "Nobody survived!", {}
	elseif #survivors == 1 then
		return survivors[1].DisplayName .. " wins!", survivors
	end
	return "Time's up! " .. #survivors .. " players survived.", survivors
end

local function reward(players: { Player })
	for _, player in players do
		local stats = player:FindFirstChild("leaderstats")
		local wins = stats and stats:FindFirstChild("Wins")
		if wins then
			wins.Value += Config.WinReward
		end
	end
end

-- Disconnects everything from the round so nothing leaks between rounds.
local function cleanup()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	table.clear(alive)

	if currentMap then
		currentMap:Destroy()
		currentMap = nil
	end

	TeamService.Clear(Players:GetPlayers())
	for _, player in Players:GetPlayers() do
		player:LoadCharacter() -- respawn everyone at the lobby
	end
end

---------------------------------------------------------------- round flow

local function runRound()
	-- 1. Wait for enough players
	while #Players:GetPlayers() < Config.MinPlayers do
		setStatus(string.format("Waiting for players (%d/%d)", #Players:GetPlayers(), Config.MinPlayers))
		task.wait(1)
	end

	-- 2. Intermission (cancelled if players leave)
	local cancelled = countdown("Intermission", Config.IntermissionTime, function()
		return #Players:GetPlayers() < Config.MinPlayers
	end)
	if cancelled then
		return
	end

	-- 3. Map vote
	local options = pickMapOptions()
	if #options == 0 then
		warn("[RoundService] Add at least one map Model to ServerStorage.Maps")
		setStatus("No maps found")
		task.wait(5)
		return
	end
	task.spawn(countdown, "Vote for a map", Config.VoteTime)
	local chosen = VotingService.Run(options, Config.VoteTime)

	-- 4. Load the map and move players in
	currentMap = mapsFolder:FindFirstChild(chosen):Clone()
	currentMap.Parent = workspace
	remotes.Announce:FireAllClients(chosen .. " won the vote!")

	local participants = {}
	for _, player in Players:GetPlayers() do
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if humanoid and humanoid.Health > 0 then
			table.insert(participants, player)
		end
	end

	if Config.TeamsEnabled then
		TeamService.Assign(participants)
	end

	for _, player in participants do
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			local spawns = getSpawns(currentMap, player)
			if #spawns > 0 then
				character:PivotTo(spawns[math.random(#spawns)].CFrame + Vector3.new(0, 4, 0))
			end

			alive[player] = true
			table.insert(connections, humanoid.Died:Connect(function()
				eliminate(player)
			end))
		end
	end
	table.insert(connections, Players.PlayerRemoving:Connect(eliminate))

	-- 5. Play until one player/team is left or time runs out
	countdown("Round", Config.RoundTime, roundIsDecided)

	-- 6. Results and reset
	local message, winners = resolveWinner()
	reward(winners)
	remotes.Announce:FireAllClients(message)
	countdown(message, Config.PostRoundTime)
	cleanup()
end

---------------------------------------------------------------- public API

function RoundService.Init(remoteFolder: Folder)
	remotes = remoteFolder
	if Config.TeamsEnabled then
		TeamService.Init(Config.Teams)
	end
	VotingService.Init(remoteFolder)
end

function RoundService.Start()
	task.spawn(function()
		while true do
			-- pcall keeps the loop alive if a round errors, and cleans up the broken round
			local ok, err = pcall(runRound)
			if not ok then
				warn("[RoundService] Round errored:", err)
				cleanup()
				task.wait(3)
			end
		end
	end)
end

return RoundService
