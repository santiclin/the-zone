--!strict
-- Ключи: в каком ящике карты лежит ключ и что сказать игроку у запертого замка.
-- Ключ выдаётся один раз и не теряется, поэтому тайник помнить не нужно: достаточно проверить рюкзак.
-- Карту доступа и декодер дают задания (Data/Quests: gives и награда).

local Keys = {}

-- ContainerId -> ключ внутри
Keys.containers = {
	mil_stash_heli = "key_mil_armory",
	fac_catwalk_crate = "key_lab_safe",
	prip_lobby_01 = "key_prip_store",
	prip_school_01 = "key_prip_stadium",
	zaton_stash_barge = "key_zaton_chest",
} :: { [string]: string }

Keys.hints = {
	key_mil_armory = "На бирке замка подпись: ключ у старшего смены. Его смена улетела на вертолёте и далеко не ушла",
	key_lab_safe = "На сейфе заводской номер. Второй такой же стоит на контейнере в цехе с турбинами, на мостике",
	key_prip_store = "На двери записка: «Ключ у Зои, первый подъезд». Дом стоит за площадью",
	key_prip_stadium = "На замке жетон «Спортинвентарь, школа № 1». Школа стоит в конце поперечной улицы",
	key_zaton_chest = "Рундук боцмана. Говорят, он ушёл на баржу и ключ забрал с собой",
	key_lab_access = "Замок ждёт карту доступа. О ней знает доктор Вельц",
	key_decoder = "Кодовый замок. Его возьмёт только декодер: такой может собрать доктор Вельц",
} :: { [string]: string }

function Keys.hint(id: string): string
	return Keys.hints[id] or ""
end

return Keys
