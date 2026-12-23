-- Forcetrigger results for Vanilla Jokers
-- (You should really be using context.forcetrigger in Joker calculation)

------------
-- MACROS --
------------

local function suit_mult(card, context)
    return { mult = card.ability.extra.s_mult }
end
local function hand_mult(card, context)
    return { mult = card.ability.t_mult }
end
local function hand_chips(card, context)
    return { chips = card.ability.t_chips }
end
local function hand_xmult(card, context)
    return { xmult = card.ability.x_mult }
end
local function simple_return(ret_key, ability_key, extra_key)
    if ability_key == "extra" and extra_key then
        return function(card, context)
            return { [ret_key] = card.ability.extra[extra_key] }
        end
    else
        return function(card, context)
            return { [ret_key] = card.ability[ability_key] }
        end
    end
end
--[[
simple_return("mult", "mult") -> return { mult = card.ability.mult }
simple_return("mult", "extra", "mult") -> return { mult = card.ability.extra.mult }
]]
local function add_consumable(set, key_append)
    local loc_key = 'k_plus_' .. set:lower()
    local colour = set == "Spectral" and G.C.SECONDARY_SET.Spectral or nil
    return function (card, context)
        Spectrallib.event{
            function ()
                SMODS.add_card{
                    set = set,
                    key_append = key_append
                }
                return true
            end,
            trigger = "after",
            delay = 0.4,
        }
        return {
            message = localize(loc_key),
            colour = colour
        }
    end
end

--For vanilla seal spectrals
local function seal_card(card)
    local conv_card = Spectrallib.get_highlighted_cards({
        source = card,
        areas = G.hand,
        min = card.ability.consumeable.min_highlighted,
        max = card.ability.consumeable.max_highlighted,
    })[1]
    if conv_card then
        conv_card:set_seal(card.ability.extra)
    end
end
--For Grim and such
local function random_destroy()
    local target = pseudorandom_element(G.hand.cards, pseudoseed("random_destroy"), { in_pool = function (v, args)
        return not SMODS.is_eternal(v)
    end })
    SMODS.destroy_cards(target)
    return target
end

-----------------
-- DEFINITIONS --
-----------------

