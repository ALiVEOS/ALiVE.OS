<p align="center">
    <img src="https://raw.githubusercontent.com/ALiVEOS/ALiVE.OS/master/images/alive_logo_large.png" width="600">
</p>

<h2 align="center">ALiVE 3</h2>

<p align="center">ALiVE 3 is on the <a href="https://steamcommunity.com/sharedfiles/filedetails/?id=2791077612">Development Version</a> Workshop item. The <a href="https://steamcommunity.com/sharedfiles/filedetails/?id=620260972">main ALiVE item</a> has 2.2.0.</p>

<p align="center">
    <a href="https://steamcommunity.com/sharedfiles/filedetails/?id=620260972">
        <img src="https://img.shields.io/badge/Steam%20Workshop-ALiVE-1b2838.svg" alt="ALiVE on the Steam Workshop">
    </a>
    <a href="https://steamcommunity.com/sharedfiles/filedetails/?id=2791077612">
        <img src="https://img.shields.io/steam/update-date/2791077612?label=dev%20build" alt="ALiVE dev build">
    </a>
    <a href="https://www.alivemod.com/alive3/">
        <img src="https://img.shields.io/badge/ALiVE-Docs-orange.svg" alt="ALiVE Docs">
    </a>
    <a href="https://www.alivemod.com/warroom/">
        <img src="https://img.shields.io/badge/ALiVE-War%20Room-orange.svg" alt="ALiVE War Room">
    </a>
    <a href="https://discord.gg/KkacXFx">
        <img src="https://img.shields.io/badge/Discord-ALiVE-5865F2.svg" alt="ALiVE Discord">
    </a>
    <a href="https://github.com/ALiVEOS/ALiVE.OS/issues">
        <img src="https://img.shields.io/github/issues/ALiVEOS/ALiVE.OS.svg?maxAge=2592000" alt="ALiVE Issues">
    </a>
    <a href="https://github.com/ALiVEOS/ALiVE.OS/blob/master/LICENSE.txt">
        <img src="https://img.shields.io/badge/licence-all%20rights%20reserved-lightgrey.svg" alt="ALiVE Licence">
    </a>
</p>

<p align="center">
    <sup><strong>Requires the latest version of <a href="https://github.com/CBATeam/CBA_A3/releases">CBA A3</a>.</strong></sup>
</p>


Built by Arma community veterans, the **Advanced Light Infantry Virtual Environment (ALiVE)** is an easy to use modular mission framework for Arma 3. Its editor modules give players and mission makers everything they need to run realistic military operations up to company level, almost anywhere: command, combat support, service support and logistics.

### Main Features

