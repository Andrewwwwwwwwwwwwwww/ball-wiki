-- lune run tools/export [version] [game folder]
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")

local GAME = process.args[2] or "../../knights"
local function shared(name)
	return require(GAME .. "/src/shared/" .. name)
end
local Balls, Boosts, Chest, Classes = shared("Balls"), shared("Boosts"), shared("Chest"), shared("Classes")
local Duels, Dungeons, Fans, Gems = shared("Duels"), shared("Dungeons"), shared("Fans"), shared("Gems")
local Guilds, Items, Journey, Launch = shared("Guilds"), shared("Items"), shared("Journey"), shared("Launch")
local Paid, Research, Session, Shop = shared("Paid"), shared("Research"), shared("Session"), shared("Shop")
local Skins, Stages, Stats, Traits = shared("Skins"), shared("Stages"), shared("Stats"), shared("Traits")
local Vip, Wars, Wings = shared("Vip"), shared("Wars"), shared("Wings")
local Colossus, Errands, Forge, Gifts = shared("Colossus"), shared("Errands"), shared("Forge"), shared("Gifts")
local Race, Relics, SkinArt, Sprites = shared("Race"), shared("Relics"), shared("SkinArt"), shared("Sprites")

local function name(at)
	return at[1] .. "-" .. at[2]
end
local function round(value, digits)
	local step = 10 ^ (digits or 0)
	return math.floor(value * step + 0.5) / step
end
local function gives(reward)
	local out = {}
	for kind, amount in reward do
		if type(amount) == "number" and amount > 0 then
			out[kind] = amount
		end
	end
	return out
end
local function fresh(changes)
	local data = {}
	for key, value in Session.Template do
		data[key] = if type(value) == "table" then table.clone(value) else value
	end
	for key, value in changes or {} do
		data[key] = value
	end
	return data
end

-- weapons lie down in a fight and stand up on cards
local function icon(sprite)
	return if Sprites.Art["Icon" .. sprite] then "Icon" .. sprite else sprite
end

local out = { version = process.args[1] or shared("Version") }

-- the road
out.worlds = {}
for index, world in Stages.Worlds do
	local boss, middle = Stages.Bosses[index], Stages.Middle[index]
	local last = Stages.index(index, world.stages)
	local half = Stages.index(index, Stages.MiddleAt)
	table.insert(out.worlds, {
		name = world.name,
		stages = world.stages,
		twist = Stages.Twists[index] or "",
		rarity = math.min(index, Items.Drawn),
		first = gives(Stages.reward(Stages.index(index, 1))),
		again = { keys = Stages.againKeys(Stages.index(index, 1)) },
		boss = {
			name = boss.name,
			art = boss.art,
			at = name({ index, world.stages }),
			hp = Stages.wave(last, Stages.Waves)[1].hp,
			gives = gives(Stages.reward(last)),
		},
		middle = if middle
			then {
				name = middle.name,
				art = middle.art,
				at = name({ index, Stages.MiddleAt }),
				hp = Stages.wave(half, Stages.Waves)[1].hp,
				gives = gives(Stages.reward(half)),
			}
			else nil,
	})
end
out.road = {
	waves = Stages.Waves,
	stages = Stages.count(),
	keys = Stages.reward(2).keys,
	checkpoint = Stages.Checkpoint,
	middle = Stages.MiddleAt,
	endlessAt = name(Stages.Endless.stage),
	endlessBoss = Stages.Endless.boss,
	endless = gives(Stages.roadReward(1)),
	endlessBossPays = gives(Stages.roadReward(Stages.Endless.boss)),
	firstCoins = Stages.reward(1).coins,
	lastCoins = Stages.reward(Stages.index(6, 1) - 1).coins,
}
out.crowns = {}
for crown, harder in Stages.Crown.harder do
	table.insert(out.crowns, {
		art = ({ "CrownOne", "CrownTwo", "CrownThree" })[crown],
		bonus = round(Stages.Crown.bonus * crown * 100),
		chest = Chest.top(crown),
		rarity = Items.Drawn + crown,
		harder = harder,
	})
end

