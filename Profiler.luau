local profiler = {}
profiler.__index = profiler
local Players = game:GetService("Players")

function profiler.new(user_id)
	local profile = {}
	profile.user_id = user_id
	setmetatable(profile, profiler)
	return profile
end

function profiler:get_products()
	-- Returns a table with items on sale from a player
	local marketplace = game:GetService("MarketplaceService")
	local http = game:GetService("HttpService")
	local getProductInfo = marketplace.GetProductInfo
	local getAsync = http.GetAsync
	local jsonDecode = http.JSONDecode

	local clothingUrl =
		"https://catalog.roproxy.com/v1/search/items/details?Category=3&CreatorType=1&CreatorTargetId=%s&Cursor=%s"

	local function getClothingRecursive(userId, cursor, clothing, maxTries)
		cursor = cursor or ""
		clothing = clothing or {}
		maxTries = maxTries or 10
		if maxTries == 0 then
			return
		end
		maxTries -= 1

		local requestUrl = clothingUrl:format(userId, cursor)
		local success, result = pcall(getAsync, http, requestUrl)
		if success then
			if result then
				local success2, result2 = pcall(jsonDecode, http, result)
				if success2 then
					if result2 then
						for _, clothingItem in ipairs(result2.data) do
							table.insert(clothing, clothingItem.id)
						end

						cursor = result2.nextPageCursor
						if cursor then
							return getClothingRecursive(userId, cursor, clothing, maxTries)
						else
							return clothing
						end
					end
				else
					warn(result2)
					task.wait()
					return getClothingRecursive(userId, cursor, clothing, maxTries)
				end
			end
		else
			warn(result)
			task.wait()
			return getClothingRecursive(userId, cursor, clothing, maxTries)
		end
	end

	local function getAssetPrice(assetId)
		local success, result = pcall(getProductInfo, marketplace, assetId)

		if success then
			if result then
				return result.PriceInRobux
			end
		else
			warn(result)
		end
	end

	local product_list = getClothingRecursive(self.user_id)
	local with_price = {}
	for _, id in product_list do
		local price = getAssetPrice(id)
		if price then
			with_price[id] = price
		end
	end

	return with_price
end

function profiler:get_info()
	-- Returns player info like their name and icon
	local info = {}

	info.name = Players:GetNameFromUserIdAsync(self.user_id)
	info.icon =
		Players:GetUserThumbnailAsync(self.user_id, Enum.ThumbnailType.AvatarThumbnail, Enum.ThumbnailSize.Size100x100)

	return info
end

return profiler
