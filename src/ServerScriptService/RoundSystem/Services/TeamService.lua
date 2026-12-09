-- TeamService (ModuleScript)
-- Creates the teams, balances players across them and reports
-- how many players are still alive on each team.

local Teams = game:GetService("Teams")

local TeamService = {}

local teamList: { Team } = {}

function TeamService.Init(teamConfigs)
	for _, info in teamConfigs do
		local team = Teams:FindFirstChild(info.Name) or Instance.new("Team")
		team.Name = info.Name
		team.TeamColor = info.Color
		team.AutoAssignable = false -- players only join a team when a round starts
		team.Parent = Teams
		table.insert(teamList, team)
	end
end

-- Shuffle, then deal players out like cards so team sizes never differ by more than one.
function TeamService.Assign(players: { Player })
	if #teamList == 0 then
		return
	end

	local shuffled = table.clone(players)
	for i = #shuffled, 2, -1 do
		local j = math.random(i)
		shuffled[i], shuffled[j] = shuffled[j], shuffled[i]
	end

	for index, player in shuffled do
		player.Neutral = false
		player.Team = teamList[(index - 1) % #teamList + 1]
	end
end

function TeamService.Clear(players: { Player })
	for _, player in players do
		player.Team = nil
		player.Neutral = true
	end
end

-- Returns { [Team] = number of alive players on that team }.
function TeamService.CountAlive(alive: { [Player]: boolean }): { [Team]: number }
	local counts = {}
	for player in alive do
		local team = player.Team
		if team then
			counts[team] = (counts[team] or 0) + 1
		end
	end
	return counts
end

return TeamService
