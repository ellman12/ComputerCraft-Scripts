if #arg < 2 then
	print("Usage: place_backwards <distance> <block id>")
	return
end

local distance, blockId = table.unpack(arg)
blockId = stringutils.ensureNamespace(blockId)

local function process()
	if not fuelutils.checkFuel(10) then
		error("No more fuel", 0)
	end

	if not invutils.selectItem(blockId) then
		error("No more blocks", 0)
	end

	turtle.back()
	turtle.place()
end

for i = 1, distance do
	process()
end


