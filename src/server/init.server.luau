--!strict
-- SEED 서버: 성장 상태의 정본. 성장 "단계"가 바뀔 때만 숲 타워에 반영한다.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
remotes.Parent = ReplicatedStorage

local reportMinigame = Instance.new("RemoteEvent")
reportMinigame.Name = Config.Remotes.ReportMinigame
reportMinigame.Parent = remotes

local stageChanged = Instance.new("RemoteEvent")
stageChanged.Name = Config.Remotes.StageChanged
stageChanged.Parent = remotes

type PlayerState = { stageIndex: number, fungusNodes: number }
local states: { [Player]: PlayerState } = {}

local function setStage(player: Player, newIndex: number)
	local state = states[player]
	if not state or state.stageIndex == newIndex then
		return
	end
	state.stageIndex = newIndex
	stageChanged:FireAllClients(player.UserId, Config.Stages[newIndex])
end

Players.PlayerAdded:Connect(function(player)
	states[player] = { stageIndex = 1, fungusNodes = 0 }
	stageChanged:FireAllClients(player.UserId, Config.Stages[1])
end)

Players.PlayerRemoving:Connect(function(player)
	states[player] = nil
end)

-- 임시: 균류 단계에서 노드 연결 1회 = 보고 1회. 서버에서 값 검증.
reportMinigame.OnServerEvent:Connect(function(player, kind: unknown)
	local state = states[player]
	if not state or kind ~= "FungusNodeConnected" then
		return
	end
	if Config.Stages[state.stageIndex] ~= "Fungus" then
		return
	end
	state.fungusNodes += 1
	if state.fungusNodes >= Config.FungusNodesToSeed then
		setStage(player, 2) -- Seed
	end
end)
