--!strict
-- Диалоговые деревья: какие реплики видны и куда ведёт выбор. Чистая логика.

export type Condition = {
	done: string?, -- задание выполнено
	also: string?, -- и это тоже выполнено
	undone: string?, -- задание ещё не выполнено
	active: string?, -- задание взято
	untouched: string?, -- задание ещё не брали
	fresh: { string }?, -- ни одно из этих заданий ещё не брали
}

export type Option = { text: string, to: string, when: Condition? }
-- act: что происходит, когда разговор дошёл до этого узла (TraderService.acts). С такого узла обратно не возвращаются.
export type Node = { text: string, options: { Option }?, when: Condition?, act: string? }
-- Корневой узел всегда "root". Узел "intro" (знакомство) открывает разговор, пока верно его условие when.
export type Tree = { [string]: Node }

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
	if when.also and not log.completed[when.also] then
		return false
	end
	if when.undone and log.completed[when.undone] then
		return false
	end
	if when.active and not log.active[when.active] then
		return false
	end
	if when.untouched and (log.active[when.untouched] or log.completed[when.untouched]) then
		return false
	end
	for _, id in when.fresh or {} :: { string } do
		if log.active[id] or log.completed[id] then
			return false
		end
	end
	return true
end

-- С какого узла начинается разговор.
function Dialog.start(tree: Tree, log: Log): string
	local intro = tree.intro
	return if intro and allowed(intro.when, log) then "intro" else "root"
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
	if id ~= "root" and node.act == nil then
		table.insert(choices, { index = 0, text = BACK })
	end
	return node.text, choices
end

-- Следующий узел или nil, если такой реплики сейчас нет.
function Dialog.choose(tree: Tree, nodeId: string, index: number, log: Log): string?
	local node = tree[nodeId]
	if index == 0 then
		return if node and node.act then nil else "root"
	end
	local option = node and node.options and node.options[index]
	if option == nil or not allowed(option.when, log) or tree[option.to] == nil then
		return nil
	end
	return option.to
end

return Dialog
