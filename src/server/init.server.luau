--!strict
-- SEED 서버: 성장 상태의 정본 + M0 뿌리 확장 그리드.
-- 성장 "단계"가 바뀔 때만 숲 타워에 반영한다.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local GridService = require(script.Parent.GridService)

local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
remotes.Parent = ReplicatedStorage

local reportMinigame = Instance.new("RemoteEvent")
reportMinigame.Name = Config.Remotes.ReportMinigame
reportMinigame.Parent = remotes

local stageChanged = Instance.new("RemoteEvent")
stageChanged.Name = Config.Remotes.StageChanged
stageChanged.Parent = remotes

local steerInput = Instance.new("RemoteEvent")
steerInput.Name = Config.Remotes.SteerInput
steerInput.Parent = remotes

local gridDelta = Instance.new("RemoteEvent")
gridDelta.Name = Config.Remotes.GridDelta
gridDelta.Parent = remotes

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

-- M0: 첫 루프를 닫으면 Sprout 단계로.
-- (균류 튜토리얼은 M5에서 붙는다. M0 프로토타입에서는 균류 게이트를 건너뛰고
-- 첫 루프가 곧 Sprout 진입이다.)
GridService.init(remotes, function(_elapsed: number)
	local player = GridService.getOwner()
	if player then
		setStage(player, 3) -- Sprout
	end
end)

print("[SEED] 서버 시작")
