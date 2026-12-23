local _, ns = ...
-- The art ID is also the persistent item ID. Each design equips one hero.
local function item(n, name, rarity, role, power, guard, lore)
    return { id = string.format("g%03d", n), name = name, rarity = rarity,
        role = role, power = power, guard = guard, lore = lore, gear = true }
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
}