- **Virtual Profile System:** thousands of units operate across the map with little effect on performance. Virtual groups keep moving, fighting and holding ground, and spawn into the world when players come near.
- **[AI Commanders](https://www.alivemod.com/alive3/mil_opcom.htm):** weigh friendly and enemy strength and send forces after key objectives. They can dig in, lay minefields and time attacks with artillery.
- **[Air operations](https://www.alivemod.com/alive3/mil_ato.htm):** an air commander flies patrols, strikes, reconnaissance and air defence, and players can ask for [close air support](https://www.alivemod.com/alive3/sup_cas.htm).
- **[Support](https://www.alivemod.com/alive3/sup_combatsupport.htm):** artillery, transport helicopters with medevac, and [ground transport](https://www.alivemod.com/alive3/sup_ground.htm), ordered from the tablet.
- **[Logistics](https://www.alivemod.com/alive3/sup_logistics_hub.htm):** supply hubs, resupply requests, player-built [FOBs](https://www.alivemod.com/alive3/sup_fob.htm) and [rally points](https://www.alivemod.com/alive3/sup_rally.htm).
- **[Fieldworks](https://www.alivemod.com/alive3/mil_fieldworks.htm) and [IEDs](https://www.alivemod.com/alive3/mil_ied.htm):** dig trenches, and face IEDs, including FPV and dropper drones.
- **[Civilians](https://www.alivemod.com/alive3/amb_civ_population.htm):** win them round with aid, question them, and see towns turn against a side that wrecks their homes.
- **[Command tablet](https://www.alivemod.com/alive3/mil_c2istar.htm):** tasks, intelligence and orders for the AI Commander, with up to two deputies.
- **[ORBAT Creator](https://www.alivemod.com/alive3/sys_orbatcreator.htm):** build your own faction and export it as a mod.
- **[Zeus](https://www.alivemod.com/alive3/sys_zeus.htm) and [Quick Start](https://www.alivemod.com/alive3/sys_quickstart.htm):** ALiVE modules in Zeus, and a fast way to get a mission running.
- **Included missions:** co-op scenarios and single player showcases come with the mod, some for Creator DLC terrains.
- **Persistence:** campaigns are saved on the machine running the mission, with no database to install.
- **Terrain indexes:** ALiVE ships with indexes of military and civilian sites for more than 200 terrains, and the Map Indexer can make one for any other.

<p align="center">
    <img src="https://www.alivemod.com/redesign/img/docs-livemap.webp" width="49%" alt="The War Room live map">
    <img src="https://www.alivemod.com/redesign/img/docs-air-v2.webp" width="49%" alt="ALiVE air operations">
</p>

### Tools on alivemod.com

- **[War Room](https://www.alivemod.com/warroom/):** your group's servers, a live map of running operations, replays, Server Health, and orders for AI groups.
- **[Mission Builder](https://www.alivemod.com/alive3/mission_builder.htm):** plan a mission on the map and export it for Eden.
- **[Server Browser](https://www.alivemod.com/warroom/):** find an ALiVE server and join it.
- **[Terrain Indexer](https://www.alivemod.com/alive3/sys_indexer.htm):** index a terrain so ALiVE knows its places, then [submit it](https://www.alivemod.com/alive3/submit_terrain.htm) for everyone.
- **[Documentation](https://www.alivemod.com/alive3/):** how every part of ALiVE works, with an [FAQ](https://www.alivemod.com/alive3/faq.htm), in 7 languages.

### Installation

- **Players:** for ALiVE 3, subscribe to the [ALiVE Development Version](https://steamcommunity.com/sharedfiles/filedetails/?id=2791077612) and CBA_A3 on the Steam Workshop and load both in the Arma 3 Launcher. For a manual install, use `-mod=@CBA_A3;@ALiVE`.
- **Dedicated servers:** use `-mod=@CBA_A3;@ALiVE`. To report to the War Room, also load the War Room server mod with `-serverMod=@alive_wr` (see the [War Room docs](https://www.alivemod.com/alive3/warroom_servers.htm)).
- **Fixes:** new fixes go to the Development Version first.
- Check [mod conflicts](https://www.alivemod.com/alive3/mod_conflicts.htm) if something behaves oddly alongside other mods.

#### Coming from ALiVE 2

- Saving is local now. A mission that was set to save to the cloud saves on the host instead.
- The old `@ALiVEServer` mod is no longer used.
- The War Room uses the server mod `@alive_wr`.
- New Virtual AI System modules start with an Active Limiter of 50 groups. Missions already saved keep their value.

#### Content for other mods and CDLC
ALiVE ships support for some mods and Creator DLC in its `addons` folder. Each part loads only when the mod it needs is loaded too, and is skipped quietly otherwise, so there is nothing to copy in or out:

| Addon | Loads when this is loaded | Adds |
|---|---|---|
| `composition_vn` | S.O.G. Prairie Fire | Jungle military compositions for camps, field HQs and outposts |
| `composition_spe` | Spearhead 1944 | Bocage military and guerrilla compositions |
| `composition_cup` | CUP Terrains Core | Desert, Woodland and Pacific compositions built from CUP objects |
| `composition_lst` | [LST Mk.2](https://steamcommunity.com/sharedfiles/filedetails/?id=3840314262) by Snowkinger | Three landing ship compositions (beached and unloading, offshore with boats alongside, forward base on deck) under Marine, Large in the Custom Military Objective picker |
| `compatibility_gm` | Global Mobilization | ALiVE factions and groups for Global Mobilization units |
| `compatibility_wbk` | WebKnight's Zombies and Creatures | Zombie groups for its WBK Zombies faction, so Military Placement and the AI Commander can field it |

Without the mod, the server log shows a line like `Skipped loading of addon 'ALiVE_composition_vn' as required addon 'loadorder_f_vietnam' is not present`. That is expected and not an error.

The S.O.G., Spearhead, CUP and Global Mobilization parts used to live in the `optional` folder and had to be copied into `addons` by hand. In `@ALiVE` the update replaces those copies, since the files have the same names. If you copied any of them into another mod folder, delete them there, or the old ungated copy loads alongside the new one.

#### Optional addons
The `optional` folder now holds only server-side choices that change behaviour, so they stay opt-in. Copy one into `@ALiVE\addons` on the dedicated server to use it:

- `sys_data_auto` adds the Data module on a dedicated server for missions that don't place one
- `sys_data_auto_perfmon` does the same with player statistics off and performance monitoring on

### Help
There are several entries in the Field Manual which will guide you through interacting with key in game ALiVE features.

- By default, ALiVE uses the **App Key** to open the ALiVE interaction menu.  The app (menu) key is next to your right Ctrl key. If you do not have an app key or wish to use a different binding, you can remap it in the mods keybinding menu once in game. 
- Some support and command menus open only for players carrying an access item, a **Laser Designator** by default. Mission makers can change the list on each module.
- For Advanced Markers, access the map and press **CTRL ALT LMB** to place or edit a marker. Press **CTRL ALT RMB** to delete a marker.

For full instructions see the documentation at https://www.alivemod.com/alive3/

Join us on Discord: https://discord.gg/KkacXFx

### Contributing

If you are reporting a bug, requesting a feature or thinking about a pull request, please read [CONTRIBUTING.md](CONTRIBUTING.md) first. A bug report with an RPT log attached is the fastest route to a fix.

### How It Works
ALiVE is complex but not complicated. Each module is standalone but they can be synchronised to each other to create different scenarios. The modules work independently but will use data derived from another module if it is synchronised. This layered approach provides a high degree of flexibility and allows you to build custom scenarios quickly.

Everything starts with the Placement modules. These modules fulfill two important functions: they identify a list of military and civilian objectives or areas of importance across the map and secondly, they place the AI groups. There are several module parameters for customising the type of objectives and also the shape and size of the AI forces. Refer to the Military and Civilian Placement Module pages for further details on these.

The objectives come from a terrain index: a survey of the map's buildings, roads and open ground that ships with ALiVE for more than 200 terrains. On a terrain without one, placement and the AI Commanders have little to work from, and the startup screen says so. The Map Indexer module can make an index for any terrain, and indexes made by the community are added to ALiVE.

If an AI Commander is placed, it will take command of all available AI forces of its faction. However, it needs to know where its objectives are and this is simply done by synchronising it to one or more Placements Modules.  So for example you could place an OPFOR Military Placement module to occupy an area of the map then sync a BLUFOR AI Commander to it so it knows to attack those objectives.

Using different combinations of modules it is possible to quickly create a huge range of scenarios, from massive tank battles to intense urban counter insurgency. The best way is to experiment!

### Licence

ALiVE is free to play, but it is not open source. All rights belong to the ALiVE Mod Team.

- You may use ALiVE to play, host servers and make missions, and share missions that list ALiVE as a required mod.
- You may not re-upload ALiVE (including builds made from this repository), port or repackage any part of it into other mods, or make money from it, without the team's written permission.
- Pull requests, terrain indexes and other contributions pass to the ALiVE Mod Team, and contributors are credited.

Full terms: [LICENSE.txt](LICENSE.txt).
