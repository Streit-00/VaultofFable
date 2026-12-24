# Vault of Fables 1.4.0

Collect **77 original heroes and 45 equipment designs** in World of Warcraft Forever or Retail. Defeat WoW bosses for Coins, open packs, then equip your heroes and take a team into automatic Arena battles.

**Try it in a minute.** Type `/vof test`, open a pack and click **Reveal all**. Type `/vof sets` to see the five Mythic heroes and their signature gear. Choose **Arena** and **Start battle** to try their dungeon team. Use `/vof live` when you’re ready to return to your saved collection.

## Install or update

1. Close WoW. Use **Show in Explorer** or **Show in Finder** in Battle.net to find the client folder.
2. Extract the ZIP into the client’s `Interface/AddOns/` folder. When updating, replace only `VaultOfFables`. **Keep the WTF folder** to preserve your collection.
3. Check that `VaultOfFables.toc` and `Art` sit directly inside `VaultOfFables`. Start WoW and enable the addon on the character screen.

| Client | Addon location |
| --- | --- |
| Forever 1.60.1 | `World of Warcraft/_forever_/Interface/AddOns/VaultOfFables/` |
| Retail 12.1.7 | `World of Warcraft/_retail_/Interface/AddOns/VaultOfFables/` |

**Upgrading from an earlier version?** Your cards, balances, levels, equipment, targets, packs and cleared stages carry over. Existing teams keep eligible heroes up to each new role limit. Check both teams in the Arena. Use **Edit team** to fill any gaps or **Auto-pick** to rebuild a roster. Previously bought packs open free with the current contents.

## Open the book

Left-click the minimap button or type `/vof` or `/fables` to toggle the window. Right-click the button to open the pack shop. Drag to move it around the minimap, or use `/vof minimap` to restore its position.

Use `/vof book` to browse your collection. **My cards** shows owned heroes. Forever groups the 72 regular heroes by location and Retail groups them by expansion. The **Mythic heroes** chapter shows five more heroes and their weapons. Click a Mythic hero to inspect all four signature items and their bonuses, even before collecting them.

The other shortcuts are `/vof packs` or `/vof shop`, `/vof armory`, `/vof forge`, `/vof arena` and `/vof help`.

## Test without killing a boss

| Command | What it does in the temporary collection |
| --- | --- |
| `/vof test` | Adds three of each pack and 600 test Coins. Repeat to restock. |
| `/vof bonus` | Prepares the tenth-pack bonus and Legendary guarantee for both the next hero pack and the next Gear pack. |
| `/vof mythic` | Guarantees a Mythic hero in the next Raid pack and a Mythic weapon in the next Raid weapon pack. Open each pack to see its drop. |
| `/vof sets` | Opens the Mythic gallery and equips all five Mythic heroes with their sets as your dungeon team. New cards start at level 1. Existing levels stay intact. |
| `/vof spar` | Supplies the 72 regular heroes and 40 regular gear designs with extra copies and geared dungeon and raid teams. |
| `/vof veteran` | Supplies the regular roster and raises all heroes and gear in the test book to at least level 7, including any Mythics you already have there. |
| `/vof live` | Discards test progress and returns to the saved collection. |

Closing the window keeps testing active. Reloading or logging out ends it. To start fresh, use `/vof live` before another test command. **Real WoW boss kills pay the saved account even while testing.** The separate `VaultOfFables-Demo.html` runs offline in a desktop browser and resets on refresh.

## Coins and packs

Each qualifying **WoW dungeon boss pays 10 Coins** and each **WoW raid boss pays 250 Coins**. All four packs use the same Coins. For example, 50 dungeon kills or two raid kills buy one Raid pack. Only Coins buy packs.

