--!strict
-- Минимальный типизированный сигнал для связи сервисов без циклических зависимостей.

export type Connection = { Disconnect: (self: Connection) -> () }

export type Signal<T...> = {
	Connect: (self: Signal<T...>, fn: (T...) -> ()) -> Connection,
	Fire: (self: Signal<T...>, T...) -> (),
}

local Signal = {}

function Signal.new<T...>(): Signal<T...>
	local handlers: { (T...) -> () } = {}
	local self = {}

	function self.Connect(_: any, fn: (T...) -> ()): Connection
		table.insert(handlers, fn)
		local conn = {}
		function conn.Disconnect(_: any)
			local i = table.find(handlers, fn)
			if i then
				table.remove(handlers, i)
			end
		end
		return conn :: any
	end

	function self.Fire(_: any, ...: any)
		local list: { any } = table.clone(handlers) :: any
		for _, fn in list do
			local ok, err = (pcall :: any)(fn, ...)
			if not ok then
				warn("[Zone] signal handler error: " .. tostring(err))
			end
		end
	end

	return self :: any
end

return Signal
