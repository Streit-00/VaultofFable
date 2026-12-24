local _, ns = ...
-- IDs are persistent. The first four groups fill each slot. All Mythic designs are weapons.
ns.Slots = { "Weapon", "Armor", "Trinket", "Relic" }
local jobs = {
    "Melee", "Tank", "Hunter", "Melee", "Caster", "Melee",
    "Melee", "Tank", "Hunter", "Tank", "Caster", "Healer",
    "Tank", "Hunter", "Healer", "Caster", "Caster", "Melee",
    "Tank", "Melee", "Hunter", "Healer", "Melee", "Caster",
    [45] = "Healer",
}
local function item(n, name, rarity, role, power, guard, lore)
    return { id = string.format("g%03d", n), name = name, rarity = rarity,
        role = role, power = power, guard = guard, lore = lore, gear = true,
        job = jobs[n], slot = n == 45 and "Weapon" or ns.Slots[math.ceil(n / 6)], raidOnly = rarity == 6 }
end

ns.Gear = {
    item(1, "First Light", 1, "Shortsword", 2, 0, "A novice's first blade. It sings when dawn is near."),
    item(2, "Old Oak", 1, "Round Shield", 0, 2, "It took the tree a century to grow the knot that stopped an arrow."),
    item(3, "Briarstring", 2, "Longbow", 2, 1, "Every arrow that misses takes root."),
    item(4, "Winter Bite", 3, "Frost Axe", 3, 1, "One edge splits the river. The other freezes it shut."),
    item(5, "Starfall", 4, "Prism Staff", 4, 1, "The crystal remembers the sky before the stars had names."),
    item(6, "Dawnwing", 5, "Greatsword", 5, 1, "At sunrise the blade casts the shadow of a great bird."),

    item(7, "Iron Grip", 1, "Leather Gloves", 1, 1, "No sailor who wore them ever lost a line."),
    item(8, "Gatekeeper", 1, "Iron Helm", 0, 2, "The old watchman's initials are scratched inside."),
    item(9, "Leafstride", 2, "Trail Boots", 1, 2, "The forest floor forgets each footstep."),
    item(10, "Blue Bastion", 3, "Plate Armor", 0, 4, "A smith set a piece of the sea in every clasp."),
    item(11, "Ravenveil", 4, "Feather Cloak", 2, 3, "A flock of ravens comes to claim it at dusk."),
    item(12, "Noonstar", 5, "Sun Shield", 1, 5, "Even in the deepest cellar, its face is warm."),

    item(13, "Copper Seal", 1, "Signet Ring", 1, 1, "The wax is gone. The promise remains."),
    item(14, "Hollow Fang", 1, "Bone Pendant", 2, 0, "It rattles when a hunter becomes the prey."),
    item(15, "Wild Sap", 2, "Elixir", 1, 2, "A single drop grew a garden in the captain's cabin."),
    item(16, "Moonlace", 3, "Silver Circlet", 2, 2, "It shines brightest during an eclipse."),
    item(17, "Unbound", 4, "Grimoire", 4, 1, "A new page appears each time its reader tells a lie."),
    item(18, "Embercrest", 5, "Phoenix Crown", 3, 3, "The old kingdom burned. The crown came back with wings."),

    item(19, "Hillwarden", 1, "Fur Mantle", 0, 2, "The mountain wind goes quiet beneath its collar."),
    item(20, "Quarry Bell", 1, "Stone Mace", 2, 0, "Each blow rings through the tunnels."),
    item(21, "Green Needle", 2, "Rune Dagger", 3, 0, "The runes spell out a different secret each spring."),
    item(22, "Night Ferry", 3, "Spirit Lantern", 1, 3, "The ferryman followed its glow long after the river dried up."),
    item(23, "Violet Crash", 4, "Crystal Hammer", 3, 2, "Thunder arrives a heartbeat before the swing."),
    item(24, "Last Hour", 5, "Fireglass", 4, 2, "Turn the glass to borrow one heartbeat from tomorrow."),

    item(25, "Faultbreaker", 6, "Warhammer", 3, 6, "Its first blow rang through the mountain. The second sealed the breach."),
    item(26, "Tidal Grace", 6, "Moonstaff", 5, 4, "The pearl warms in the presence of a wounded heart."),
    item(27, "Skyshiver", 6, "Spellblade", 8, 1, "The blade hums a warning just before the storm breaks."),
    item(28, "Suncleaver", 6, "Solar Axe", 7, 2, "Two suns rise when Korr lifts his axe."),
    item(29, "Briarheart", 6, "Thornbow", 7, 2, "An old forest bends to draw the string."),

    -- Armor, Trinket and Relic of each signature set drop in ordinary Gear packs.
    item(30, "Crust of Fire", 4, "Lava Plate", 1, 4, "The plates cool each night. At dawn the seams glow again."),
    item(31, "Magma Core", 3, "Ember Pendant", 1, 3, "It beats in time with the heart of the mountain."),
    item(32, "First Eruption", 5, "Volcanic Relic", 2, 4, "The last spark from a long dead volcano."),
    item(33, "Moonlit Veil", 4, "Tidal Robes", 3, 2, "Each silver thread was drawn from the foam of a wave."),
    item(34, "Starlit Tear", 3, "Moon Pendant", 2, 2, "A sailor's wish, caught before it reached the water."),
    item(35, "Stillwater", 5, "Tide Relic", 4, 2, "Carry it home and the storm will pass over your door."),
    item(36, "Stormmantle", 4, "Tempest Armor", 4, 1, "Thunder rolls between the golden feathers."),
    item(37, "Violet Arc", 3, "Storm Pendant", 3, 1, "It draws lightning out of a cloudless sky."),
    item(38, "Eye of Thunder", 5, "Storm Relic", 5, 1, "The first thunderclap still echoes inside."),
    item(39, "Golden Roar", 4, "Sun Plate", 3, 2, "Its stripes burn brighter with every blow."),
    item(40, "Dayfang", 3, "Solar Pendant", 3, 1, "A piece of the sun that fell between the dunes."),
    item(41, "Noonfire", 5, "Solar Relic", 4, 2, "It casts a short shadow even at midnight."),
    item(42, "Briarweave", 4, "Leaf Mail", 3, 2, "An arrow slips between the leaves. The leaves close around it."),
    item(43, "Forest Heart", 3, "Grove Pendant", 3, 1, "It glows when a hidden trail is near."),
    item(44, "First Spring", 5, "Grove Relic", 5, 1, "The last seed of a forest that once covered the world."),
    item(45, "Bud of Hope", 2, "Healing Staff", 2, 1, "A flower opens for every wound the staff closes."),
}

-- Resolve the permanent gear IDs once. Ownership enhances a piece but never locks it.
ns.Sets = {}
for i, name in ipairs({ "Caldera", "Silver Tide", "Stormwing", "High Noon", "Wildthorn" }) do
    local hero, first = ns.Cards[72 + i], 30 + 3 * (i - 1)
    local set = { name = name }
    ns.Sets[hero.id] = set
    for index, n in ipairs({ 24 + i, first, first + 1, first + 2 }) do
        local gear = ns.Gear[n]
        gear.slot, gear.job, gear.owner = ns.Slots[index], hero.job, hero.id
        set[gear.slot] = gear.id
    end
end
