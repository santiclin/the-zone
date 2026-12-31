--!strict
local Players=game:GetService("Players")
local Keys=require(script.Parent.Keys)
local Sight=require(game:GetService("ReplicatedStorage").Zone.Shared.Sight)
local LOOK=.12 -- как часто проверяется, нет ли между игроком и вещью стены
-- search: обыск слышно. "open" — взялся за молнию, "dig" — роется внутри, "take" — поднял вещь с земли, "stop" — бросил на полпути.
local function new(search:(string)->())
	local params=RaycastParams.new()
	local service=game:GetService("ProximityPromptService")
	local visible:{[ProximityPrompt]:boolean}={}
	local pressed:ProximityPrompt?=nil
	local reach:{[ProximityPrompt]:number}={} -- с какого расстояния подсказка работает, если стены нет
	-- Табличку рисует HUD, стандартная подсказка Roblox не нужна.
	local function own(child:Instance)
		if not child:IsA("ProximityPrompt") then return end
		if not reach[child] then reach[child]=child.MaxActivationDistance end
		child.Style=Enum.ProximityPromptStyle.Custom
		-- клавишу действия игрок может переназначить; кнопку мыши движок для табличек не принимает
		local code=Keys.code("Use")
		child.KeyboardKeyCode=if code.Name:find("^Mouse") then Enum.KeyCode.None else code
	end
	table.insert(Keys.changed,function() for _,child in workspace:GetDescendants() do own(child) end end)
	for _,child in workspace:GetDescendants() do own(child) end
	workspace.DescendantAdded:Connect(own)
	-- Подсказка за стеной молчит. Гасим её расстоянием, а не Enabled: его меняет сервер.
	task.spawn(function()
		while true do
			task.wait(LOOK)
			local character=Players.LocalPlayer.Character
			local root=character and character:FindFirstChild("HumanoidRootPart")
			if not (character and root and root:IsA("BasePart")) then continue end
			local eyes=Sight.eyes(character)
			for prompt,far in reach do
				local holder=prompt.Parent
				if not holder or not prompt:IsDescendantOf(workspace) then reach[prompt]=nil; continue end
				local at=if holder:IsA("Attachment") then holder.WorldPosition elseif holder:IsA("PVInstance") then holder:GetPivot().Position else nil
				if at and (at-root.Position).Magnitude<far+12 then
					local want=if Sight.clear(eyes,holder) then far else 0
					if prompt.MaxActivationDistance~=want then prompt.MaxActivationDistance=want end
				end
			end
		end
	end)
	local function release()
		local prompt=pressed
		pressed=nil
		if prompt and prompt.Parent then prompt:InputHoldEnd() end
	end
	service.PromptShown:Connect(function(prompt) visible[prompt]=true end)
	service.PromptHidden:Connect(function(prompt)
		visible[prompt]=nil
		if prompt==pressed then release() end
	end)
	-- Что сейчас удерживают: доля пройденного и сколько секунд осталось.
	local holding:ProximityPrompt?=nil
	service.PromptHidden:Connect(function(prompt) if holding==prompt then holding=nil end end)
	local since,doneAt=0,0
	service.PromptButtonHoldBegan:Connect(function(prompt) holding,since=prompt,os.clock() end)
	service.PromptButtonHoldEnded:Connect(function(prompt) if holding==prompt then holding=nil end end)
	service.PromptTriggered:Connect(function(prompt) if prompt.HoldDuration>.05 then holding,doneAt=nil,os.clock() end end)
	local searched:ProximityPrompt?=nil -- обыск доведён до конца: конец удержания его не обрывает
	local function searchable(prompt:ProximityPrompt):boolean return prompt:GetAttribute("ZonePrompt")=="Search" end
	service.PromptButtonHoldBegan:Connect(function(prompt)
		searched=nil
		if searchable(prompt) and prompt.HoldDuration>.05 then search("open") end
	end)
	service.PromptTriggered:Connect(function(prompt)
		if not searchable(prompt) then return end
		searched=prompt
		if prompt.ActionText=="Подобрать" then search("take") return end
		if prompt.HoldDuration<=.05 then search("open") end
		search("dig")
	end)
	service.PromptButtonHoldEnded:Connect(function(prompt)
		if searchable(prompt) and searched~=prompt then search("stop") end
	end)
	local function hold():(number?,number)
		local prompt=holding
		if prompt and prompt.Parent and prompt.Enabled and prompt.HoldDuration>.05 then
			local spent=os.clock()-since
			return math.clamp(spent/prompt.HoldDuration,0,1),math.max(0,prompt.HoldDuration-spent)
		end
		-- миг полной полосы, чтобы было видно: получилось
		if os.clock()-doneAt<.18 then return 1,0 end
		return nil,0
	end
	local function nearby(obj:Instance):ProximityPrompt?
		for prompt in visible do
			if prompt.Enabled and prompt:IsDescendantOf(obj) then return prompt end
		end
		return nil
	end
	-- Prompts already bound to the Use key are held by the engine. Touch and foreign keys are held here.
	local function native(prompt:ProximityPrompt):boolean
		local input=game:GetService("UserInputService").PreferredInput
		if input==Enum.PreferredInput.KeyboardAndMouse then return prompt.KeyboardKeyCode==Keys.code("Use") end
		return input==Enum.PreferredInput.Gamepad and prompt.GamepadKeyCode==Enum.KeyCode.DPadDown
	end
	-- Dropped bags ignore raycasts, so without an aimed prompt the one on screen is used.
	local function begin(obj:Instance?):boolean
		local prompt=nearby(obj or workspace) or nearby(workspace)
		if not prompt then return false end
		if not native(prompt) then
			release()
			pressed=prompt
			prompt:InputHoldBegin()
		end
		return true
	end
	local function ignore(character:Model?)
		params.FilterDescendantsInstances=if character then {character} else {}
	end
	local function target(camera:Camera):Instance?
		local ray=workspace:Raycast(camera.CFrame.Position,camera.CFrame.LookVector*16,params)
		local node:Instance?=if ray then ray.Instance else nil
		while node and node~=workspace do
			if node:HasTag("Zone_Trader") or node:HasTag("Zone_QuestGiver") or node:HasTag("Zone_QuestObject")
				or node:HasTag("Zone_LootContainer") or node:HasTag("Zone_Chest") or node:HasTag("Zone_Stash") or node:HasTag("Zone_ArtifactPickup")
				or node:HasTag("Zone_Campfire") or node:HasTag("Zone_Portal") then return node end
			node=node.Parent
		end
		return nil
	end
	local function label(obj:Instance?):string
		local prompt=nearby(obj or workspace) or nearby(workspace)
		if prompt then
			local what=if prompt.ObjectText~="" then prompt.ActionText..": "..prompt.ObjectText else prompt.ActionText
			return "[Use]  "..what..(if prompt.HoldDuration>.05 then "  (удерживать)" else "")
		end
		if not obj then return "" end
		local title=obj:GetAttribute("InteractionText") or obj:GetAttribute("DisplayName")
		if not title and (obj:HasTag("Zone_Stash") or obj:HasTag("Zone_ArtifactPickup") or obj:HasTag("Zone_Campfire") or obj:HasTag("Zone_Portal")) then return "" end
		-- Too far for the prompt: the name only, the key would do nothing yet.
		return tostring(title or obj.Name)
	end
	return {begin=begin,release=release,ignore=ignore,target=target,label=label,hold=hold,params=params}
end
return {new=new}
