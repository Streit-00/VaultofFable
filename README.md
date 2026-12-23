# Vault of Fables 1.2.0

Collect **72 original heroes and 24 pieces of gear** in World of Warcraft Forever or Retail. Boss kills earn Coins for packs. You can complete both collections by farming Zul'Farrak solo.

## Install or update

1. Close WoW. Find the client folder using **Show in Explorer** or **Show in Finder** in Battle.net.
2. Extract the ZIP into the client's `Interface/AddOns/` folder. When updating, replace only `VaultOfFables`. **Keep the WTF folder** to preserve cards, unopened packs, wishes and counters.
3. Check that `VaultOfFables.toc` and `Art` sit directly inside `VaultOfFables`. Start WoW and enable the addon on the character screen.

| Client | Addon location |
| --- | --- |
| Forever 1.60.1 | `World of Warcraft/_forever_/Interface/AddOns/VaultOfFables/` |
| Retail 12.1.7 | `World of Warcraft/_retail_/Interface/AddOns/VaultOfFables/` |

## Try it without killing a boss

| Command | What it does |
| --- | --- |
| `/vof test` | Adds three temporary packs of each type and 600 test Coins. Click a pack, then flip cards individually or choose **Reveal all**. |
| `/vof spar` | Supplies temporary heroes, gear and duplicates. Try **Equip team** and start the first Arena battle. |
| `/vof bonus` | Guarantees a bonus card and a Legendary in both your next test hero pack and your next test gear pack. |
| `/vof live` | Discards test progress and returns to your saved collection. |

Use `/vof` or `/fables` to toggle the window and `/vof help` for shortcuts. Closing the window keeps test mode active. Reloading or logging out ends it. Real boss kills always pay your saved account.

The separate `VaultOfFables-Demo.html` runs offline in a desktop browser. Demo progress stays in the browser and resets on refresh.

## Shop and collection

Earn **100 Coins per dungeon boss** or **200 per raid boss**. Buy and open packs in `/vof shop` or `/vof packs`. Opening adds cards immediately. Duplicates stack.

| Pack | Coins | Regular cards | Guaranteed slot |
| --- | ---: | --- | --- |
| Dungeon | 100 | 3 heroes | Uncommon or better |
| Raid | 200 | 5 heroes | Rare or better |
| Gear | 100 | 3 items | Uncommon or better |

In `/vof book`, choose **My cards** for owned heroes or browse chapters for missing ones in gray. Forever groups heroes by location and Retail by expansion. Any hero pack can draw from all 12 chapters. Each slot rolls rarity, then chooses uniformly within that rarity.

| Base odds by slot | Common | Uncommon | Rare | Epic | Legendary |
| --- | ---: | ---: | ---: | ---: | ---: |
| Dungeon or Gear 1–2 | 54% | 28% | 13% | 4% | 1% |
| Dungeon or Gear 3 | 0% | 65% | 25% | 8% | 2% |
| Raid 1–4 | 34% | 32% | 21% | 10% | 3% |
| Raid 5 | 0% | 0% | 66% | 27% | 7% |

### Wishes and duplicate targets

Dungeon and Raid packs share counters. Gear has separate counters. **Every tenth pack adds a bonus card.**

- Inspect a missing hero and select **Make wish** to get that hero if still missing at the bonus.
- In `/vof forge`, choose an owned hero or item below level 10 and click **Target duplicate** for one extra copy at the next matching bonus. A hero target replaces a wish and vice versa. A gear target is independent.
- Without an active choice, the bonus gives a random missing card or a Legendary for a complete collection.
- After 19 packs without a Legendary, the next pack guarantees one in its regular slots, favoring a missing Legendary. Any Legendary resets the streak.

## Forge and Armory

**Save matching extras for upgrades.** Each upgrade costs one matching extra plus the Dust rate multiplied by the current level. A level 3 Rare needs one spare and 60 Dust to reach level 4. All cards cap at level 10.

| Rarity | Common | Uncommon | Rare | Epic | Legendary |
| --- | ---: | ---: | ---: | ---: | ---: |
| Dust per extra converted | 5 | 10 | 15 | 25 | 40 |
| Upgrade rate | 5 | 10 | 20 | 40 | 100 |

In `/vof forge`, convert one extra or use a bulk action across heroes and gear. **Keep one spare** converts only the third copy and beyond of each card. **Dust all extras** leaves one of each. Both show the payout before you confirm. Conversion is permanent. You can also forge a Raid pack for 200 Dust.

In `/vof armory`, pick a hero, select an item and click **Equip**. Each hero wears one item and each item design has one wearer, even with duplicates. Use **Remove from wearer** to move an item. Hero upgrades add 1 Power and 1 Guard. Gear upgrades alternate between adding 1 Power and 1 Guard, starting with Power.

## Solo Arena

Open `/vof arena`. Choose **Auto-pick** for the highest combined stats or **Edit team** to select distinct heroes manually. **Equip team** fills empty slots on that team with the strongest unused gear. Changes apply to the next battle.

- **Dungeon** requires 5 heroes. The last hero played rests for one turn.
- **Raid** requires 20 heroes. Four squads of five rotate automatically each turn.

Team health starts at 14 plus total Guard. You attack first. Check incoming damage before choosing a hero and action.

| Action | Damage | Block | Charge |
| --- | --- | --- | --- |
| Strike | Power + 4 | None | Gain 1 |
| Guard | Half Power rounded down + 1 | Guard + 2 | Gain 1 |
| Burst | Twice Strike | Guard + 2 | Spend 3 |

Strike against lighter hits and save Guard for heavier attacks. At the three-charge cap, Burst lets you block while dealing double damage.

Each mode has 12 stages. First victories unlock the next stage and pay 100 Coins in a dungeon or 200 in a raid. Stages 4, 8 and 12 pay double. Retries and replays are free. Only the first win pays.

## Saves and limits

WoW saves account progress locally on logout or `/reload`. Active battles are temporary. Forever and Retail have separate saves. To back up, close WoW and copy `WTF/Account/<account>/SavedVariables/VaultOfFables.lua` under the client folder.

Boss rewards depend on WoW reporting successful dungeon and raid encounters. A multi-boss encounter may count once. Duplicate reports within ten seconds count once per encounter. On Forever, a solo Zul'Farrak fallback checks eight bosses when readable death reports are available. Hidden or missing events can prevent rewards.

Cards and currency exist inside this unofficial addon. Trading and multiplayer battles are unavailable. Testing uses simulated WoW events. To verify a real kill, leave test mode, defeat a dungeon boss and check for one +100 Coins message, then type `/reload` to confirm your balance.
