-- ascended.lua - Used for Ascended Hands\

------------------
--#region HOOKS --
------------------

-- Reset Chips/Mult colors at end of round
	-- Needed because get_poker_hand_info isnt called at the end of the road
local evaluateroundref = G.FUNCS.evaluate_round
function G.FUNCS.evaluate_round()
	evaluateroundref()
	-- This is just the easiest way to check if its gold because lua is annoying
	if SMODS.Scoring_Parameters.chips.colour[1] == G.C.GOLD[1] then
		ease_colour(SMODS.Scoring_Parameters.chips.colour, G.C.CHIPS or G.C.BLUE, 0.3)
		ease_colour(SMODS.Scoring_Parameters.mult.colour, G.C.MULT or G.C.RED, 0.3)
		ease_colour(G.C.UI_MULT, G.C.RED, 0.3)
	end
end

-- UI changes to display ascensded hand details
local pokerhandinforef = G.FUNCS.get_poker_hand_info
function G.FUNCS.get_poker_hand_info(_cards)
	local text, loc_disp_text, poker_hands, scoring_hand, disp_text = pokerhandinforef(_cards)

	local hidden = false
	for _, card in pairs(scoring_hand) do
		if card.facing == "back" then
			hidden = true
			break
		end
	end

	-- funy display text (see localization/ascended_hand_text_generators)
	local ascend_hand_text_func = Spectrallib.safe_get(G.localization, "dynamic", "ascend_hand_text")
	if ascend_hand_text_func then
		loc_disp_text = ascend_hand_text_func(text, scoring_hand, loc_disp_text)
	end

	-- Get ascension power
	local asc_power = Spectrallib.calculate_ascension_power(text, _cards, scoring_hand)

	-- UI displaying ascension power
	G.GAME.current_round.current_hand.cry_asc_num = asc_power
	if G.GAME.badarg and G.GAME.badarg[text] and not hidden then
		-- Change chips and mult colors for badarg
		ease_colour(SMODS.Scoring_Parameters.chips.colour, copy_table(HEX("FF0000")), 0.3)
		ease_colour(SMODS.Scoring_Parameters.mult.colour, copy_table(HEX("FF0000")), 0.3)
        ease_colour(G.C.UI_MULT, copy_table(HEX("FF0000")), 0.3)
	elseif asc_power ~= 0 and not hidden then
		-- Change mult and chips colors if hand is ascended
		local col = Spectrallib.get_asc_colour(asc_power, text)
		ease_colour(SMODS.Scoring_Parameters.chips.colour, copy_table(col), 0.3)
		ease_colour(SMODS.Scoring_Parameters.mult.colour, copy_table(col), 0.3)
		ease_colour(G.C.UI_MULT, copy_table(col), 0.3)
		G.GAME.current_round.current_hand.cry_asc_num_text = " ("..SMODS.signed(asc_power)..")"
	else
		ease_colour(SMODS.Scoring_Parameters.chips.colour, G.C.CHIPS or G.C.BLUE, 0.3)
		ease_colour(SMODS.Scoring_Parameters.mult.colour, G.C.MULT or G.C.RED, 0.3)
		ease_colour(G.C.UI_MULT, G.C.MULT or G.C.RED, 0.3)
		G.GAME.current_round.current_hand.cry_asc_num_text = ""
	end

	return text, loc_disp_text, poker_hands, scoring_hand, disp_text
end

-- Add ascension power text to hand UI
local smodsgui_currenthandui_ref = SMODS.GUI.current_hand_ui
function SMODS.GUI.current_hand_ui(scale)
    local ret = smodsgui_currenthandui_ref(scale)
	if Spectrallib.can_mods_load{"Cryptid", "Cryptlib"} then return ret end

	local dynatext_cfg = {
		string = {{
			ref_table = G.GAME.current_round.current_hand,
			ref_value = "cry_asc_num_text"
		}},
		colours = {G.C.GOLD},
		shadow = true, float = true,
		scale = scale*1
	}
	table.insert(ret.nodes,
		{n=G.UIT.O, config={ id='cry_asc', func='cry_asc_UI_set', object=DynaText(dynatext_cfg)}}
	)
	return ret
end

--#endregion
------------------

----------------------
--#region FUNCTIONS --
----------------------

-- Sets color of Ascension power text
G.FUNCS.cry_asc_UI_set = function(e)
	e.config.object.colours = { G.C.GOLD }
	e.config.object:update_text()
end

-- Determines if Ascended Hands is enabled;
-- intended to be hooked for conditional activation.
---@return boolean|any
function Spectrallib.ascension_power_enabled()
	if Spectrallib.optional_feature("ascension_power") then return true end
