--!strict
-- Диалоговые деревья: какие реплики видны и куда ведёт выбор. Чистая логика.

export type Condition = {
	done: string?, -- задание выполнено
	undone: string?, -- задание ещё не выполнено
	active: string?, -- задание взято
}

export type Option = { text: string, to: string, when: Condition? }
export type Node = { text: string, options: { Option }? }
export type Tree = { [string]: Node } -- корневой узел всегда "root"

export type Log = { active: { [string]: any }, completed: { [string]: any } }
export type Choice = { index: number, text: string }

local Dialog = {}

local BACK = "Спросить о другом"

local function allowed(when: Condition?, log: Log): boolean
	if when == nil then
		return true
	end
	if when.done and not log.completed[when.done] then
		return false
	end
	if when.undone and log.completed[when.undone] then
		return false
	end
	if when.active and not log.active[when.active] then
		return false
	end
	return true
end

-- Текст узла и доступные реплики. Из любого узла, кроме корня, можно вернуться (index 0).
function Dialog.view(tree: Tree, nodeId: string, log: Log): (string, { Choice })
	local id = if tree[nodeId] then nodeId else "root"
	local node = tree[id]
	local choices: { Choice } = {}
	for i, o in node.options or {} :: { Option } do
		if allowed(o.when, log) then
			table.insert(choices, { index = i, text = o.text })
		end
	end
	if id ~= "root" then
		table.insert(choices, { index = 0, text = BACK })
	end
	return node.text, choices
end

-- Следующий узел или nil, если такой реплики сейчас нет.
function Dialog.choose(tree: Tree, nodeId: string, index: number, log: Log): string?
	if index == 0 then
		return "root"
	end
	local node = tree[nodeId]
	local option = node and node.options and node.options[index]
	if option == nil or not allowed(option.when, log) or tree[option.to] == nil then
		return nil
	end
	return option.to
end

return Dialog
