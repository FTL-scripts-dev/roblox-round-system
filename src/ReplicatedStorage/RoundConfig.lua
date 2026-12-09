-- RoundConfig (ModuleScript in ReplicatedStorage)
-- All the tweakable settings for the round system live here,
-- so game designers can change timings without touching the services.

local RoundConfig = {
	MinPlayers = 2, -- players needed before intermission starts
	IntermissionTime = 15, -- seconds
	VoteTime = 10,
	RoundTime = 120,
	PostRoundTime = 6,
	MapChoices = 3, -- how many random maps are put up for the vote

	TeamsEnabled = true,
	Teams = {
		{ Name = "Red", Color = BrickColor.new("Bright red") },
		{ Name = "Blue", Color = BrickColor.new("Bright blue") },
	},

	WinReward = 1, -- added to the Wins leaderstat for each winner
}

return RoundConfig
