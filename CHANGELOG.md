# tcat's AIO

## v1.0.0-rc.6

Back up your story saves and VISE scripts together, including the hidden .data folder. Purchases spend story funds. Keep the original filenames and storage keys. This update requires VISE and its standard helpers. The separate Progression, Ranks, Speedometer and Bank plugins are outside this release.

- Motors checks the driver, bay and surrounding traffic before creating a vehicle. It verifies the vehicle at the marker and refuses returns while a delivery is active or unresolved.
- Properties checks interior access before releasing a home and checks both ends of an elevator trip. Pets can retry a missing floor while the scene loads.
- Wardrobe keeps a saved look through incomplete reads. Each character gets an independent uniform recovery check.
- Phone actions wait for the visible screen. A failed handoff has a timeout.
- Work and RydeMe retain confirmed completions while a story save temporarily blocks payment. They never retry an uncertain credit.
- A shop payment that needs review stays locked. The other records remain accessible. Business deliveries preserve elapsed trading time through the next save.

See the earlier notes for known entrance limitations. Report any stuck payment with the name of the app, character and action. Do not share saves or personal data publicly.

## v1.0.0-rc.5

The phone folder, launcher label and notifications now say **Leonida Local**. The repository and release archives retain the name **tcat's AIO**. The new artwork is included. Copy both the script and the texture when upgrading.

The six apps, RC4 door behavior, ownership records, vehicle reservations and storage keys are unchanged. Back up your game saves and VISE scripts, including the hidden .data folder, before installing. Purchases spend story funds.

The updated phone passed offline checks with and without optional artwork. See the RC4 notes below for the live entrance tests and known limitations.

## v1.0.0-rc.4

Release candidate for GTA VI Story 1.0.2.1 with VISE 0.6. No other mod or extra download is needed.

### Native doors since RC3

- Eight owned entrances now request a temporary change to the specific lock, bar or stuck state blocking each panel. The game controls door motion and walking. The script releases its requests on departure. Only the measured front panels receive bar or stuck requests. No general door unlock or change to other properties is included.
- At Star Island and Leaf Links the script restores the lock first so the panels have time to close before the stuck state returns. The previous assisted crossing remains available if a supported panel stays shut. A locked side door or wall is never an alternate route.
- Entrance GPS points at Belville and Hamlet now line up with the opening. Approach the center of the opening. A diagonal approach can catch on a door frame, especially at Belville and Hamlet. The two Southside panels open to different angles. Do not expect every panel to move the same distance.
- Back up story saves and VISE data together. Purchases affect story funds. This update retains existing ownership and parking data.

### Entrance changes included from RC3

- At eight owned front entrances, walk straight toward the doorway to enter or leave. Doors that open normally still use game movement. For a blocked panel, the mod can move you across a short, checked gap. You may notice a step in position while the panel stays closed. Use Key remains available.
- At Capri and the other measured crossings, the mod requests collision data on approach. One press of Use Key allows up to 2.4 seconds for missing landing data. Moving away cancels the request. If it times out, wait for the area to load and try again.
- Hamlet Cottage now routes to the porch. If walking out is awkward, use Walk Outside from inside the open front door.
- These changes keep the same property, vehicle and save identifiers. Back up story saves and VISE data together before updating. Purchases spend story funds.

### Included from RC2

- Rebuilt access around the front approaches and room samples from our VISE tests at 13 residences. Automatic key requests are limited to 20 door and gate identifiers. Side and rear doors may stay locked. Eight residences have a measured Use Key crossing.
- Mark your own clear outdoor spot in Properties before reserving a car. A previously marked spot is retained. Preset parking coordinates are gone.
- Some asking prices have changed. Property IDs, vehicle registrations and stored purchase receipts are unchanged. Eligible returns use the recorded payment.

### What's included

- A single phone folder holds Properties, Motors, Work, RydeMe, Businesses and Money. Dark app pages keep your previous selection when you go back.
- Palm & Key lists homes, garages and parking. Redline offers 152 vehicles. The portfolio has 26 locations in total, including parking-only sites.
- Take local jobs, run county assignments or drive passengers. Businesses have staff, stock, supply routes, upgrades and profit collection.
- Use Money to review receipts, track a savings goal and check business performance.
- The portable package includes illustrated categories. Existing optional photo libraries can stay in place.

### Before testing

Back up story saves and VISE data together. Purchases affect story funds. During a shift the Businesses and Money shortcuts may show shift controls. The existing identifiers keep our previous test saves compatible. Do not run a second copy. This is an independent project and does not read or migrate other developers' property mods.

### Known limitations

- A building listing does not guarantee every interior is accessible. The Pegassi elevator remains experimental. At 10th Ave, particular camera angles have caused intermittent frame drops.
- County travel pay and business costs are still being tuned. Long-distance traffic and real pickup times need more samples.
- Automated live tests on an isolated Windows VODKA session verified walking in and out of all eight previously blocked entrances without the assisted crossing. They used simulated input, temporary ownership where needed and interior IDs. Visual transitions and secondary doors still need player feedback. RC2 covered 13 entrances, parking and two restarts. Offline clean installation, upgrade and missing-artwork tests passed. Other builds and compatibility layers are unverified.

### Reporting problems

Include the affected app, game and VISE versions, compatibility layer, whether this is a clean install or an upgrade, and the steps to reproduce. Redact personal paths from log excerpts. Do not post saves, the .data folder or account credentials.
