local invutils = {}

-- Selects the first slot containing itemName (e.g. "minecraft:cobblestone").
-- Returns (true, slotNumber on success), or false on failure.
function invutils.selectItem(itemName)
  for slot = 1, 16 do
    local item = turtle.getItemDetail(slot)

    if item and item.name == itemName then
      turtle.select(slot)
      return true, slot
    end
  end

  return false
end

return invutils

