![tcat's AIO and the six Leonida Local apps against the Vice City skyline](.github/previews/banner.png)

# tcat's AIO 1.0.0-rc.6

**Leonida Local** adds six apps to your phone in GTA VI Story. Work a shift, pick up passengers, run a business and put your earnings toward a home or car. VISE is the only mod required.

**RC6 is a prerelease.** Purchases spend story-mode funds. Make a separate manual save and back up your saves and VISE data together.

[Download the RC6 install ZIP](https://github.com/trashcat710/tcats-aio/releases/download/v1.0.0-rc.6/tcats-aio-v1.0.0-rc.6.zip) · [Install or update](#install-or-update) · [Controls and tips](#using-the-apps) · [Known limitations and test notes](CHANGELOG.md)

## Gallery

Select a preview to see it at full size. These offline previews use sample balances and the bundled illustrations. Fonts and lighting may differ in the game. [View the individual phone screens](.github/phone-previews.md).

![Leonida Local phone folder with Properties, Motors, Work, RydeMe, Businesses and Money](.github/previews/01-leonida-local.png)

![Palm & Key home search, listings and Capri Mansion purchase options](.github/previews/02-properties.png)

![Redline vehicle inventory, price comparison and garage selection for the Pegassi Infernus](.github/previews/03-motors.png)

![Daybook careers and local shifts alongside RydeMe county and statewide ride options](.github/previews/04-work-and-rydeme.png)

![Main Street business prices and shift requirements alongside NestEgg savings goals and receipts](.github/previews/05-businesses-and-money.png)

## Install or update

Use GTA VI Story 1.0.2.1 with VISE 0.6, Luau, phone support and the standard VISE helpers. The entrance tests used the Windows VODKA Series X profile with isolated saves. The game, compatibility layer, runtime, other mods, and personal data are excluded.

1. Close the game and launcher. Back up the active game saves and the entire VISE scripts directory, including its hidden .data folder. Keep these backups together.
2. Extract the ZIP. Find the existing scripts folder beside vise.ini. Copy the contents of this release's scripts folder into that folder. Merge the lib folder. Do not nest scripts inside scripts or replace your entire library.
3. Leave the tc_ filenames unchanged. They preserve the VISE script and storage identities. Do not load two copies. If upgrading, keep your existing optional tc_catalog.png, lib/tc_photos.luau and tc_photos folder together. Fresh installs show original category illustrations.
4. Start in free roam, open the phone and find the miniature folder named **Leonida Local**. If missing, check vise.log for the Leonida Local 1.0.0-rc.6 registration and verify the seven files against SHA256SUMS.txt. The game phone needs a free app slot.

## Using the apps

Use the D-pad, A and B. Back returns to your last selection. In a sorted list, Left and Right change the order. On a listing they browse the results.

- **Properties** — browse Palm & Key. Inspect access information before buying. Follow the entrance GPS and approach on foot. Approach the center of an owned doorway on foot in free roam. Let the panels swing, then walk through. If you catch on a door frame, back up and square up to the opening. At eight supported entrances, if the panel stays closed, keep moving straight toward it or select Use Key for a short assisted crossing. If the doorway is loading, stay near it until the prompt clears. At Hamlet Cottage you can select Walk Outside just inside the open door. The Leaf Links sale point is at the driveway. Access varies with the building and story. Some listings only provide parking.
- **Motors** — choose a model and a garage. At a property, stand on clear pavement to mark a delivery spot. Allow room around the car. Mark a spot before enabling persistent parking. A saved reservation without a marked spot stays inactive until you mark one. Vehicles and properties are shared by both story characters.
- **Work** — choose a shift and follow the GPS. Finish the handoffs to earn pay. Work locker manages uniforms. Longer field routes quote travel at dispatch.
- **RydeMe** — use a four-door car with a free passenger seat. Choose a local or statewide shift.
- **Businesses** — complete the required shifts and review costs before purchasing. Visit the shop counter to hire, restock, upgrade and collect. A full safe or empty shelf can pause trading.
- **Money** — track a savings goal and review activity. BuckMe is shared. Jobs, business books, goals and receipts follow the character. Only the original buyer can get an eligible refund. During an active shift, shortcuts may return to its controls.

## Safeguards in RC6

Leave a home before releasing it. Wait until a delivered car has despawned and any pending delivery has resolved before requesting a return. A matching car near the bay, a mission or a blocked landing can prevent delivery. Move away from the spot on foot and use a clear outdoor bay.

If the phone loses its display, let it close and reopen it. If an outfit read fails, try again after the character finishes changing. Finish a shift or drop-off with the same character and give an active save time to finish. An unresolved payment needs review even if other apps remain usable.

## Recovery

Save after significant purchases. If a transaction needs review, stop making purchases and keep both the save and VISE data. Do not retry a debit or clear a pending record. Avoid mixing old saves with newer mod records. If the phone gets stuck, close the game before reloading the scripts.

To remove, close the game, move only the seven listed scripts and images out of the watched folder, then restore any files you replaced from backup. Preserve .data. Removing scripts does not reverse a purchase. To rewind purchases, use the matching game and mod backups together.

## Credits and scope

[VISE](https://github.com/letilav0/VISE) supplies the runtime, phone and standard helper libraries. The game supplies the world, models, characters and native systems. The scripts and illustrated phone artwork are part of tcat's AIO. No other mod is loaded to provide gameplay.

[LeonidaPedia](https://www.leonidapedia.wiki/downloads/game-data) was a reference for build 1.0.2.1 model identifiers, names, speed ratings and map locations. The release does not contain the database, descriptions, game images or raw exports. Earlier prototypes consulted Homestead and Palmshift. This edition uses our VISE approach tests, interior samples and live entity checks. It includes neither project's code, tables, installer or artwork. Existing model and storage keys preserve compatibility with earlier AIO saves.

No affiliation with Rockstar Games, Take-Two or other mod authors. Third-party names belong to their respective owners.

portwatch-verify-a4frnkzotcwp