end

-- Determines if all selected cards count toward Ascension Power;
-- intended to be hooked for conditional activation.
---@return boolean
function Spectrallib.has_tether()
	return false
end

-- Apply the ascension formula to a given value.
---@param value number
---@param asc_power number
---@return number
function Spectrallib.ascend(value, asc_power) -- edit this function at your leisure
	-- Ascension power fallback
    asc_power = asc_power or (1 + (G.GAME.nemesisnumber or 0))*(
		(G.GAME.current_round.current_hand.cry_asc_num or 0)
		+ (G.GAME.asc_power_hand or 0)
	)

	-- ???? please explanation
    local num2 = math.min(asc_power or 0, 50)
    local diff = asc_power - num2
    if to_big(asc_power or 0) > to_big(40) then
        num2 = num2 + diff ^ 0.3
    end
    asc_power = num2

	-- The formula
    return value * (to_big(Spectrallib.get_ascension_factor()) ^ to_big(asc_power))
end

-- Get the ascension threshold for a hand.
---@param hand_name string
---@return number|nil
function Spectrallib.hand_ascension_numbers(hand_name)
	local hand_ascension_number = Spectrallib.ascension_numbers[hand_name]
	-- type checks double as nil check
	if type(hand_ascension_number) == "function" then
		return hand_ascension_number()
	end
	return hand_ascension_number -- can be nil
end

-- Get the starting (hand-dependent) ascension power of the current hand;
-- intended to be hooked for additional sources.
---@param hand_name string
---@param hand_cards Card[]
---@param hand_scoring_cards Card[]
---@return number
function Spectrallib.calculate_starting_asc_power(hand_name, hand_cards, hand_scoring_cards)
	local starting_power = 0
	-- Get starting_power Ascension power from Poker Hands
	if hand_cards then
		local asc_threshold = Spectrallib.hand_ascension_numbers(hand_name)
		if asc_threshold then
			local card_count = Spectrallib.has_tether() and #hand_cards or #hand_scoring_cards
			starting_power = math.max(card_count - asc_threshold, 0)
		end
	end
	if G.GAME.hands[hand_name] and G.GAME.hands[hand_name].AscensionPower then
		starting_power = starting_power + G.GAME.hands[hand_name].AscensionPower
	end
	return starting_power
end

-- Get the bonus (external) ascension power of the current hand;
-- intended to be hooked for additional sources.
---@param hand_name string
---@param hand_cards Card[]
---@param hand_scoring_cards Card[]
---@return number
function Spectrallib.calculate_bonus_asc_power(hand_name, hand_cards, hand_scoring_cards)
	return 0
end

-- TODO: figure out why negative ascension power is just ignored entirely for no reason
-- Get the ascension power of the current hand.
---@param hand_name string
---@param hand_cards Card[]
---@param hand_scoring_cards Card[]
---@return number
function Spectrallib.calculate_ascension_power(hand_name, hand_cards, hand_scoring_cards)
	if not Spectrallib.ascension_power_enabled() then return G.GAME.hands[hand_name] and G.GAME.hands[hand_name].AscensionPower or 0 end

	local starting_power = Spectrallib.calculate_starting_asc_power(hand_name, hand_cards, hand_scoring_cards)
	local bonus_power = (G.GAME.bonus_asc_power or 0) + Spectrallib.calculate_bonus_asc_power(hand_name, hand_cards, hand_scoring_cards)

	local final_power = starting_power + bonus_power
	--[[ Needed to avoid awkwardness from raising to power of <1 (no its not)
	if 0 < final_power and final_power < 1 then
		final_power = 1
	end]]
	return final_power
end

---Level up the ascension power factor. Left around for back compat, `Spectrallib.upgrade_ascended_hands` is recommended to use instead.
---@param card Card|CardArea|Moveable The card object to play the level up animation
---@param number number The amount to increase the ascension power factor by per level
---@param level_up number The amount of levels to increase ascended hand level by
---@param message? boolean Wether to display a localized level up message in the animation
function Spectrallib.asc_level_up(card, number, level_up, message)
	Spectrallib.upgrade_ascended_hands{
		from = card,
		increase = number,
		level_up = level_up,
		message = message,
	}
end