| Pack | Coins | Regular contents | Mythic chance per pack |
| --- | ---: | --- | --- |
| Dungeon | 100 | Three heroes. All three can be Common. | None |
| Raid | 500 | Five heroes. The last is Rare or better. | 0.5% for a Mythic hero |
| Gear | 250 | One Weapon, Armor, Trinket and Relic. At least one is Uncommon or better. | None |
| Raid weapon | 500 | Three weapons. The last is Rare or better. | 0.5% for a Mythic weapon |

Opening a pack immediately adds its cards to your collection. Duplicates stack. Flip each card or click **Reveal all**. The shop’s **Odds & rules** panel shows the drop rates.

| Base odds per card | Common | Uncommon | Rare | Epic | Legendary |
| --- | ---: | ---: | ---: | ---: | ---: |
| Dungeon | 84% | 13% | 2.5% | 0.4% | 0.1% |
| Gear | 54% | 28% | 13% | 4% | 1% |
| Raid 1–4 and Raid weapon 1–2 | 34% | 32% | 21% | 10% | 3% |
| Raid 5 and Raid weapon 3 | 0% | 0% | 66% | 27% | 7% |

Gear rolls separately within each slot. If all four are Common, a random slot becomes Uncommon unless the Legendary guarantee already improves one.

**Mythic drops.** Each eligible pack makes one independent 1-in-200 roll. Success replaces its first card with one of five equally likely Mythic heroes or weapons, depending on the pack. Each specific Mythic therefore has a 1-in-1,000 chance per eligible pack. The regular Rare-or-better final slot stays intact. Only these pack rolls award Mythics in the saved collection.

### Wishes, duplicates and guarantees

Dungeon and Raid packs share the hero counters. Gear packs have separate counters. **Raid weapon packs use fixed odds** and leave both sets of counters, wishes and targets untouched.

- Every tenth pack adds a bonus card. Inspect a missing regular hero and select **Make wish** to get that hero if still missing at the bonus.
- In the Forge, select an owned regular hero or item below level 10 and click **Target duplicate**. The next corresponding bonus gives a spare even if a normal pull also gives you one. A hero target replaces a wish and vice versa. A gear target is independent.
- With no active choice, the bonus gives a random missing regular design. A complete regular collection earns a bonus Legendary.
- After 19 packs without a Legendary, the next pack guarantees one in its regular slots, favoring missing Legendaries. Any Legendary in a qualifying pack resets that counter. A Mythic draw alone leaves the Legendary guarantee in effect.

## Equipment and signature sets

Each Arena hero needs a **Weapon, Armor, Trinket and Relic**. One Gear pack provides enough pieces for one hero. Reserve five packs’ worth of gear for a dungeon team or twenty for a raid. A hero on both teams uses the same gear. Several heroes can wear the same design if you own a copy for each.

In **Armory**, select a hero and an item, then click **Equip**. Use **Off** to free one slot or **Remove all** to return all four pieces. **Fill slots** fills empty slots, giving signature pieces priority and considering role bonuses when ranking the remaining items. **Equip set** on a Mythic hero can replace existing items with available signature pieces. It leaves other heroes’ gear in place.

Any hero can wear any gear in the correct slot. Matching pieces add these bonuses on top of the item’s own stats.

- **Role match** adds 1 Guard for a Tank or 1 Power for a Healer, Caster, Melee or Hunter.
- **Signature match** adds another point of that same stat for each piece worn by its named hero.
- **Complete signature set** adds 4 Power and 4 Guard for all four pieces on their owner. Including role and signature matches, the total bonus is 4 Power and 12 Guard for the Tank or 12 Power and 4 Guard for the other roles.

| Hero | Role | Signature set | Mythic weapon |
| --- | --- | --- | --- |
| Cinderhold | Tank | Caldera | Faultbreaker |
| Iria Starweaver | Healer | Silver Tide | Tidal Grace |
| Veyr Stormtalon | Caster | Stormwing | Skyshiver |
| Korr Redmane | Melee | High Noon | Suncleaver |
| Lyra Thornwind | Hunter | Wildthorn | Briarheart |

