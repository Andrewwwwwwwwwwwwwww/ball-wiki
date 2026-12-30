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

local out = { version = process.args[1] or shared("Version") }

-- the road
out.worlds = {}
for index, world in Stages.Worlds do
	local boss = Stages.Bosses[index]
	local last = Stages.index(index, world.stages)
	table.insert(out.worlds, {
		name = world.name,
		stages = world.stages,
		boss = boss.name,
		art = boss.art,
		at = index .. "-" .. world.stages,
		bossHp = Stages.wave(last, Stages.Waves)[1].hp,
		coins = Stages.reward(last).coins,
		keys = Stages.reward(last).keys,
	})
end
local plain, finale = Stages.reward(2), Stages.reward(Stages.count())
out.road = {
	waves = Stages.Waves,
	stages = Stages.count(),
	keys = plain.keys,
	bossKeys = finale.keys,
	checkpoint = Stages.Checkpoint,
	endlessBoss = Stages.Endless.boss,
	endless = gives(Stages.reward(Stages.count() + 1)),
	endlessBossPays = gives(Stages.reward(Stages.count() + Stages.Endless.boss)),
	firstCoins = Stages.reward(1).coins,
	lastCoins = Stages.reward(Stages.count() - 1).coins,
}
assert(Stages.reward(Stages.count() - 1).keys == plain.keys)

-- what opens when
local opens = {
	{ Stages.UpgradeUnlock, "Chest upgrades" },
	{ Stages.ButtonsUnlock, "My Look" },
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
		local kinds = if slot == "Weapon" then #Items.Weapons[rarity] else 1
		for kind = 1, kinds do
			local item = { slot = slot, rarity = rarity, kind = kind, level = 1 }
			local top = { slot = slot, rarity = rarity, kind = kind, level = Items.MaxLevel }
			table.insert(rows, {
				name = Items.name(item),
				art = Items.sprite(item),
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
out.base = { damage = Stats.BaseDamage, health = Stats.BaseHealth }

-- chest
out.chest = {}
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
		local rows = {}
		for _, line in skill.lines do
			table.insert(rows, { name = line[1], unit = line[3], values = Classes.row(skill, line) })
		end
		table.insert(skills, {
			name = skill.name,
			icon = skill.icon,
			level = skill.level,
			rest = skill.cooldown,
			needs = skill.needs or "",
			first = Classes.words(skill, 1),
			last = Classes.words(skill, Classes.SkillLevels),
			top = skill.top,
			rows = rows,
		})
	end
	for index, passive in class.passives do
		table.insert(passives, { level = Classes.PassiveLevels[index], words = passive.words, icon = passive.icon })
	end
	table.insert(out.classes, {
		name = class.name,
		art = class.weapon,
		damage = class.damage,
		health = class.health,
		needs = Classes.needs(id) or "",
		skills = skills,
		passives = passives,
	})
end
out.classLevels = { most = Classes.MaxLevel, books = Classes.Books, welcome = Classes.WelcomeBooks, stage = Session.StageExp, reset = Classes.ResetCost, costs = {} }
for _, level in { 1, 10, 20, 30, 40, 50, 60, 75, 90, 99 } do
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
	for rarity in Items.Rarities do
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
	table.insert(out.duels.prizes, { from = from, to = prize.to, gives = gives(Duels.prize(1, prize.to)) })
	from = prize.to + 1
end

-- guilds
out.guilds = {
	stage = name(Stages.Tabs.Guild),
	places = Guilds.Places,
	cost = Guilds.Cost,
	gift = { exp = Guilds.GiftExp, coins = Guilds.GiftCoins, gems = Guilds.GiftGems, scrolls = Guilds.GiftScrolls, most = Guilds.MostGiven },
	boss = { seconds = Guilds.Seconds, coins = Guilds.FightCoins, exp = Guilds.FightExp },
	levels = {},
	loot = Guilds.Loot,
	wares = {},
	away = Guilds.LeaderAway // 86400,
}
for level, buff in Guilds.Buffs do
	table.insert(out.guilds.levels, { level = level, buff = buff.words, cost = Guilds.Levels[level] or 0 })
end
for _, ware in Guilds.Wares do
	table.insert(out.guilds.wares, { name = ware.name, icon = ware.icon, level = ware.level, cost = ware.cost })
end
out.wars = { players = Wars.Players, attacks = Wars.Attacks, star = Wars.StarCoins, loot = Wars.Loot }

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
		chances = {},
		times = Shop.ChestPrize,
		keys = {},
		gems = {},
	},
}
for index, chance in Shop.HitChance do
	out.shop.smith.chances[index] = round(chance * 100)
end
for rarity in Shop.ChestPrize do
	out.shop.smith.keys[rarity] = Shop.prize("keys", rarity, 1).keys
	out.shop.smith.gems[rarity] = Shop.prize("gems", rarity, 1).gems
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
	local past = Stages.endless(step.stage)
	local world, stage = Stages.at(step.stage)
	out.journey[index] = {
		at = if past then "Endless " .. past else world .. "-" .. stage,
		free = step.free,
		pass = step.pass,
	}
end

-- looks
out.looks = {}
for _, kind in Balls.Kinds do
	out.looks[kind] = {}
	for _, option in Balls.Options[kind] do
		table.insert(out.looks[kind], {
			name = option.name,
			cost = option.cost,
			hex = option.hex or "",
			art = option.art or "",
			member = option.member == true,
		})
	end
end
out.skins = {}
for _, skin in Skins.List do
	table.insert(out.skins, {
		name = skin.name,
		goal = skin.goal,
		art = "skin-" .. skin.name,
		swap = Skins.colors(skin.name, "KnightBlade") or {},
		member = skin.member == true,
	})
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
		local data = fresh({ best = best, lastSeen = 1e9 })
		local session = Session.new(data, math.random, function()
			return 0
		end, 1e9 + minutes * 60)
		return session.offline
	end
	local day, hour = away(1, 1440), away(1, 60)
	assert(away(1, 4) == nil and away(1, 5) ~= nil)
	out.offline = {
		hours = day.minutes / 60,
		least = 5,
		keysHour = hour.keys,
		coinsFirst = hour.coins,
		coinsLast = away(Stages.count(), 60).coins,
	}
end

out.launch = { ends = Launch.Starts + Launch.Days * 86400, bonuses = {} }
for _, bonus in Launch.Bonuses do
	table.insert(out.launch.bonuses, { icon = bonus.icon, words = bonus.words })
end

fs.writeFile("src/data/game.json", serde.encode("json", out, true) .. "\n")
print("game " .. out.version .. ": " .. #out.fans .. " fans, " .. #out.wings.kinds .. " wings, " .. #out.journey .. " journey steps")
