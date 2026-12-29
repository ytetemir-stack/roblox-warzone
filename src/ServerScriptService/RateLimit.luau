-- RateLimit: сколько запросов подряд принимать от одного игрока.
-- burst запросов проходят сразу (при плохой связи нажатия приходят пачкой), дальше не чаще rate в секунду. Лишние просто отбрасываем.
local RateLimit = {}

function RateLimit.new(rate, burst)
	local buckets = setmetatable({}, { __mode = "k" }) -- [player] = { сколько осталось, когда считали }
	return function(player)
		local now = os.clock()
		local bucket = buckets[player]
		if not bucket then
			bucket = { burst, now }
			buckets[player] = bucket
		end
		bucket[1] = math.min(burst, bucket[1] + (now - bucket[2]) * rate)
		bucket[2] = now
		if bucket[1] < 1 then return false end
		bucket[1] -= 1
		return true
	end
end

return RateLimit