Find each set’s Epic Armor, Rare Trinket and Legendary Relic in **Gear** packs. The Mythic weapon comes exclusively from **Raid weapon** packs.

## Forge and Dust

Each upgrade consumes **one free matching duplicate plus Dust**. Multiply the rate below by the current level. A level 1 Legendary costs one spare and 100 Dust. Upgrading a level 3 Mythic costs one spare and 600 Dust. If three copies of an item are equipped, you need a fourth copy to upgrade it.

| Rarity | Common | Uncommon | Rare | Epic | Legendary | Mythic |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Dust rate per current level | 5 | 10 | 20 | 40 | 100 | 200 |

Each spare converted in the Forge gives **0.5 Dust at every rarity**. Half units carry over. The Forge protects your last copy and every equipped copy. **Keep one spare** holds back one additional free copy of each design when available. **Dust all extras** converts every free extra. Both show the payout before confirmation. **Dusting is permanent.** Equip your teams first and save matching duplicates for planned upgrades.

Heroes gain one Power and one Guard per level. Gear alternates between adding one Power and one Guard, starting with Power. An upgrade improves every copy of a design. The level cap is 10.

## Automatic Arena battles

Use **Auto-pick** to choose the highest combined stats within each role or **Edit team** to select distinct heroes manually. Click **Equip team** to fill empty slots. This reserves available signature pieces for their owners on that team. Click a hero to manage gear. **Unequip team** frees the selected team’s items, including those on heroes shared with your other team.

| Mode | Tank | Healer | Caster | Melee | Hunter |
| --- | ---: | ---: | ---: | ---: | ---: |
| Dungeon | 1 | 1 | 1 | 1 | 1 |
| Raid | 2 | 4 | 5 | 5 | 4 |

Each mode has 12 stages. **Start battle** starts one automatic fight. Switch between 1x and 3x speed, browse your book while combat runs, or choose **Rematch** after a fight. Team changes apply to your next battle. Victory unlocks the next stage. Losses and retreats pay nothing and cost nothing.

**Arena rewards.** Dungeon wins award 10 Dust at stage 1, plus 5 per stage up to 65. The first Arena raid win of the day awards **100 Coins** across all stages and characters on that account. Later raid wins pay the same Dust as the corresponding dungeon stage. This resets at WoW’s daily reset, with midnight UTC as the fallback when the regional reset time is unavailable. Real WoW boss rewards are independent.

Your team attacks first and shares a health pool. Each hero adds 4 health plus twice their Guard. Fractional combat amounts round down.

| Role | Contribution each round |
| --- | --- |
| Tank | Attacks for half Power. Blocks that much plus twice Guard. |
| Healer | Restores Power plus half Guard after a survivable hit. |
| Caster | Deals 75% of Power, rising to 150% every third round. |
| Melee | Deals full Power and blocks 20% of Guard. |
| Hunter | Deals full Power and adds 20% of Power when the boss starts a round below 30% health. |

From round 9, each round adds another 50% of the boss’s base hit. Improve damage to finish sooner, strengthen tanks against lethal hits or improve healers to sustain the team.

## Saves and limits

WoW saves account progress locally on logout or `/reload`. Active battles are temporary. Switching between test and live collections cancels the current battle. Forever and Retail have separate saves. To back up, close WoW and copy `WTF/Account/<account>/SavedVariables/VaultOfFables.lua` under the client folder.

Boss rewards depend on successful encounter reports from WoW. A multi-boss encounter may count once. Duplicate reports within ten seconds count once per encounter. On Forever, a solo Zul’Farrak fallback checks eight bosses when readable death reports are available. Hidden or missing events can prevent rewards.

Cards, automatic battles and currencies run inside this unofficial addon. Trading and multiplayer battles are unavailable. Automated tests use simulated WoW events. To verify a real kill, leave test mode, defeat a dungeon boss and look for one +10 Coins message. Then type `/reload` and check your balance.
