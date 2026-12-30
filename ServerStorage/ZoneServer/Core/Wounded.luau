--!strict
-- Правила раненых: кого обычное попадание роняет, а не убивает, и чего стоит игроку помощь или добивание.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Zone.Shared.Config)

local W = Config.Wounded

-- thinking: человек в своём уме. barred: главарь, боец арены или финала, помощник игрока, уже спасённый.
export type Who = { thinking: boolean, barred: boolean }
-- ordinary: пуля или нож. Взрыв, аномалия и кровотечение не в счёт.
export type Hit = { ordinary: boolean, headshot: boolean }
export type Outcome = { faction: number, karma: number, note: boolean }

local Wounded = {}

function Wounded.falls(who: Who, hit: Hit, chance: number, roll: number): boolean
	return who.thinking and not who.barred and hit.ordinary and not hit.headshot and roll < chance
end

-- Какую аптечку отдать: сначала обычную. count: сколько таких в рюкзаке.
function Wounded.medicine(count: (id: string) -> number): string?
	for _, id in W.Medicine do
		if count(id) > 0 then
			return id
		end
	end
	return nil
end

-- Помог. hostile: был ли он врагом, когда упал.
function Wounded.helped(hostile: boolean, roll: number): Outcome
	if hostile then
		return { faction = 0, karma = W.MercyKarma, note = false }
	end
	return { faction = W.HelpFaction, karma = W.HelpKarma, note = roll < W.NoteChance }
end

-- Добил.
function Wounded.finished(hostile: boolean): Outcome
	if hostile then
		return { faction = 0, karma = 0, note = false }
	end
	return { faction = -W.FinishFaction, karma = -W.FinishKarma, note = false }
end

return Wounded
