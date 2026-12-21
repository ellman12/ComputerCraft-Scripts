if #arg < 2 then
	print("Usage: floor_replace <distance> <block id>")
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

	turtle.dig()
	turtle.forward()

	local has_block, data = turtle.inspectDown()
	if data.name == blockId then return end

	turtle.digDown()
	turtle.placeDown()
end

for i = 1, distance do
	process()
end