-- what opens when
local opens = {
	{ Stages.UpgradeUnlock, "Chest upgrades" },
	{ Stages.ButtonsUnlock, "The button for offline rewards" },
	{ Stages.AutoUnlock, "Auto Chest" },
	{ Shop.ChestStage, "Smith's Chest" },
}
local function open(at, what)
	table.insert(opens, { Stages.index(at[1], at[2]), what })
end
open(Stages.Tabs.Shop, "The Shop")
open(Stages.Tabs.Dungeons, "Dungeons")
open(Stages.Tabs.PvP, "PvP")
open(Stages.Tabs.Class, "Classes")
open(Stages.Tabs.Upgrades, "Fans, and the Upgrades tab")
open(Stages.Tabs.Guild, "Guilds")
open(Gems.Stage, "Gem Stones")
open(Research.Stage, "Research")
open(Wings.Stage, "Wings")
open(Traits.Stage, "Fan traits")
open(Items.Bag[1], "The bag")
open(Items.Bag[2], "A second place in the bag")
open(Gifts.Stage, "Gifts for playing")
open(Errands.Stage, "Errands")
open(Stages.Endless.stage, "The Endless Race")
open(Forge.Stage, "The Forge")
open(Relics.Stage, "The Boss Rush")
for _, id in Dungeons.Order do
	local dungeon = Dungeons.List[id]
	open(dungeon.stage, "Dungeon: " .. dungeon.name)
end
for seat, at in Fans.Seats do
	if seat > 1 then
		open(at, "Fan seat " .. seat)
	end
end
for slot, at in Gems.Slots do
	if slot > 1 then
		open(at, "Gem slot " .. slot)
	end
end
for count, world in Stages.KeyWorlds do
	if count > 1 and Stages.Worlds[world] then
		open({ world, 1 }, count .. " keys per open")
	end
end
table.sort(opens, function(a, b)
	return if a[1] == b[1] then a[2] < b[2] else a[1] < b[1]
end)
out.opens = {}
for _, each in opens do
	local world, stage = Stages.at(each[1])
	table.insert(out.opens, { at = world .. "-" .. stage, what = each[2], index = each[1] })
end

-- gear
out.rarities = {}
for index, rarity in Items.Rarities do
	local function price(level)
		return Items.sellPrice({ slot = "Ring", rarity = index, kind = 1, level = level })
	end
	out.rarities[index] = {
		name = rarity.name,
		times = rarity.multiplier,
		sell = price(1),
		sellTop = price(Items.MaxLevel),
		exp = Session.SaleExp[index],
	}
end
out.gear = {}
for _, slot in Items.Slots do
	local rows = {}
	for rarity in Items.Rarities do
		if rarity > Items.Drawn then
			break
		end
		local kinds = if slot == "Weapon" then #Items.Weapons[rarity] else 1
		for kind = 1, kinds do
			local item = { slot = slot, rarity = rarity, kind = kind, level = 1 }
			local top = { slot = slot, rarity = rarity, kind = kind, level = Items.MaxLevel }
			table.insert(rows, {
				name = Items.name(item),
				art = icon(Items.sprite(item)),
				rarity = rarity,
				ranged = slot == "Weapon" and Items.weapon(item).ranged,
				value = round(Items.value(item), 1),
				top = round(Items.value(top)),
			})
		end
	end
	table.insert(out.gear, { slot = slot, damage = Items.givesDamage(slot), items = rows })
end
local bottom, top = Items.levelRange(0)
local low = Items.levelRange(1000)
out.levels = { most = Items.MaxLevel, firstLow = bottom, firstTop = top, spread = Items.MaxLevel - low }
out.crownless = Items.Drawn
out.base = { damage = Stats.BaseDamage, health = Stats.BaseHealth }

-- chest
out.chest = {}
out.chestTop = Chest.top(0)
for level, each in Chest.Levels do
	out.chest[level] = { cost = each.cost, minutes = each.minutes, odds = each.odds }
end
out.auto = { most = Stages.MostKeys, worlds = Stages.KeyWorlds }
out.skip = { hour = Chest.skipCost(3600), minute = Chest.skipCost(60) }

