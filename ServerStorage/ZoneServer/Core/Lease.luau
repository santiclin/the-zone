--!strict
-- Аренда записи профиля: кто и когда имеет право читать и писать. Чистая логика для UpdateAsync.

export type Lock = { token: string?, jobId: string?, time: number }
export type Record = { data: any, lock: Lock?, savedAt: number? }

local Lease = {}

-- Захватить запись. nil — ею владеет другая живая сессия.
function Lease.acquire(old: Record?, token: string, jobId: string, now: number, ttl: number): Record?
	local lock = old and old.lock
	if lock and lock.token ~= token and now - lock.time < ttl then
		return nil
	end
	return {
		data = if old then old.data else nil,
		lock = { token = token, jobId = jobId, time = now },
		savedAt = if old then old.savedAt else nil,
	}
end

-- Писать может только текущий владелец. После release запоздалая запись отклоняется.
function Lease.owns(old: Record?, token: string): boolean
	return old ~= nil and old.lock ~= nil and old.lock.token == token
end

function Lease.write(old: Record?, token: string, jobId: string, data: any, now: number, release: boolean): Record?
	if not Lease.owns(old, token) then
		return nil
	end
	return {
		data = data,
		lock = if release then nil else { token = token, jobId = jobId, time = now },
		savedAt = now,
	}
end

-- Снять аренду, не меняя данных.
function Lease.release(old: Record?, token: string): Record?
	if old == nil or not Lease.owns(old, token) then
		return nil
	end
	return { data = old.data, lock = nil, savedAt = old.savedAt }
end

return Lease
