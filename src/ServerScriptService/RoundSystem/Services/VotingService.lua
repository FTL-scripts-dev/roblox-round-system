-- VotingService (ModuleScript)
-- Runs a timed vote between a list of options. Clients vote through a RemoteEvent,
-- the server validates every vote, broadcasts live counts and picks the winner.
-- Ties are broken at random.

local Players = game:GetService("Players")

local VotingService = {}

local remotes: Folder
local active: { options: { string }, votes: { [Player]: number } }? = nil

local function tally(): { number }
	local counts = table.create(#active.options, 0)
	for _, choice in active.votes do
		counts[choice] += 1
	end
	return counts
end

local function onCastVote(player: Player, choice: any)
	if not active then
		return
	end

	-- Never trust the client: the choice must be a whole number that matches an option.
	-- (NaN and infinity also fail the "% 1 == 0" check.)
	if typeof(choice) ~= "number" or choice % 1 ~= 0 then
		return
	end
	if choice < 1 or choice > #active.options then
		return
	end
	if active.votes[player] == choice then
		return -- same vote again, nothing to update
	end

	active.votes[player] = choice
	remotes.VoteUpdated:FireAllClients(tally())
end

function VotingService.Init(remoteFolder: Folder)
	remotes = remoteFolder
	remotes.CastVote.OnServerEvent:Connect(onCastVote)

	-- Remove votes from players who leave mid-vote.
	Players.PlayerRemoving:Connect(function(player)
		if active and active.votes[player] then
			active.votes[player] = nil
			remotes.VoteUpdated:FireAllClients(tally())
		end
	end)
end

-- Yields for `duration` seconds and returns the winning option.
function VotingService.Run(options: { string }, duration: number): string
	active = { options = options, votes = {} }
	remotes.VoteStarted:FireAllClients(options)

	task.wait(duration)

	local counts = tally()
	local best, leaders = -1, {}
	for index, count in counts do
		if count > best then
			best, leaders = count, { index }
		elseif count == best then
			table.insert(leaders, index)
		end
	end

	local winner = options[leaders[math.random(#leaders)]]
	active = nil
	remotes.VoteEnded:FireAllClients(winner)
	return winner
end

return VotingService
