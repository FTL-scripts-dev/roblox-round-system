# Roblox Round System

A modular, server-authoritative round system for Roblox, written in Luau.

**Features**
- Full round loop: waiting for players, intermission, map vote, round, results, reset
- Map voting with live vote counts, vote changing and random tie-breaking
- Auto-balanced teams (any number of teams) with team spawn support
- Eliminations on death or leaving, with last player / last team standing win checks
- Win rewards through a `Wins` leaderstat
- HUD built in code: status bar with countdown, vote buttons and announcements
- All settings in one config module

## Structure

```
src/
  ReplicatedStorage/
    RoundConfig.lua              -- ModuleScript: timings, teams, rewards
  ServerScriptService/
    RoundSystem/
      Main.server.lua            -- Script: creates remotes + leaderstats, starts the loop
      Services/
        RoundService.lua         -- ModuleScript: the game loop, eliminations, win checks
        VotingService.lua        -- ModuleScript: timed, validated voting
        TeamService.lua          -- ModuleScript: team creation, balancing, alive counts
  StarterPlayerScripts/
    RoundClient.client.lua       -- LocalScript: status bar, vote panel, announcements
```

## Setup

1. Recreate the structure above in Studio (`.server.lua` = Script, `.client.lua` = LocalScript, `.lua` = ModuleScript).
2. Create a folder called `Maps` in **ServerStorage** and put each map Model inside it. The Model's name is the name shown in the vote.
3. Inside each map, add a folder called `Spawns` containing Parts where players are placed. For team maps, use subfolders named after each team (`Spawns/Red`, `Spawns/Blue`).
4. Keep a `SpawnLocation` in the lobby with **Neutral** ticked. Eliminated players respawn there.
5. To test, use **Test > Clients and Servers** with 2+ players (rounds end instantly with only one player).

## Design notes

- **Server-authoritative:** clients only send a vote index. The server checks it's a whole number in range before counting it, and handles every elimination and win check itself.
- **No leaks between rounds:** every connection made during a round is stored and disconnected in `cleanup()`, and the map is destroyed.
- **Self-healing loop:** each round runs inside `pcall`, so an error cleans up and starts the next round instead of breaking the server.
- **Modular:** voting and teams are separate services, so they can be reused in other game modes.
