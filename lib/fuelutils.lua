local fuelutils = {}

-- Wooden containers count as furnace fuel, so protect them by default.
local DEFAULT_KEEP = {
  ["minecraft:barrel"] = true,
  ["minecraft:chest"] = true,
}

-- Refuels if fuel is below `threshold`. Returns current fuel level.
-- `keep` is an optional set of item names that must never be burned.
function fuelutils.checkFuel(threshold, keep)
  threshold = threshold or 100
  keep = keep or DEFAULT_KEEP

  local level = turtle.getFuelLevel()
  if level < threshold then
    local originalSlot = turtle.getSelectedSlot()

    for slot = 1, 16 do
      local item = turtle.getItemDetail(slot)
      if item and not keep[item.name] then
        turtle.select(slot)

        if turtle.refuel(0) then
          turtle.refuel()
          level = turtle.getFuelLevel()
          if level >= threshold then break end
        end
      end
    end

    turtle.select(originalSlot)
  end

  return turtle.getFuelLevel()
end

return fuelutils

