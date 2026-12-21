-- Serpentine tunnel miner for CC:Tweaked mining turtles
--
-- Usage: tunnel <width> <height> <length> [--floor] [--torches] [--stay]
--
-- Setup: put the turtle at the bottom RIGHT corner of the tunnel, facing the
-- way you want to dig. The tunnel starts one block ahead and extends LEFT.
-- Load it with fuel, and optionally barrels and torches (any slots).

if not (stringutils and fuelutils and invutils) then
  print("Libraries aren't loaded. Run 'startup' (or reboot) first.")
  return
end

---------- Settings ----------
local BARREL = "minecraft:barrel"
local TORCH = "minecraft:torch"
local TORCH_SPACING = 8   -- rows between torches
local MIN_EMPTY = 3       -- unload when this many slots (or fewer) are empty
local MAX_FUEL_SLOTS = 6  -- fuel stacks to hold on to when unloading
local FUEL_MARGIN = 10    -- spare moves on top of the calculated need

-- Blocks usable as floor (nothing that falls)
local FILLER = {}
for _, name in ipairs({ "cobblestone", "cobbled_deepslate", "stone", "dirt",
  "netherrack", "andesite", "diorite", "granite", "tuff", "blackstone", "basalt" }) do
  FILLER[stringutils.ensureNamespace(name)] = true
end

local NEVER_BURN = { [BARREL] = true, ["minecraft:chest"] = true }

