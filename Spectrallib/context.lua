
local use_ref = Card.use_consumeable

local bulk_use_ref
if Overflow then
    bulk_use_ref = Overflow.bulk_use
    function Overflow.bulk_use(card, area, amount)
        bulk_use_ref(card, area, amount)
        local effects = {}
        SMODS.calculate_context({
            retrigger_consumable = true,
            consumeable = card,
            bulk_use = true,
            bulk_use_amount = amount,
            area = area,
        }, effects)
        local retrig_total = 0 --this is for future use in potentially bulk using for high retrigger amounts
        local retrig_effects = {}
        for i = 1, #effects do
            for _, eff in pairs(effects[i]) do
                while eff do
                    if eff.repetitions then
                        retrig_effects[#retrig_effects + 1] = eff
                        retrig_total = retrig_total + math.floor(math.max(0, eff.repetitions))
                    else
                        sendWarnMessage("Found effect table during repetition check with no assigned repetitions", "Spectrallib")
                    end
                    eff = eff.extra
                end
            end
        end
        --two loops for reason mentioned above
        for _, eff in ipairs(retrig_effects) do
            if bulk_use_ref and eff.bulk_use_threshold and (eff.repetitions or 0) >= eff.bulk_use_threshold and Overflow.can_bulk_use(card) then
                if not eff.no_message then card_eval_status_text(eff.message_card or eff.card or card, "extra", nil, nil, nil, { message = eff.bulk_use_message or eff.message or localize("k_again_ex"), colour = eff.colour or G.C.FILTER }) end
                bulk_use_ref(card, area, eff.repetitions)
            else
                for _ = 1, math.floor(eff.repetitions or 0) do
                    if not card:can_use_consumeable(true, true) then return end --if the consumable can no longer be used, abort
                    if not eff.no_message then card_eval_status_text(eff.message_card or eff.card or card, "extra", nil, nil, nil, { message = eff.message or localize("k_again_ex"), colour = eff.colour or G.C.FILTER }) end
                    use_ref(card, area)
                end
            end
        end
    end
end

function Card:use_consumeable(area, copier)
    use_ref(self, area, copier)
    local effects = {}
    SMODS.calculate_context({
        retrigger_consumable = true,
        consumeable = self,
        area = area,
    }, effects)
    local retrig_total = 0 --this is for future use in potentially bulk using for high retrigger amounts
    local retrig_effects = {}
    for i = 1, #effects do
        for _, eff in pairs(effects[i]) do
            while eff do
                if eff.repetitions then
                    retrig_effects[#retrig_effects + 1] = eff
                    retrig_total = retrig_total + math.floor(math.max(0, eff.repetitions))
                else
                    sendWarnMessage("Found effect table during repetition check with no assigned repetitions", "Spectrallib")
                end
                eff = eff.extra
            end
        end
    end
    --two loops for reason mentioned above
    for _, eff in ipairs(retrig_effects) do
        if bulk_use_ref and eff.bulk_use_threshold and (eff.repetitions or 0) >= eff.bulk_use_threshold and Overflow.can_bulk_use(self) then
            if not eff.no_message then card_eval_status_text(eff.message_card or eff.card or self, "extra", nil, nil, nil, { message = eff.bulk_use_message or eff.message or localize("k_again_ex"), colour = eff.colour or G.C.FILTER }) end
            bulk_use_ref(self, area, eff.repetitions)
        else
            for _ = 1, math.floor(eff.repetitions or 0) do
                if not self:can_use_consumeable(true, true) then return end --if the consumable can no longer be used, abort
                if not eff.no_message then card_eval_status_text(eff.message_card or eff.card or self, "extra", nil, nil, nil, { message = eff.message or localize("k_again_ex"), colour = eff.colour or G.C.FILTER }) end
                use_ref(self, area)
            end
        end
    end
end

--Dont let blind `Card`s calculate as jokers
local calc_joker_ref = Card.calculate_joker
function Card:calculate_joker(context)
    if G.P_BLINDS[self.config.center_key] then
        return
    else
        return calc_joker_ref(self, context)
    end
end