---@type { [string]: fun(card: Card, context: table): table|nil }
Spectrallib.vanilla_forcetrigger_results = {
    --#region Page 1
    ["Joker"]            = simple_return("mult", "mult"),
    ["Greedy Joker"]     = suit_mult,
    ["Lusty Joker"]      = suit_mult,
    ["Wrathful Joker"]   = suit_mult,
    ["Gluttonous Joker"] = suit_mult,
    ["Jolly Joker"]      = hand_mult,
    ["Zany Joker"]       = hand_mult,
    ["Mad Joker"]        = hand_mult,
    ["Crazy Joker"]      = hand_mult,
    ["Droll Joker"]      = hand_mult,
    ["Sly Joker"]        = hand_chips,
    ["Wily Joker"]       = hand_chips,
    ["Clever Joker"]     = hand_chips,
    ["Devious Joker"]    = hand_chips,
    ["Crafty Joker"]     = hand_chips,
    --#endregion
    --#region Page 2
    ["Half Joker"]    = simple_return("mult", "extra", "mult"),
    ["Joker Stencil"] = simple_return("xmult", "x_mult"),
    -- ["Four Fingers"]
    -- ["Mime"]
    -- ["Credit Card"]
    ["Ceremonial Dagger"] = function (card, context) --TODO: What do we do with the slicing
        local my_pos = card.rank
        local sliced_card = G.jokers.cards[my_pos + 1]
        if not sliced_card then return end
        if (
            not card.getting_sliced
            and sliced_card
            and not sliced_card.ability.eternal
            and not sliced_card.getting_sliced
        ) then
            sliced_card.getting_sliced = true
            G.GAME.joker_buffer = G.GAME.joker_buffer - 1
            G.E_MANAGER:add_event(Event({
                func = function ()
                    G.GAME.joker_buffer = 0
                    card:juice_up(0.8, 0.8)
                    sliced_card:start_dissolve({ HEX("57ecab") }, nil, 1.6)
                    play_sound("slice1", 0.96 + math.random() * 0.08)
                    return true
                end
            }))
        end
        return { mut = card.ability.mult }
    end,
    ["Banner"]        = simple_return("chips", "extra"),
    ["Mystic Summit"] = simple_return("mult", "extra", "mult"),
    ["Marble Joker"]  = function (card, context)
        G.E_MANAGER:add_event(Event({
            trigger = "after",
            delay = 0.4,
            func = function()
                SMODS.add_card({
                    set = "Base",
                    enhancement = "m_stone",
                    area = G.deck,
                    key_append = 'marb_fr'
                })
                return true
            end,
        }))
    end,
    ["Loyalty Card"] = simple_return("xmult", "extra", "Xmult"),
    ["8 Ball"]       = add_consumable("Tarot", '8ba'),
    ["Misprint"]     = simple_return("mult", "extra", "max"),
    -- ["Dusk"]
    ["Raised Fist"] = function (card, context) --TODO: this needs to be changed
        return { mult = 22 }
    end,
    -- ["Chaos the Clown"]
    --#endregion
    --#region Page 3
    ["Fibonacci"] = simple_return("mult", "extra"),
    ["Steel Joker"] = function (card, context)
        return { xmult = card.ability.extra + 1 }
    end,
    ["Scary Face"]            = simple_return("chips", "extra"),
    ["Abstract Joker"]        = simple_return("mult", "extra"),
    ["Delayed Gratification"] = simple_return("dollars", "extra"),
    -- ["Hack"]
    -- ["Pareidolia"]
    ["Gros Michel"] = function (card, context)
        Spectrallib.event(function ()
            SMODS.destroy_cards(card, {pinch_anim = true})
            return true
        end)
        G.GAME.pool_flags.gros_michel_extinct = true
        return { mult = card.ability.extra.mult }
    end,
    ["Even Steven"] = simple_return("mult", "extra"),
    ["Odd Todd"]    = simple_return("chips", "extra"),
    ["Scholar"] = function (card, context)
        return {
            chips = card.ability.extra.chips,
            mult = card.ability.extra.mult
        }
    end,
    ["Business Card"] = function (card, context)
        return { dollars = 2 }
    end,
    ["Supernova"] = function (card, context)
        local hand = (
            context.other_context
            and context.other_context.scoring_name
            or context.scoring_name
        )
        if hand then
            return { mult = G.GAME.hands[hand].played }
        end
    end,
    ["Ride the Bus"] = simple_return("mult", "mult"),
    ["Space Joker"] = function (card, context)
        local hand = (
            context.other_context
            and context.other_context.scoring_name
            or context.scoring_name
        )
        if hand then
            return { level_up = true, level_up_hand = hand }
        elseif #G.hand.highlighted > 0 then
            local text, disp_text = G.FUNCS.get_poker_hand_info(G.hand.highlighted)
            return { level_up = true, level_up_hand = text }
        end
    end,
    --#endregion
    --#region Page 4
    ["Egg"] = function (card, context) --TODO: should this be removed under the no scaling rule?
        card.ability.extra_value = card.ability.extra_value + card.ability.extra
        card:set_cost()
    end,
    ["Burglar"] = function (card, context)
        Spectrallib.event(function()
            ease_discard(-G.GAME.current_round.discards_left, nil, true)
            ease_hands_played(card.ability.extra)
            return true
        end)
    end,
    ["Blackboard"] = simple_return("xmult", "extra"),
    ["Runner"]     = simple_return("chips", "extra", "chips"),
    ["Ice Cream"]  = simple_return("chips", "extra", "chips"),
    ["DNA"] = function (card, context)
        if context.full_hand then
            local target = pseudorandom_element(context.full_hand, "dna_fr")
            local card_copied = SMODS.copy_card(target, { area = G.hand })
            card_copied.states.visible = nil
            Spectrallib.event(function()
                card_copied:start_materialize()
                return true
            end)
        end
    end,
    -- ["Splash"]
    ["Blue Joker"]     = simple_return("chips", "extra"),
    ["Sixth Sense"]    = add_consumable("Spectral", 'sixth'),
    ["Constellation"]  = simple_return("xmult", "x_mult"),
    -- ["Hiker"]
    ["Faceless Joker"] = simple_return("dollars", "extra", "dollars"),
    ["Green Joker"]    = simple_return("mult", "mult"),
    ["Superposition"]  = add_consumable("Tarot", 'sup'),
    ["To Do List"]     = simple_return("dollars", "extra", "dollars"),
    --#endregion
    --#region Page 5
    ["Cavendish"] = function (card, context)
        Spectrallib.event(function ()
            SMODS.destroy_cards(card, {pinch_anim = true})
            return true
        end)
        return { xmult = card.ability.extra.Xmult }
    end,
    ["Card Sharp"] = simple_return("xmult", "extra", "Xmult"),
    ["Red Card"]   = simple_return("mult", "mult"),
    ["Madness"] = function (card, context)
        local destructable_jokers = {}
        for joker in Spectrallib.iter.areacards(G.jokers) do
            if
                joker ~= card
                and not joker.ability.eternal
                and not joker.getting_sliced
            then
                table.insert(destructable_jokers, joker)
            end
        end
        if #destructable_jokers <= 0 then return end

        local joker_to_destroy = pseudorandom_element(destructable_jokers, pseudoseed("madness"))
        SMODS.destroy_cards(joker_to_destroy, {
            colours = { G.C.RED },
            destroy_func = function (destroyed_card, args)
                destroyed_card:juice_up(0.8, 0.8)
                return destroyed_card:start_dissolve({ G.C.RED }, nil, 1.6)
            end
        })

        return { xmult = card.ability.x_mult }
    end,
    ["Square Joker"] = simple_return("chips", "extra", "chips"),
    ["Seance"]       = add_consumable("Spectral", 'sea'),
    ["Riff-raff"] = function (card, context)
        local empty_slots = G.jokers.config.card_limit - (#G.jokers.cards + G.GAME.joker_buffer)
        local jokers_to_create = math.min(2, empty_slots)
        if jokers_to_create <= 0 then return end
        G.E_MANAGER:add_event(Event({
            trigger = "after",
            delay = 0.4,
            func = function()
                for _ = 1, jokers_to_create do
                    SMODS.add_card({
                        set = "Joker",
                        rarity = 0,
                        key_append = "rif"
                    })
                end
            end,
        }))
    end,
    ["Vampire"]  = simple_return("xmult", "x_mult"),
    -- ["Shortcut"]
    ["Hologram"] = simple_return("xmult", "x_mult"),
    ["Vagabond"] = add_consumable("Tarot", 'vag'),
    ["Baron"]    = simple_return("xmult", "extra"),
    ["Cloud 9"] = function (card, context)
        return { dollars = card.ability.extra*(card.ability.nine_tally or 1) }
    end,
    ["Rocket"]  = simple_return("dollars", "extra", "dollars"),
    ["Obelisk"] = simple_return("xmult", "x_mult"), -- Sobelisk
    --#endregion
    --#region Page 6
    ["Midas Mask"] = function (card, context)
        local cardlist
        if context.scoring_hand then
            cardlist = context.scoring_hand
        elseif G.hand and #G.hand.highlighted > 0 then
            cardlist = G.hand.highlighted
        end

        for select_card in Spectrallib.iter.areacards(cardlist) do
            if select_card:is_face() then
                select_card:set_ability(G.P_CENTERS.m_gold, nil, true)
                G.E_MANAGER:add_event(Event({
                    trigger = "after",
                    delay = 0.4,
                    func = function()
                        select_card:juice_up()
                        return true
                    end,
                }))
            end
        end
    end,
    ["Luchador"] = function (card, context)
        if G.GAME.blind and ((not G.GAME.blind.disabled) and (G.GAME.blind:get_type() == "Boss")) then
            G.GAME.blind:disable()
        end
    end,
    ["Photograph"] = simple_return("xmult", "extra"),
    ["Gift Card"] = function (card, context) --TODO: should this be removed under the no scaling rule?
        for select_card in Spectrallib.iter.areacards{G.jokers, G.consumeables} do
            if select_card.set_cost then
                select_card.ability.extra_value = (select_card.ability.extra_value or 0) + card.ability.extra
                select_card:set_cost()
            end
        end
    end,
    -- ["Turtle Bean"] (This is scaling)
    ["Erosion"] = function (card, context)
        local mult_multiplier = G.GAME.starting_deck_size - #G.playing_cards
        return { mult = math.max(card.ability.extra * mult_multiplier, 0) }
    end,
    ["Reserved Parking"] = simple_return("dollars", "extra", "dollars"),
    ["Mail-In Rebate"]   = simple_return("dollars", "extra"),
    -- ["To the Moon"]
    ["Hallucination"]    = add_consumable("Tarot", 'hal'),
    ["Fortune Teller"] = function (card, context)
        return { mult = G.GAME.consumeable_usage_total.tarot or 1 }
    end,
    -- ["Juggler"]
    ["Drunkard"] = function (card, context) --TODO: Why
        ease_discard(card.ability.d_size)
    end,
    ["Stone Joker"] = function (card, context)
        return { chips = card.ability.extra * card.ability.stone_tally }
    end,
    ["Golden Joker"] = simple_return("dollars", "extra"),
    --#endregion
    --#region Page 7
    ["Lucky Cat"]     = simple_return("xmult", "x_mult"),
    ["Baseball Card"] = simple_return("xmult", "extra"),
    ["Bull"] = function (card, context)
        local current_dollars = G.GAME.dollars + (G.GAME.dollar_buffer or 0)
        local chips_multiplier = math.max(0, current_dollars)
        return { chips = card.ability.extra * chips_multiplier }
    end,
    ["Diet Cola"] = function (card, context)
        Spectrallib.event(function ()
            add_tag(Tag("tag_double"))
            play_sound("generic1", 0.9 + math.random() * 0.1, 0.8)
            play_sound("holo1", 1.2 + math.random() * 0.1, 0.4)
            return true
        end)
    end,
    ["Trading Card"]   = simple_return("dollars", "extra"),
    ["Flash Card"]     = simple_return("mult", "mult"),
    ["Popcorn"]        = simple_return("mult", "mult"),
    ["Spare Trousers"] = simple_return("mult", "mult"),
    ["Ancient Joker"]  = simple_return("xmult", "extra"),
    ["Ramen"]          = simple_return("xmult", "x_mult"),
    ["Walkie Talkie"] = function (card, context)
        return {
            mult = card.ability.extra.mult,
            chips = card.ability.extra.chips
        }
    end,
    -- ["Seltzer"]
    ["Castle"]      = simple_return("chips", "extra", "chips"),
    ["Smiley Face"] = simple_return("mult", "extra"),
    ["Campfire"]    = simple_return("xmult", "x_mult"),
    --#endregion
    --#region Page 8
    ["Golden Ticket"] = simple_return("dollars", "extra"),
    -- ["Mr Bones"]
    ["Acrobat"]       = simple_return("xmult", "extra"),
    -- ["Sock and Buskin"]
    ["Swashbuckler"]  = simple_return("mult", "mult"),
    -- ["Troubadour"]
    ["Certificate"] = function (card, context)
        local _card = SMODS.create_card({
            set = "Base",
            seal = SMODS.poll_seal({
                guaranteed = true,
                type_key = 'certsl'
            }),
            area = G.discard,
            key_append = 'cert_fr'
        })
        Spectrallib.event(function ()
            G.hand:emplace(_card)
            _card:start_materialize()
            G.GAME.blind:debuff_card(_card)
            G.hand:sort()
            return true
        end)
    end,
    -- ["Smeared Joker"]
    ["Throwback"]   = simple_return("xmult", "x_mult"),
    -- ["Hanging Chad"]
    ["Rough Gem"]   = simple_return("dollars", "extra"),
    ["Bloodstone"]  = simple_return("xmult", "extra", "Xmult"),
    ["Arrowhead"]   = simple_return("chips", "extra"),
    ["Onyx Agate"]  = simple_return("mult", "extra"),
    ["Glass Joker"] = simple_return("xmult", "x_mult"),
    --#endregion
    --#region Page 9
    ["Flower Pot"] = simple_return("xmult", "extra"),
    ["Blueprint"] = function (card, context)
        if card.area ~= G.jokers then return end
        local my_pos = card.rank
        local other_joker = G.jokers.cards[my_pos + 1]
        if other_joker then
            local results = Spectrallib.get_forcetrigger_results(other_joker, context)
            if results and results.jokers then
                results.jokers.colour = G.C.BLUE
                results.jokers.card = card
                return results.jokers
            end
        end
    end,
    ["Wee Joker"] = simple_return("chips", "extra", "chips"),
    -- ["Merry Andy"]
    -- ["Oops! All 6s"]
    ["The Idol"]      = simple_return("xmult", "extra"),
    ["Seeing Double"] = simple_return("xmult", "extra"),
    ["Matador"]       = simple_return("dollars", "extra"),
    ["Hit The Road"]  = simple_return("xmult", "x_mult"),
    ["The Duo"]       = hand_xmult,
    ["The Trio"]      = hand_xmult,
    ["The Family"]    = hand_xmult,
    ["The Order"]     = hand_xmult,
    ["The Tribe"]     = hand_xmult,
    --#endregion
    --#region Page 10
    ["Stuntman"] = function (card, context)
        return { chips = card.ability.extra.chip_mod }
    end,
    ["Invisible Joker"] = function (card, context) --TODO: What do we do with this
        if #G.jokers.cards + G.GAME.joker_buffer >= G.jokers.config.card_limit then
            return
        end
        local jokers = {}
        for other_joker in Spectrallib.iter.areacards(G.jokers) do
            if other_joker ~= card then
                table.insert(jokers, other_joker)
            end
        end
        if #jokers <= 0 then return end

        Spectrallib.event(function ()
            local select_card = pseudorandom_element(jokers, pseudoseed("invisible"))
            local copy_card = SMODS.copy_card(select_card, {
                strip_edition = (select_card.edition or {}).key == "e_negative"
            })
            if copy_card.ability.invis_rounds then
                copy_card.ability.invis_rounds = 0
            end
            return true
        end)
    end,
    ["Brainstorm"] = function (card, context)
        local other_joker = G.jokers.cards[1]
        if other_joker then
            local results = Spectrallib.get_forcetrigger_results(other_joker, context)
            if results and results.jokers then
                results.jokers.card = card
                results.jokers.colour = G.C.RED
                return results.jokers
            end
        end
    end,
    ["Satellite"] = function (card, context)
        local planets_used = 0
        for _,consumable in pairs(G.GAME.consumeable_usage) do
            if consumable.set == "Planet" then
                planets_used = planets_used + 1
            end
        end
        if planets_used <= 0 then return end
        return { dollars = card.ability.extra*planets_used }
    end,
    ["Shoot The Moon"] = function (card, context)
        return  { mult = 13 }
    end,
    ["Driver's License"] = simple_return("xmult", "extra"),
    ["Cartomancer"]      = add_consumable("Tarot", 'car'),
    ["Burnt Joker"] = function (card, context)
        local hand = (
            context.other_context
            and context.other_context.scoring_name
            or context.scoring_name
        )
        if hand then
            return { level_up = true, level_up_hand = hand }
        elseif #G.hand.highlighted > 0 then
            local text, disp_text = G.FUNCS.get_poker_hand_info(G.hand.highlighted)
            return { level_up = true, level_up_hand = text }
        end
    end,
    ["Bootstraps"] = function (card, context)
        local current_dollars = G.GAME.dollars + (G.GAME.dollar_buffer or 0)
        local mult_multiplier = math.floor(current_dollars / card.ability.extra.dollars)
        return { mult = card.ability.mult*mult_multiplier }
    end,
    ["Caino"]     = simple_return("xmult", "caino_xmult"),
    ["Triboulet"] = simple_return("xmult", "extra"),
    ["Yorick"]    = simple_return("xmult", "x_mult"),
    ["Chicot"] = function (card, context)
        if G.GAME.blind and G.GAME.blind:get_type() == "Boss" then
            G.GAME.blind:disable()
        end
    end,
    ["Perkeo"] = function (card, context)
        local eligible_consumables = {}
        for other_card in Spectrallib.iter.areacards(G.consumeables) do
            if other_card.ability.consumeable then
                table.insert(eligible_consumables, other_card)
            end
        end
        if #eligible_consumables <= 0 then return end

        Spectrallib.event(function ()
            local select_card = pseudorandom_element(eligible_consumables, pseudoseed("perkeo"))
            local copy_card = SMODS.copy_card(select_card)
            copy_card:set_edition("e_negative", true)
            return true
        end)
    end,
    ["Perkeo (Incantation)"] = function (card, context)
        if G.consumeables.cards[1] then
            G.E_MANAGER:add_event(Event({
                func = function()
                    local total, checked, center = 0, 0, nil
                    for i = 1, #G.consumeables.cards do
                        total = total + (G.consumeables.cards[i]:getQty())
                    end
                    local poll = pseudorandom(pseudoseed("perkeo")) * total
                    for i = 1, #G.consumeables.cards do
                        checked = checked + (G.consumeables.cards[i]:getQty())
                        if checked >= poll then
                            center = G.consumeables.cards[i]
                            break
                        end
                    end
                    local _card = copy_card(center, nil)
                    _card:set_edition({ negative = true }, true)
                    _card:add_to_deck()
                    G.consumeables:emplace(_card)
                    return true
                end,
            }))
        end
    end
    --#endregion
}

---These are generally rewritten to be more like joker calcs
---@type { [string]: fun(card: Card): table|nil }
Spectrallib.vanilla_force_use = {
    ["The Fool"] = function (card)
        if G.GAME.last_tarot_planet == "c_fool" then
            return
        end

        G.GAME.consumeable_buffer = G.GAME.consumeable_buffer + 1
        local card_type = G.P_CENTERS[G.GAME.last_tarot_planet].set
        Spectrallib.event(function()
            SMODS.add_card({
                key = G.GAME.last_tarot_planet,
                set = "Tarot_Planet",
                key_append = "fool",
                area = G.consumeables,
            })
            G.GAME.consumeable_buffer = 0
            return true
        end)
        SMODS.calculate_effect({
            message = localize("k_plus_" .. card_type:lower()),
            colour = Spectrallib.get_text_colour(nil, G.P_CENTERS[G.GAME.last_tarot_planet])
        }, card)
    end,
    ["The High Priestess"] = function (card)
        local planets_to_create = card.ability.consumeable.planets
        if planets_to_create > 0 then
            G.GAME.consumeable_buffer = G.GAME.consumeable_buffer + planets_to_create
            Spectrallib.event(function ()
                for _ = 1, planets_to_create do
                    SMODS.add_card{
                        set = "Planet",
                        key_append = "pri",
                        area = G.consumeables,
                    }
                    G.GAME.consumeable_buffer = 0
                end
                return true
            end)
            SMODS.calculate_effect({
                message = localize("k_plus_planet"), --Inaccurate but riff-raff also says +1 joker
                colour = G.C.SECONDARY_SET.Planet,
            }, card)
        end
    end,
    ["The Emperor"] = function (card)
        local tarots_to_create = card.ability.consumeable.tarots
        if tarots_to_create > 0 then
            G.GAME.consumeable_buffer = G.GAME.consumeable_buffer + tarots_to_create
            Spectrallib.event(function ()
                for _ = 1, tarots_to_create do
                    SMODS.add_card{
                        set = "Tarot",
                        key_append = "emp",
                        area = G.consumeables,
                    }
                    G.GAME.consumeable_buffer = 0
                end
                return true
            end)
            SMODS.calculate_effect({
                message = localize("k_plus_tarot"), --Inaccurate but riff-raff also says +1 joker
                colour = G.C.SECONDARY_SET.Tarot,
            }, card)
        end
    end,
    ["The Hermit"] = function (card)
        local money = math.min(G.GAME.dollars + (G.GAME.dollar_buffer or 0), card.ability.extra)
        G.GAME.dollar_buffer = (G.GAME.dollar_buffer or 0) + money
        SMODS.calculate_effect({
            dollars = money,
            func = function ()
                Spectrallib.event(function ()
                    G.GAME.dollar_buffer = 0; return true
                end)
            end
        }, card)
    end,
    ["The Wheel of Fortune"] = function (card)
        local editionless_cards = {}
        for _, v in ipairs(G.jokers.cards) do
            if not v.edition then editionless_cards[#editionless_cards+1] = v end
        end
        if next(editionless_cards) then
            local edition = poll_edition('wheel_of_fortune', nil, true, true)
            local eligible_card = pseudorandom_element(editionless_cards, pseudoseed("wheel_of_fortune"))
            eligible_card:set_edition(edition)
            check_for_unlock({type = 'have_edition'})
        end
    end,
    ["Strength"] = function (card)
        local cards = Spectrallib.get_highlighted_cards{
            source = card,
            areas = G.hand,
            min = card.ability.consumeable.min_highlighted,
            max = card.ability.consumeable.max_highlighted,
        }
        Spectrallib.flip_then(cards, {
            {func = function (card2, cardlist, i)
                assert(SMODS.modify_rank(card2, 1))
            end, delay = 0.1}
        })
    end,
    ["The Hanged Man"] = function (card)
        local cards = Spectrallib.get_highlighted_cards{
            source = card,
            areas = G.hand,
            min = card.ability.consumeable.min_highlighted,
            max = card.ability.consumeable.max_highlighted,
            use_condition = function (card2)
                return not SMODS.is_eternal(card2)
            end,
        }
        if next(cards) then
            Spectrallib.event(function ()
                local destroyables = {}
                for i = #cards, 1, -1 do
                    destroyables[#destroyables+1] = cards[i]
                end
                SMODS.destroy_cards(destroyables)
                return true
            end)
        end
    end,
    ["Death"] = function (card)
        local cards = Spectrallib.get_highlighted_cards{
            source = card,
            areas = G.hand,
            min = card.ability.consumeable.min_highlighted,
            max = card.ability.consumeable.max_highlighted,
        }
        local rightmost = cards[1]
        for i=1,#cards do
            if cards[i].T.x > rightmost.T.x then
                rightmost = cards[i]
            end
        end
        Spectrallib.flip_then(cards, {
            {func = function (card2, cardlist, i)
                if card2 ~= rightmost and (Spectrallib.death_can_eternal or not SMODS.is_eternal(card2)) then
                    copy_card(rightmost, card2)
                end
            end, delay = 0.1}
        })
    end,
    ["Temperance"] = function (card)
        local money = card.ability.money
        if not money then
            money = 0
            for _, v in ipairs(G.jokers.cards) do
                if v.ability.set == "Joker" then
                    money = money + v.sell_cost
                end
            end
            money = math.min(money, card.ability.extra)
        end
        G.GAME.dollar_buffer = (G.GAME.dollar_buffer or 0) + money
        SMODS.calculate_effect({
            dollars = money,
            func = function ()
                Spectrallib.event(function ()
                    G.GAME.dollar_buffer = 0; return true
                end)
            end
        })
    end,
    ["Judgement"] = function (card)
        if #G.jokers.cards + G.GAME.joker_buffer < G.jokers.config.card_limit then
            G.GAME.joker_buffer = G.GAME.joker_buffer + 1
            Spectrallib.event(function ()
                SMODS.add_card{
                    set = "Joker",
                    key_append = "jud",
                    area = G.jokers,
                }
                G.GAME.joker_buffer = 0
                return true
            end)
            SMODS.calculate_effect({
                message = localize("k_plus_joker"),
            }, card)
        end
    end,
    ["Talisman"] = seal_card,
    ["Deja Vu"] = seal_card,
    ["Trance"] = seal_card,
    ["Medium"] = seal_card,
    ["Familiar"] = function (card)
        local c = random_destroy()
        G.E_MANAGER:add_event(Event({ --Mostly copied from Steamodded take_ownership
            func = function()
                local cards = {}
                for i = 1, card.ability.extra do
                    local faces = {}
                    for _, v in ipairs(SMODS.Rank.obj_buffer) do
                        local r = SMODS.Ranks[v]
                        if r.face then table.insert(faces, r) end
                    end
                    local _rank, _suit =
                        pseudorandom_element(faces, pseudoseed('familiar_create')).card_key,
                        pseudorandom_element(SMODS.Suits, pseudoseed('familiar_create')).card_key
                    local cen_pool = {}
                    for k, v in pairs(G.P_CENTER_POOLS["Enhanced"]) do
                        if not v.overrides_base_rank then
                            cen_pool[#cen_pool + 1] = v
                        end
                    end
                    cards[i] = create_playing_card({
                        front = G.P_CARDS[_suit .. '_' .. _rank],
                        center = pseudorandom_element(cen_pool, pseudoseed('spe_card'))
                    }, G.hand, nil, i ~= 1, { G.C.SECONDARY_SET.Spectral })
                end
                playing_card_joker_effects(cards)
                return true
            end
        }))
        SMODS.calculate_context({ remove_playing_cards = true, removed = { c } })
    end,
    ["Grim"] = function (card)
        local c = random_destroy()
        G.E_MANAGER:add_event(Event({ --Mostly copied from Steamodded take_ownership
            func = function()
                local cards = {}
                for i = 1, card.ability.extra do
                    local _suit, _rank =
                        pseudorandom_element(SMODS.Suits, pseudoseed('grim_create')).card_key, 'A'
                    local cen_pool = {}
                    for k, v in pairs(G.P_CENTER_POOLS["Enhanced"]) do
                        if not v.overrides_base_rank then
                            cen_pool[#cen_pool + 1] = v
                        end
                    end
                    cards[i] = create_playing_card({
                        front = G.P_CARDS[_suit .. '_' .. _rank],
                        center = pseudorandom_element(cen_pool, pseudoseed('spe_card'))
                    }, G.hand, nil, i ~= 1, { G.C.SECONDARY_SET.Spectral })
                end
                playing_card_joker_effects(cards)
                return true
            end
        }))
        SMODS.calculate_context({ remove_playing_cards = true, removed = {c} })
    end,
    ["Incantation"] = function (card)
        local c = random_destroy()
        G.E_MANAGER:add_event(Event({ --Mostly copied from Steamodded take_ownership
            func = function()
                local cards = {}
                for i = 1, card.ability.extra do
                    local numbers = {}
                    for _, v in ipairs(SMODS.Rank.obj_buffer) do
                        local r = SMODS.Ranks[v]
                        if v ~= 'Ace' and not r.face then table.insert(numbers, r) end
                    end
                    local _rank, _suit =
                        pseudorandom_element(numbers, pseudoseed('incantation_create')).card_key,
                        pseudorandom_element(SMODS.Suits, pseudoseed('incantation_create')).card_key
                    local cen_pool = {}
                    for k, v in pairs(G.P_CENTER_POOLS["Enhanced"]) do
                        if not v.overrides_base_rank then
                            cen_pool[#cen_pool + 1] = v
                        end
                    end
                    cards[i] = create_playing_card({
                        front = G.P_CARDS[_suit .. '_' .. _rank],
                        center = pseudorandom_element(cen_pool, pseudoseed('spe_card'))
                    }, G.hand, nil, i ~= 1, { G.C.SECONDARY_SET.Spectral })
                end
                playing_card_joker_effects(cards)
                return true
            end
        }))
        SMODS.calculate_context({ remove_playing_cards = true, removed = {c} })
    end,
    ["Aura"] = function (card)
        local target = Spectrallib.get_highlighted_cards({
            source = card,
            areas = G.hand,
            min = 1, max = 1,
            use_condition = function (card2)
                return not card2.edition
            end
        })[1]
        if target then
            local edition = poll_edition('aura', nil, true, true)
            target:set_edition(edition)
        end
    end,
    ["Wraith"] = function (card)
        if #G.jokers.cards + G.GAME.joker_buffer < G.jokers.config.card_limit then
            G.GAME.joker_buffer = G.GAME.joker_buffer + 1
            Spectrallib.event(function ()
                SMODS.add_card{
                    set = "Joker",
                    key_append = "wra",
                    area = G.jokers,
                    rarity = "Rare",
                }
                G.GAME.joker_buffer = 0
                return true
            end)

            local money = G.GAME.dollars + (G.GAME.dollar_buffer or 0)
            G.GAME.dollar_buffer = (G.GAME.dollar_buffer or 0) - money
            SMODS.calculate_effect({
                dollars = -money,
                message = localize("k_plus_joker"),
                colour = G.C.RARITY[3],
                func = function ()
                    Spectrallib.event(function ()
                        G.GAME.dollar_buffer = 0; return true
                    end)
                end
            }, card)
        end
    end,
    ["Sigil"] = function (card)
        local _suit = pseudorandom_element(SMODS.Suits, pseudoseed('sigil'))
        Spectrallib.flip_then(G.hand.cards, {
            {func = function (card2, cardlist, i)
                assert(SMODS.change_base(card2, _suit.key))
            end, delay = 0, }
        })
    end,
    ["Ouija"] = function (card)
        local _rank = pseudorandom_element(SMODS.Ranks, pseudoseed('ouija'))
        Spectrallib.flip_then(G.hand.cards, {
            {func = function (card2, cardlist, i)
                assert(SMODS.change_base(card2, nil, _rank.key))
            end}
        })
        SMODS.calculate_effect({
            message = localize{ type = "variable", key = "a_handsize_minus", vars = {1} },
            func = function ()
                Spectrallib.event(function ()
                    G.hand:change_size(-1)
                end)
            end
        }, card)
    end,
    ["Ectoplasm"] = function (card)
        local editionless_cards = {}
        for _, v in ipairs(G.jokers.cards) do
            if not v.edition then editionless_cards[#editionless_cards+1] = v end
        end
        if next(editionless_cards) then
            local eligible_card = pseudorandom_element(editionless_cards, pseudoseed("ectoplasm"))
            eligible_card:set_edition("e_negative")
            check_for_unlock({type = 'have_edition'})
            G.GAME.ecto_minus = G.GAME.ecto_minus or 1
            local penalty = G.GAME.ecto_minus
            G.GAME.ecto_minus = G.GAME.ecto_minus + 1
            SMODS.calculate_effect({
                message = localize{ type = "variable", key = "a_handsize_minus", vars = {penalty} },
                func = function ()
                    Spectrallib.event(function ()
                        G.hand:change_size(-penalty)
                    end)
                end
            }, card)
        end
    end,
    ["Immolate"] = function (card)
        local temp_hand = {}
        for k, v in ipairs(G.hand.cards) do
            if not SMODS.is_eternal(v) then
                temp_hand[#temp_hand + 1] = v
            end
        end
        table.sort(temp_hand, function(a, b) return not a.playing_card or not b.playing_card or a.playing_card < b.playing_card end)
        pseudoshuffle(temp_hand, pseudoseed('immolate'))

        local targets = {}
        for i = 1, card.ability.extra.destroy do targets[#targets + 1] = temp_hand[i] end
        Spectrallib.event(function()
            local destroyables = {}
            for i = #targets, 1, -1 do
                destroyables[#destroyables + 1] = targets[i]
            end
            SMODS.destroy_cards(destroyables, { immediate = true })
            return true
        end)
        G.GAME.dollar_buffer = (G.GAME.dollar_buffer or 0) + card.ability.extra.dollars
        SMODS.calculate_effect({
            dollars = card.ability.extra.dollars,
            func = function ()
                Spectrallib.event(function ()
                    G.GAME.dollar_buffer = 0; return true
                end)
            end
        })
    end,
    ["Ankh"] = function (card)
        local deletable_jokers = {}
        for _, v in pairs(G.jokers.cards) do
            if not SMODS.is_eternal(v, card) then deletable_jokers[#deletable_jokers + 1] = v end
        end
        if #G.jokers.cards - #deletable_jokers > G.jokers.config.card_limit then --idk im just assuming all jokers in da buffer wont be eternal
            return
        end
        local chosen_joker = pseudorandom_element(G.jokers.cards, pseudoseed('ankh_choice'))

        local destroyables = {}
        for _, v in pairs(deletable_jokers) do
            if not SMODS.is_eternal(v) and v ~= chosen_joker then
                destroyables[#destroyables + 1] = v
                v.getting_sliced = true
            end
        end
        SMODS.destroy_cards(destroyables)

        Spectrallib.event(function()
            local card2 = SMODS.copy_card(chosen_joker,
            { strip_edition = chosen_joker.edition and chosen_joker.edition.negative })
            card2:start_materialize()
            return true
        end)
        SMODS.calculate_effect({
            message = localize("k_plus_joker"),
        }, card)
    end,
    ["Hex"] = function (card)
        local editionless_cards = {}
        for _, v in ipairs(G.jokers.cards) do
            if not v.edition then editionless_cards[#editionless_cards+1] = v end
        end
        if next(editionless_cards) then
            local eligible_card = pseudorandom_element(editionless_cards, pseudoseed("hex"))
            eligible_card:set_edition("e_polychrome")
            check_for_unlock({type = 'have_edition'})
            local destroyables = {}
            for _, c in ipairs(G.jokers.cards) do
                if not SMODS.is_eternal(c, card) and c ~= eligible_card then
                    destroyables[#destroyables+1] = c
                    c.getting_sliced = true
                end
            end
            SMODS.destroy_cards(destroyables)
        end
    end,
    ["Cryptid"] = function (card)
        local target = Spectrallib.get_highlighted_cards({
            areas = G.hand,
            source = card,
            min = 1, max = 1,
        })[1]
        if not target then return end

        Spectrallib.event(function ()
            local _first_dissolve = nil
            local new_cards = {}
            for i = 1, card.ability.extra do
                local _card = SMODS.copy_card(target, { area = G.hand })
                _card:start_materialize(nil, _first_dissolve)
                _first_dissolve = true
                new_cards[#new_cards + 1] = _card
            end
            playing_card_joker_effects(new_cards)
            return true
        end)
    end,
    ["The Soul"] = function (card)
        if #G.jokers.cards + G.GAME.joker_buffer < G.jokers.config.card_limit then
            G.GAME.joker_buffer = G.GAME.joker_buffer + 1
            Spectrallib.event(function ()
                SMODS.add_card{
                    set = "Joker",
                    key_append = "sou",
                    area = G.jokers,
                    legendary = true,
                }
                check_for_unlock{type = 'spawn_legendary'}
                G.GAME.joker_buffer = 0
                return true
            end)
            SMODS.calculate_effect({
                message = localize("k_plus_joker"),
                colour = G.C.RARITY[4],
            }, card)
        end
    end,
    ["Black Hole"] = function (card)
        SMODS.calculate_effect({
            message = localize("k_level_up_ex"),
            colour = G.C.RARITY[4],
            func = function ()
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

                update_hand_text({ sound = 'button', volume = 0.7, pitch = 0.8, delay = 0.3 },
                    { handname = localize('k_all_hands'), chips = '...', mult = '...', level = '' })
                G.E_MANAGER:add_event(Event({
                    trigger = 'after',
                    delay = 0.2,
                    func = function()
                        play_sound('tarot1')
                        card:juice_up(0.8, 0.5)
                        G.TAROT_INTERRUPT_PULSE = true
                        return true
                    end
                }))
                update_hand_text({ delay = 0 }, { mult = '+', StatusText = true })
                G.E_MANAGER:add_event(Event({
                    trigger = 'after',
                    delay = 0.9,
                    func = function()
                        play_sound('tarot1')
                        card:juice_up(0.8, 0.5)
                        return true
                    end
                }))
                update_hand_text({ delay = 0 }, { chips = '+', StatusText = true })
                G.E_MANAGER:add_event(Event({
                    trigger = 'after',
                    delay = 0.9,
                    func = function()
                        play_sound('tarot1')
                        card:juice_up(0.8, 0.5)
                        G.TAROT_INTERRUPT_PULSE = nil
                        return true
                    end
                }))
                update_hand_text({ sound = 'button', volume = 0.7, pitch = 0.9, delay = 0 }, { level = '+1' })
                delay(1.3)
                SMODS.upgrade_poker_hands{
                    from = card,
                    instant = true,
                }
                if not vals_after_level then
                    Spectrallib.reset_to_none({ sound = 'button', volume = 0.7, pitch = 1.1, delay = 0 })
                else
                    update_hand_text({sound = 'button', volume = 0.7, pitch = 1.1, delay = 0}, vals_after_level)
                end
            end
        })
    end
}