---------- Arguments ----------
local USAGE = "Usage: tunnel <width> <height> <length> [--floor] [--torches] [--stay]"
local opts, dims = {}, {}
for _, arg in ipairs({ ... }) do
  if arg == "--floor" or arg == "--torches" or arg == "--stay" then
    opts[arg:sub(3)] = true
  else
    local n = tonumber(arg)
    if not n or n < 1 or n % 1 ~= 0 then print(USAGE) return end
    dims[#dims + 1] = n
  end
end

if #dims ~= 3 then print(USAGE) return end
local width, height, length = dims[1], dims[2], dims[3]

---------- Movement ----------
-- depth: blocks forward of start, col: blocks left of start, y: blocks up
local depth, col, y = 0, 0, 0
local FORWARD, RIGHT, BACK, LEFT = 0, 1, 2, 3
local heading = FORWARD

local function face(dir)
  local turns = (dir - heading) % 4
  if turns == 3 then
    turtle.turnLeft()
  else
    for _ = 1, turns do turtle.turnRight() end
  end
  heading = dir
end

-- Keep trying until the move works, digging or attacking whatever is in the way
local function push(move, detect, dig, attack)
  local fails = 0
  while not move() do
    local cleared
    if detect() then cleared = dig() else cleared = attack() end
    if not cleared then
      fails = fails + 1
      if fails > 20 then error("path is blocked", 0) end
      sleep(0.5)
    end
  end
end

local function forward()
  push(turtle.forward, turtle.detect, turtle.dig, turtle.attack)
  if heading == FORWARD then depth = depth + 1
  elseif heading == BACK then depth = depth - 1
  elseif heading == LEFT then col = col + 1
  else col = col - 1 end
end

local function goY(target)
  while y < target do
    push(turtle.up, turtle.detectUp, turtle.digUp, turtle.attackUp)
    y = y + 1
  end
  while y > target do
    push(turtle.down, turtle.detectDown, turtle.digDown, turtle.attackDown)
    y = y - 1
  end
end

local function goCol(target)
  if col ~= target then face(target > col and LEFT or RIGHT) end
  while col ~= target do forward() end
end

local function goHome()
  if depth > 0 then
    goCol(0)
    goY(0)
    face(BACK)
    while depth > 0 do forward() end
  end
  face(FORWARD)
end

---------- Inventory ----------
local function emptySlots()
  local n = 0
  for slot = 1, 16 do
    if turtle.getItemCount(slot) == 0 then n = n + 1 end
  end
  return n
end

-- Turtle must be facing the wall. Puts a barrel in it and empties into it.
local function unload()
  local found, block = turtle.inspect()
  if not (found and block.name == BARREL) then
    while turtle.detect() and turtle.dig() do sleep(0.4) end
    if not (invutils.selectItem(BARREL) and turtle.place()) then
      error("Could not place a barrel", 0)
    end
  end

  local fillerKept, fuelKept = 0, 0
  for slot = 1, 16 do
    local item = turtle.getItemDetail(slot)
    if item and item.name ~= BARREL and item.name ~= TORCH then
      turtle.select(slot)
      if opts.floor and FILLER[item.name] and fillerKept < 1 then
        fillerKept = fillerKept + 1
      elseif not NEVER_BURN[item.name] and turtle.refuel(0)
          and fuelKept < MAX_FUEL_SLOTS then
        fuelKept = fuelKept + 1
      else
        turtle.drop()
      end
    end
  end
end

local function checkInventory()
  if emptySlots() > MIN_EMPTY then return end
  if not invutils.selectItem(BARREL) then
    error("inventory full and no barrels left", 0)
  end

  face(col == 0 and RIGHT or LEFT)  -- Usually already facing it
  unload()
end

---------- Mining ----------
local function placeFloor()
  for slot = 1, 16 do
    local item = turtle.getItemDetail(slot)
    if item and FILLER[item.name] then
      turtle.select(slot)
      turtle.placeDown()
      return
    end
  end
end

local function clearAround()
  if y + 1 < height then
    while turtle.detectUp() and turtle.digUp() do
      -- at the ceiling, give any gravel above time to drop
      if y + 1 == height - 1 then sleep(0.4) end
    end
  end
  if y > 0 and turtle.detectDown() then turtle.digDown() end
  if opts.floor and y == 0 and not turtle.detectDown() then placeFloor() end
end

-- Cross from one side of the tunnel to the other at the current height
local function mineStrip()
  local target = col == 0 and width - 1 or 0
  clearAround()
  while col ~= target do
    face(target > col and LEFT or RIGHT)
    forward()
    clearAround()
  end
end

-- Heights the turtle drives at. Each pass clears up to 3 layers (dig up, forward, down). Floor filling needs one pass along the very bottom.
local levels, nextLayer = {}, 0
if opts.floor or height < 3 then
  levels[1], nextLayer = 0, 2
end

while nextLayer < height do
  local level = math.min(nextLayer + 1, math.max(height - 2, nextLayer - 1))
  levels[#levels + 1] = level
  nextLayer = level + 2
end

local function mineRow()
  -- Start with the closest level, so we zig-zag instead of resetting
  local first, last, step = 1, #levels, 1
  if math.abs(y - levels[#levels]) < math.abs(y - levels[1]) then
    first, last, step = #levels, 1, -1
  end
  for i = first, last, step do
    goY(levels[i])
    mineStrip()
    checkInventory()
  end
end

-- Torches go in a notch dug into the side wall, at the end of a row when the
-- turtle is already facing that wall. A turtle can only place into an empty
-- block, so a notch is how a torch gets onto a wall, and it keeps the tunnel clear.
local function placeTorch()
  if not invutils.selectItem(TORCH) then return end
  face(col == 0 and RIGHT or LEFT)

  -- Try the torch height first, then the blocks beside it in case a barrel is there
  local base = math.min(1, height - 1)
  for _, h in ipairs({ base, base + 1, base - 1 }) do
    if h >= 0 and h < height then
      goY(h)
      local found, block = turtle.inspect()
      local name = found and block.name
      if name == TORCH then return end  -- Already lit
      if name ~= BARREL then
        while turtle.detect() and turtle.dig() do sleep(0.4) end
        turtle.place()
        return
      end
    end
  end
end

-- Make sure there's enough to mine the next row AND get home afterwards
local function ensureFuel(row)
  local rowCost = 1 + #levels * (width - 1) + height + 1
  local homeCost = row + width + height
  local need = rowCost + homeCost + FUEL_MARGIN
  local level = fuelutils.checkFuel(need, NEVER_BURN)
  if level ~= "unlimited" and level < need then error("low fuel", 0) end
end

---------- Main ----------
if opts.torches and not invutils.selectItem(TORCH) then
  print("Warning: no torches in inventory")
end

if not invutils.selectItem(BARREL) then
  print("Warning: no barrels, will head home when full")
end

local ok, err = pcall(function()
  for row = 1, length do
    ensureFuel(row)
    face(FORWARD)
    forward()
    mineRow()
    if opts.torches and row % TORCH_SPACING == math.floor(TORCH_SPACING / 2) then
      placeTorch()
    end
    print("Row " .. row .. "/" .. length)
  end
end)

if not ok then
  if tostring(err):find("Terminated") then error(err, 0) end  -- Ctrl+T: stay put
  print("Stopping early: " .. tostring(err))
end

if ok and opts.stay then
  print("Done. Staying at the end of the tunnel.")
else
  goHome()
  print("Back at start.")
end