-- classes
out.classes = {}
for _, id in Classes.Order do
	local class = Classes.List[id]
	local skills, passives = {}, {}
	for _, skill in class.skills do
		-- what the skill deals, as a share of your damage
		local function part(share)
			local whole = if skill.id == "Holy" or skill.id == "Vanish" then 1 + share else share
			return round(whole * 100) .. "%"
		end
		local function says(value)
			return value
		end
		local said = {
			passives = 0,
			hit = function(share)
				return part(share) .. " of your"
			end,
			normal = "100%",
			mark = says,
		}
		local listed = { passives = 0, hit = part, normal = "100%", mark = says }
		local rows = {}
		for _, line in skill.lines do
			table.insert(rows, {
				name = line[1],
				unit = if line[3] == "hit" then "" else line[3],
				values = Classes.row(skill, line, listed),
			})
		end
		table.insert(skills, {
			name = skill.name,
			icon = skill.icon,
			level = skill.level,
			rest = skill.cooldown,
			needs = skill.needs or "",
			first = Classes.words(skill, 1, said),
			last = Classes.words(skill, Classes.SkillLevels, said),
			top = skill.top,
			rows = rows,
		})
	end
	for index, passive in class.passives do
		table.insert(passives, { level = Classes.PassiveLevels[index], words = passive.words, icon = passive.icon })
	end
	table.insert(out.classes, {
		name = class.name,
		art = icon(class.weapon),
		sprite = "Class" .. id,
		damage = class.damage,
		health = class.health,
		needs = Classes.needs(id) or "",
		skills = skills,
		passives = passives,
	})
end
out.classLevels = { most = Classes.MaxLevel, top = Classes.top(math.huge), world = Classes.WorldLevels, books = Classes.Books, welcome = Classes.WelcomeBooks, stage = Session.StageExp, reset = Classes.ResetCost, costs = {} }
for _, level in { 1, 10, 20, 30, 40, 50, 60, 75, 90, 99, 109, 119, 129, 139, 149 } do
	table.insert(out.classLevels.costs, { level = level, cost = Classes.cost(level), spent = Classes.spent(level) })
end

-- fans and traits
out.fans = {}
for _, fan in Fans.List do
	table.insert(out.fans, {
		name = fan.name,
		art = "Fan" .. fan.id,
		rarity = fan.rarity,
		damage = fan.damage,
		health = fan.health,
		perk = Fans.PerkNames[fan.perk],
		amount = round(fan.amount * 100, 2),
	})
end
local function odds(levels, of)
	local rows = {}
	for _, level in levels do
		local row = {}
		for index, chance in of(level) do
			row[index] = round(chance, 2)
		end
		table.insert(rows, { level = level, odds = row })
	end
	return rows
end
out.fanDraws = {
	cost = Fans.DrawCost,
	amounts = Fans.Amounts,
	welcome = Fans.Welcome,
	most = Fans.MaxLevel,
	mostDraw = Fans.MaxDrawLevel,
	every = Fans.BonusEvery,
	bonus = round(Fans.Bonus * 100, 2),
	seats = { name(Fans.Seats[1]), name(Fans.Seats[2]), name(Fans.Seats[3]) },
	odds = odds({ 1, 5, 10, 15, 20, 25, 30 }, Fans.odds),
}
out.traits = { stage = name(Traits.Stage), welcome = Traits.Welcome, costs = Traits.Costs, kinds = {}, levels = {} }
for _, kind in Traits.Kinds do
	local ranges = {}
	for rarity in Traits.Odds[1] do
		local from, to = Traits.range(kind.id, rarity)
		ranges[rarity] = { round(from * 100, 2), round(to * 100, 2) }
	end
	table.insert(out.traits.kinds, { name = kind.name, ranges = ranges })
end
for level, slots in Traits.Slots do
	table.insert(out.traits.levels, {
		level = level,
		slots = slots,
		odds = Traits.Odds[level],
		cost = Traits.Levels[level] or 0,
	})
end

-- gem stones
out.gems = {
	stage = name(Gems.Stage),
	cost = Gems.DrawCost,
	amounts = Gems.Amounts,
	welcome = Gems.Welcome,
	slots = {},
	rocks = Gems.Rocks,
	minutes = Gems.CrackMinutes,
	first = Gems.FirstMinutes,
	most = Gems.MaxLevel,
	bag = Gems.BagSize,
	skip = Gems.SkipMinutes,
	mostStone = Gems.MaxStoneLevel,
	kinds = {},
	perks = {},
	odds = odds({ 1, 5, 12, 21, 30, 41, 50, 60 }, Gems.odds),
}
for _, at in Gems.Slots do
	table.insert(out.gems.slots, name(at))