---Used to level up ascended hands.
---@param args table|{ increase?: (fun(old_factor: number, level_up: number): number)|number, level_up?: number|boolean, instant?: boolean, from: Card|CardArea|Moveable }
---`increase` controls the factor increase per level, or can be a function that returns the new factor for further customization.<br>
---`level_up` is the amount to increase ascended hand level by.<br>
---`instant` skips the animation if `true`.<br>
---`from` determines the object that should play the level up animation.
function Spectrallib.upgrade_ascended_hands(args)
	args = args or {}
	if type(args.increase) ~= "function" then
		local num = args.increase
		args.increase = function (old_factor, level_up)
			return old_factor + num*level_up
		end
	end

	if type(args.level_up) ~= "number" and not Spectrallib.is_big(args.level_up) then
		args.level_up = 1
	end

	local old_factor = Spectrallib.get_ascension_factor()
	local old_lv = G.GAME.sunlevel

	--Back compat for message parameter
	if args.message and not args.instant then
		SMODS.calculate_effect({
			message = localize("k_level_up_ex"),
		}, args.from)
	end

	G.GAME.ascension_factor = args.increase(to_big(G.GAME.ascension_factor), args.level_up)
	G.GAME.sunlevel = to_big(G.GAME.sunlevel) + args.level_up

	if not Spectrallib.should_skip_animations() and not args.instant then
		local vals_after_level
		if SMODS.displaying_scoring then
			vals_after_level = copy_table(G.GAME.current_round.current_hand)
			local text, disp_text, _, _, _ = G.FUNCS.get_poker_hand_info(G.play.cards)
			vals_after_level.handname = disp_text or ''
			vals_after_level.level = (G.GAME.hands[text] or {}).level or ''
			for name, p in pairs(SMODS.Scoring_Parameters) do
				vals_after_level[name] = p.current
			end
		end

		delay(0.4)
		update_hand_text({ sound = "button", volume = 0.7, pitch = 0.8, delay = 0.3 }, {
			handname = localize("slib_asc_hands"),
			chips = "X"..number_format(old_factor),
			mult = "X"..number_format(old_factor),
			level = number_format(to_big(old_lv)),
		})
		delay(1.0)
		G.E_MANAGER:add_event(Event({
			trigger = "after",
			delay = 0.2,
			func = function()
				play_sound("tarot1")
				ease_colour(G.C.UI_CHIPS, copy_table(G.C.GOLD), 0.1)
				ease_colour(G.C.UI_MULT, copy_table(G.C.GOLD), 0.1)
				Spectrallib.pulse_flame(0.01, Spectrallib.clamp(to_number(G.GAME.sunlevel), 0, 1000)) --numberslop safeguard (flames last very long at a certain point)
				args.from:juice_up(0.8, 0.5)
				G.E_MANAGER:add_event(Event({
					trigger = "after",
					blockable = false,
					blocking = false,
					delay = 1.2,
					func = function()
						ease_colour(G.C.UI_CHIPS, G.C.BLUE, 1)
						ease_colour(G.C.UI_MULT, G.C.RED, 1)
						return true
					end,
				}))
				return true
			end,
		}))
		local new_factor = Spectrallib.get_ascension_factor()
		update_hand_text(
			{ sound = "button", volume = 0.7, pitch = 0.9, delay = 0 },
			{ level = number_format(to_big(G.GAME.sunlevel)), chips = "X"..number_format(new_factor), mult = "X"..number_format(new_factor)  }
		)
		delay(2.6)

		if vals_after_level then
			update_hand_text({sound = 'button', volume = 0.7, pitch = 1.1, delay = 0}, vals_after_level or {mult = 0, chips = 0, handname = '', level = ''})
		else
			Spectrallib.reset_to_none()
		end
	end
end

--#endregion
----------------------

-----------------------------
--#region HAND DEFINITIONS --
-----------------------------

--Ascension numbers for Vanilla hands
---@param x integer
---@return fun(): integer|nil
local function tether_check(x)
    return function()
        return Spectrallib.has_tether() and x or nil
    end
end
local function fingers(type)
	return function () return SMODS.four_fingers(type) end
end
---@type { [string]: integer | fun():(integer|nil) }
Spectrallib.ascension_numbers = {
	["High Card"]       = tether_check(1),
	["Pair"]            = tether_check(2),
	["Three of a Kind"] = tether_check(3),
	["Four of a Kind"]  = tether_check(4),
	["Straight"]        = fingers("straight"),
	["Flush"]           = fingers("flush"),
	["Two Pair"]        = 4,
	["Full House"]      = 5,
	["Five of a Kind"]  = 5,
	["Flush House"]     = 5,
	["Flush Five"]      = 5,
	["Straight Flush"] = function ()
		return math.max(
			SMODS.four_fingers("straight"),
			SMODS.four_fingers("flush")
		)
	end
}

--#endregion
-----------------------------