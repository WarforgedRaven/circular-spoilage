------------------------------------------ SETTINGS -----------------------------------------
local setting_loop_number = settings.startup["circular-spoilage-loop-number"].value
local setting_even_loop = settings.startup["circular-spoilage-even-loops"].value
local setting_loop_range = settings.startup["circular-spoilage-irregularity-number"].value
local setting_use_custom_time = settings.startup["circular-spoilage-custom-spoil-time"].value
local setting_spol_min = settings.startup["circular-spoilage-custom-spoil-min"].value
local setting_spol_max = settings.startup["circular-spoilage-custom-spoil-max"].value
---------------------------------------------------------------------------------------------

local all_item_table = table.deepcopy(data.raw["item"])
local total_item_count = 0
local key_holder = {}
local random_holder = {}
-- 60 ticks * 60 seconds for 5 and 60 minutes
local spoil_min = 60 * 60 * 5
local spoil_max = 60 * 60 * 60

if setting_use_custom_time then
	spoil_min = setting_spol_min * 60
	spoil_max = setting_spol_max * 60
end

-- Determine how many items each spoilage loop will contain
-- Find how many items are in the game
for item_key, item in pairs(all_item_table) do
	if item.hidden == nil and item.parameter == nil and item.subgroup ~= "spawnables" then
		total_item_count = total_item_count + 1
		key_holder[total_item_count] = item_key
		random_holder[item_key] = math.random(0, 1000)
	end
end

table.sort(key_holder, function(a, b)
	return random_holder[a] > random_holder[b]
end)

-- Divide that by the number of desired spoilage loop
local items_per_loop = {}

for i = 1, setting_loop_number, 1 do
	local amount_per_loop = math.floor(total_item_count / setting_loop_number)
	-- Fudge the numbers a bit if the setting is for imperfect loops, by the amount in settings
	if not setting_even_loop then
		local range = math.floor(setting_loop_range * amount_per_loop / 100)
		amount_per_loop = amount_per_loop + math.random(-range, range)
	end

	-- The last spoilage loop is set to the max number to make sure no item is not in a spoilage loop
	if i == setting_loop_number then
		amount_per_loop = total_item_count
	end

	items_per_loop[i] = amount_per_loop
end

-- Keeps count of the current spoilage loop
local current_loop = 1
-- Keeps count of items per spoilage loop
local iteration_counter = 1
-- Keeps track of the first item of the spoilage loop
local first_item = nil
-- Keeps track of the previous spoilage loop's item
local previous_item = nil

for i = 1, total_item_count, 1 do
	local item_key = key_holder[i]
	local current_item = all_item_table[item_key]

	-- Draw an unused item
	-- On the first loop
	if iteration_counter == 1 then
		-- Keep track of the first item to set it to spoil to the last item in the spoilage loop
		first_item = item_key
	end

	-- if the temporary variable is not nil then it is not the first item in the loop
	if previous_item ~= nil then
		-- set the current item to spoil to the previous item
		current_item.spoil_result = previous_item
		current_item.spoil_ticks = math.random(spoil_min, spoil_max)
		current_item.spoil_to_trigger_result = nil

		data.extend({ current_item })
	end

	-- On the last loop
	if iteration_counter == items_per_loop[current_loop] then
		-- Set the first item to spoil to the last item
		local first_item = all_item_table[first_item]
		first_item.spoil_result = item_key
		first_item.spoil_ticks = math.random(spoil_min, spoil_max)
		first_item.spoil_to_trigger_result = nil

		data.extend({ first_item })
	end

	-- Keep the current item in memory to be used in the next loop
	previous_item = item_key

	-- increment the item counter
	iteration_counter = iteration_counter + 1

	if iteration_counter > items_per_loop[current_loop] then
		---------------------------------------------
		-- Logic to proceed to the next spoilage loop
		---------------------------------------------
		-- increment the current spoilage loop counter by one
		current_loop = current_loop + 1
		-- reset the other trackers
		iteration_counter = 1
		first_item = nil
		previous_item = nil
		---------------------------------------------
	end
end