end
for _, kind in Gems.List do
	table.insert(out.gems.kinds, {
		name = kind.name,
		art = "gem-" .. kind.id,
		rarity = kind.rarity,
		damage = kind.damage,
		health = kind.health,
		shape = kind.shape,
		swap = kind.swap,
	})
end
for index, perk in Gems.Perks do
	-- lowest and highest roll
	local ranges = {}
	for rarity = 1, 4 do
		local found = {}
		for side, luck in { 0, 0.9999999 } do
			local throws = { 0, (index - 0.5) / #Gems.Perks, luck }
			local at = 0
			local gem = Gems.roll(function()
				at += 1
				return throws[at]
			end, rarity, 1)
			assert(gem.perk == perk)
			found[side] = round(gem.amount * 100, 2)
		end
		ranges[rarity] = found
	end
	table.insert(out.gems.perks, { name = Gems.PerkNames[perk], ranges = ranges })
end

-- wings
out.wings = {
	stage = name(Wings.Stage),
	cost = Wings.DrawCost,
	amounts = Wings.Amounts,
	welcome = Wings.Welcome,
	most = Wings.MaxLevel,
	mostDraw = Wings.MaxDrawLevel,
	growth = round(Wings.Growth * 100),
	kinds = {},
	odds = odds({ 1, 3, 5, 8, 10, 15, 20 }, Wings.odds),
	copies = {},
}
for _, wing in Wings.List do
	table.insert(out.wings.kinds, {
		name = wing.name,
		art = "Wing" .. wing.id,
		rarity = wing.rarity,
		damage = wing.damage,
		health = wing.health,
	})
end
for _, level in { 1, 2, 5, 10, 20, 50 } do
	table.insert(out.wings.copies, { level = level, copies = Wings.copies(level) })
end

-- research
out.research = { stage = name(Research.Stage), welcome = Research.Welcome, tiers = Research.Tiers, levels = Research.Levels, skip = Gems.SkipMinutes, trees = {}, costs = {} }
for _, tree in Research.Order do
	local list, seen = {}, {}
	for _, node in Research.nodes(tree) do
		if not seen[node.id] then
			seen[node.id] = true
			local info = Research.Info[node.id]
			local most = Research.most(node)
			table.insert(list, {
				name = info.name,
				icon = info.icon,
				one = Research.words(node, 1),
				tier = Research.words(node, most),
				all = Research.words(node, most * Research.Tiers),
				levels = most,
			})
		end
	end
	table.insert(out.research.trees, { name = tree, list = list })
end
do
	local data = fresh()
	for tier = 1, Research.Tiers do
		local row = { tier = Research.Numerals[tier], steps = {} }
		for level = 0, Research.Levels - 1 do
			local node = Research.get("Combat" .. tier .. ".Weapon")
			data.research = { [node.key] = level }
			table.insert(row.steps, { potions = Research.cost(data, node), minutes = round(Research.minutes(data, node)) })
		end
		table.insert(out.research.costs, row)
	end
end

-- dungeons
out.dungeons = { tickets = Dungeons.Tickets, chest = round(Dungeons.ChestChance * 100), most = Dungeons.MaxLevel, list = {} }
for _, id in Dungeons.Order do
	local dungeon = Dungeons.List[id]
	local rewards, powers = {}, {}
	for _, level in { 1, 5, 10, 20, 30 } do
		table.insert(rewards, { level = level, gives = gives(dungeon.reward(level)), power = Dungeons.power(id, level) })
	end
	table.insert(out.dungeons.list, {
		name = dungeon.name,
		id = id,
		at = name(dungeon.stage),
		waves = #dungeon.waves,
		levels = rewards,
		coins = Shop.CoinTickets[id] ~= nil,
		vip = Vip.Tickets[id] or 0,
	})
end

-- PvP
out.duels = {
	players = Duels.Players,
	seconds = Duels.Seconds,
	tickets = Duels.Tickets,
	ticketGems = Duels.TicketCost,
	points = Duels.Points,
	promotion = Duels.Promotion,
	leagues = {},
	prizes = {},
}
for index, league in Duels.Leagues do
	table.insert(out.duels.leagues, {
		name = league.name,
		color = league.color,
		times = league.more,
		win = Duels.exp(index, true),
		loss = Duels.exp(index, false),
	})
end
local from = 1
for _, prize in Duels.Prizes do
	table.insert(out.duels.prizes, { from = from, to = prize.to, gives = gives(Duels.prize(1, prize.to, true)) })
	from = prize.to + 1
end

-- guilds
out.guilds = {
	stage = name(Stages.Tabs.Guild),
	places = Guilds.Places,
	cost = Guilds.Cost,
	gift = { exp = Guilds.GiftExp, coins = Guilds.GiftCoins, gems = Guilds.GiftGems, scrolls = Guilds.GiftScrolls, most = Guilds.MostGiven },
	boss = {
		seconds = Colossus.Seconds,
		coins = Guilds.FightCoins,
		exp = Guilds.FightExp,
		layers = Colossus.Layers,
		points = Colossus.Points,
		harder = round((Colossus.Harder - 1) * 100),
	},
	levels = {},
	loot = Guilds.Loot,
	wares = {},
	away = Guilds.LeaderAway // 86400,
	quiet = Guilds.Quiet // 86400,
}
for level, buff in Guilds.Buffs do
	table.insert(out.guilds.levels, { level = level, buff = buff.words, cost = Guilds.Levels[level] or 0 })
end
for _, ware in Guilds.Wares do
	table.insert(out.guilds.wares, { name = ware.name, icon = ware.icon, level = ware.level, cost = ware.cost, forge = ware.forge == true })
end
out.wars = { players = Wars.Players, attacks = Wars.Attacks, star = Wars.StarCoins, loot = Wars.Loot }

-- the Endless Race
out.race = {
	keep = round(Race.Keep * 100),
	daily = Race.ends(Race.OneRun - 1),
	behind = Race.Behind,
	returns = Race.Returns,
	distance = Race.Distance,
	shown = Race.Shown,
	stage = gives(Race.Stage),
	boss = gives(Race.Boss),
	again = { keys = math.floor(Race.Stage.keys * Stages.Again) },
	prizes = {},
}
do
	local first = 1
	for _, prize in Race.Prizes do
		table.insert(out.race.prizes, {
			from = first,
			to = if prize.to == math.huge then 0 else prize.to,
			gives = { keys = prize.keys, gems = prize.gems, feathers = prize.feathers },
		})
		first = prize.to + 1
	end
end

-- errands and gifts
out.errands = {
	stage = name(Errands.Stage),
	many = Errands.Many,
	days = Errands.Days,
	pays = Errands.Pay,
	chest = Errands.Chest,
	list = {},
}
for _, errand in Errands.List do
	table.insert(out.errands.list, { words = errand.words, icon = errand.icon })
end
out.gifts = { stage = name(Gifts.Stage), steps = Gifts.Steps, keys = 0 }
for _, step in Gifts.Steps do
	out.gifts.keys += step.keys
end

-- the Forge, and the relics of the Boss Rush
local function steps(levels, cost)
	local rows, spent = {}, 0
	for level = 0, levels[#levels] do
		if table.find(levels, level) then
			table.insert(rows, { level = level, cost = cost(level), spent = spent })
		end
		spent += cost(level) or 0
	end
	return rows
end
out.forge = {
	stage = name(Forge.Stage),
	most = Forge.Most,
	per = round(Forge.Per * 100, 2),
	costs = steps({ 0, 10, 25, 50, 75, 99 }, Forge.cost),
}
out.relics = {
	stage = name(Relics.Stage),
	most = Relics.Most,
	per = round(Relics.Per * 100, 1),
	list = {},
	costs = steps({ 0, 1, 2, 5, 10, 15, 19 }, Relics.cost),
	all = 0,
}
for level = 0, Relics.Most - 1 do
	out.relics.all += Relics.cost(level)
end
for index, relic in Relics.List do
	table.insert(out.relics.list, { name = relic.name, icon = relic.icon, boss = Stages.Bosses[index].name, world = index })
end

-- shop
out.shop = {
	gift = Shop.Gift,
	offers = {},
	rush = { minutes = Boosts.Rush.minutes, keys = Boosts.Rush.keys, sell = round(Boosts.Rush.sell * 100) },
	rise = Shop.TicketRise,
	smith = {
		at = name({ Stages.at(Shop.ChestStage) }),
		first = Shop.ChestFirstWait // 60,
		hours = Shop.ChestWait // 3600,
		hammers = Shop.Hammers,
		rarities = {},
		times = Shop.ChestPrize,
		keys = {},
		kinds = {},
		early = {},
		late = {},
		oneIn = round(1 / Shop.Legendary),
		legendary = Shop.prize("", #Shop.ChestPrize + 1, fresh()).gems,
	},
}
do
	local smith = out.shop.smith
	local function prizes(kind, best)
		local amounts = {}
		for rarity in Shop.ChestPrize do
			amounts[rarity] = Shop.prize(kind, rarity, fresh({ best = best }))[kind]
		end
		return amounts
	end
	-- where a chest stands after all hammers
	local ends = { 1 }
	for _ = 1, Shop.Hammers do
		local after = {}
		for rarity, share in ends do
			local up = Shop.HitChance[rarity] or 0
			after[rarity] = (after[rarity] or 0) + share * (1 - up)
			if up > 0 then
				after[rarity + 1] = (after[rarity + 1] or 0) + share * up
			end
		end
		ends = after
	end
	for rarity, share in ends do
		smith.rarities[rarity] = {
			hit = if rarity > 1 then round(Shop.HitChance[rarity - 1] * 100, 2) else 0,
			ends = round(share * 100, if share < 0.01 then 2 else 1),
		}
	end
	for world in Stages.Worlds do
		smith.keys[world] = prizes("keys", Stages.index(world, 1))
	end
	local last, seen = Shop.chestKinds(Stages.count()), {}
	for index = 1, 3 do
		smith.early[index] = round(Shop.chestKinds(Shop.ChestStage)[index].chance * 100, 1)
		smith.late[index] = round(last[index].chance * 100, 1)
	end
	for best = Shop.ChestStage, Stages.count() do
		local now = Shop.chestKinds(best)
		if not smith.settled and math.abs(now[1].chance - last[1].chance) < 1e-9 then
			smith.settled = name({ Stages.at(best) })
		end
		for _, each in now do
			if not seen[each.kind] then
				seen[each.kind] = true
				if each.kind ~= "keys" and each.kind ~= "coins" then
					table.insert(smith.kinds, { kind = each.kind, at = name({ Stages.at(best) }), amounts = prizes(each.kind, best) })
				end
			end
		end
	end
end
for _, offer in Shop.Offers do
	table.insert(out.shop.offers, {
		name = if offer.items then "Coins" else offer.name,
		sprite = offer.sprite,
		cost = offer.cost,
		every = offer.every or "",
		at = if offer.stage then name(offer.stage) else name(Stages.Tabs.Shop),
		least = offer.least or 0,
	})
end
out.passes, out.packs, out.gemPacks = {}, {}, {}
for _, ware in Paid.Wares do
	if ware.asset ~= 0 then
		local row = {
			name = ware.name,
			robux = ware.robux,
			sprite = ware.sprite,
			words = ware.words or "",
			gives = gives(ware.gives or {}),
			limit = ware.limit or "",
			at = if ware.stage then name(ware.stage) else "",
			points = Paid.points(ware),
		}
		table.insert(if ware.pass then out.passes elseif ware.gems then out.gemPacks else out.packs, row)
	end
end
out.starterDays = Paid.StarterTime // 86400

-- VIP
out.vip = { days = Vip.Days, daily = Vip.Daily, bonus = Vip.Bonus, free = Vip.FreeDays, robux = Paid.RobuxPerPoint, levels = {}, rows = {}, tickets = {} }
for level, points in Vip.Levels do
	table.insert(out.vip.levels, { level = level, points = points, gift = Vip.gift(level) })
end
for _, row in Vip.Rows do
	local values = {}
	for level in Vip.Levels do
		values[level] = if row.whole then Vip.amount(row.id, level) else round(Vip.amount(row.id, level) * 100)
	end
	table.insert(out.vip.rows, { name = row.words, icon = row.icon, whole = row.whole == true, values = values })
end
for _, id in Dungeons.Order do
	if Vip.Tickets[id] then
		table.insert(out.vip.tickets, { name = Dungeons.List[id].name, level = Vip.Tickets[id] })
	end
end

-- journey
out.journey = {}
for index, step in Journey.Steps do
	local world, stage = Stages.at(step.stage)
	out.journey[index] = { at = world .. "-" .. stage, free = step.free, pass = step.pass }
end

-- looks
out.looks = {}
for _, kind in Balls.Kinds do
	out.looks[kind] = {}
	for _, option in Balls.Options[kind] do
		if option.cost == 0 and not option.member and not Balls.owns(fresh(), kind, option) then
			continue
		end
		table.insert(out.looks[kind], {
			name = option.name,
			cost = option.cost,
			hex = option.hex or "",
			art = option.art or (if kind == "costume" and option.id ~= "None" then "Costume" .. option.id else ""),
			swap = if kind == "costume" then Sprites.Costumes[option.id] else nil,
			member = option.member == true,
		})
	end
end
-- a sword in every skin, with what grows on it; the drawings are only for tools/sprites.py
local LETTERS = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789"
local function drawn(skin)
	local made = SkinArt.of("KnightBlade", skin)
	local letters, colors, count = {}, {}, 0
	local rows, left, right, top, bottom = {}, math.huge, 0, math.huge, 0
	for y, row in made.rows do
		local cells = {}
		for x = 1, #row do
			local key = string.sub(row, x, x)
			if key == "." and made.back[1] then
				key = string.sub(made.back[1][y], x, x)
			end
			if key ~= "." then
				local hex = made.swap[key] or Sprites.Palettes[1][key] or Sprites.Colors[key]
				if not letters[hex] then
					count += 1
					letters[hex] = string.sub(LETTERS, count, count)
					colors[letters[hex]] = hex
				end
				key = letters[hex]
				left, right, top, bottom = math.min(left, x), math.max(right, x), math.min(top, y), math.max(bottom, y)
			end
			cells[x] = key
		end
		rows[y] = table.concat(cells)
	end
	assert(count <= #LETTERS)
	local cut = {}
	for y = top, bottom do
		table.insert(cut, string.sub(rows[y], left, right))
	end
	return { rows = cut, colors = colors }
end
out.skins = {}
local drawings = {}
for _, skin in Skins.List do
	table.insert(out.skins, {
		name = skin.name,
		line = skin.line,
		goal = skin.goal,
		art = "skin-" .. skin.name,
		member = skin.member == true,
	})
	drawings["skin-" .. skin.name] = drawn(skin.name)
end
fs.writeFile("src/data/skins.json", serde.encode("json", drawings, true) .. "\n")

out.portraits = {}
for _, portrait in shared("Portraits").List do
	table.insert(out.portraits, { name = portrait.name, sprite = portrait.fine, back = portrait.back })
end

out.badges = {}
for _, badge in shared("Badges").List do
	if badge.asset ~= 0 then
		table.insert(out.badges, { id = badge.id, name = badge.name })
	end
end

-- offline
do
	local function away(best, minutes)
		return shared("Offline").of(fresh({ best = best, squiresSince = 1e9 }), 1e9 + minutes * 60)
	end
	local day, hour = away(1, 1440), away(1, 60)
	out.offline = {
		hours = day.minutes / 60,
		keysHour = hour.keys,
		coinsFirst = hour.coins,
		coinsLast = away(Stages.index(6, 1) - 1, 60).coins,
	}
end

out.guide = { gems = Session.GuideGems }
out.clearly = round((Session.Clearly - 1) * 100)
out.launch = { ends = Launch.Starts + Launch.Days * 86400, bonuses = {} }
for _, bonus in Launch.Bonuses do
	table.insert(out.launch.bonuses, { icon = bonus.icon, words = bonus.words })
end

fs.writeFile("src/data/game.json", serde.encode("json", out, true) .. "\n")
print("game " .. out.version .. ": " .. #out.fans .. " fans, " .. #out.wings.kinds .. " wings, " .. #out.journey .. " journey steps")
