**SAVE-03 · HEAD `7e7a92c`**

Обнаружены два дефекта Medium. Оба воспроизведены в Lune на имитации DataStore. Шесть существующих тестов проходят.

### 1. Medium — `PlayerService.luau:361–364,492–506`

- **Причина.** При закрытии сервера во время загрузки `BindToClose` пропускает незагруженную сессию. Если игрок ещё подключён, загрузка завершается успешно, `busy()` возвращает `false`, аренда остаётся на 360 секунд.
- **Исправление.** Установить флаг `closing` перед обходом сессий и учитывать его в `cancelled()`.
- **Проверка.** Задержать `load`, вызвать `BindToClose` при подключённом игроке. После завершения проверить `lock == nil`.

### 2. Medium — `DataService.luau:203–205`, `PlayerService.luau:430–436`

- **Причина.** Уведомление о потере аренды идентифицирует сессию только по `UserId`. Запоздалый отказ автосохранения A вызывает `Kick` для повторно вошедшего игрока B.
- **Исправление.** Привязать уведомление к исходной сессии или её уникальному токену.
- **Проверка.** Задержать автосохранение A, выполнить выход и повторный вход B, отклонить запись A. Игрок B должен остаться подключённым.

**Сверено:** [BindToClose](https://create.roblox.com/docs/reference/engine/classes/DataModel#BindToClose), [GetPlayerByUserId](https://create.roblox.com/docs/reference/engine/classes/Players#GetPlayerByUserId), [UpdateAsync](https://create.roblox.com/docs/reference/engine/classes/GlobalDataStore#UpdateAsync).

**LihFolk Vault V2:** `Session Locking and Profile Libraries`, `Saving Correctly - Autosave and BindToClose`, `DataStore Fundamentals`.

CHANGES_REQUIRED