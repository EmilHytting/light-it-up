# HUD Status

## Relevante filer
- `player.gd`
- `inventory_component.gd`
- `ui/player_hud.gd`
- `ui/inventory_panel.gd`
- `ui/inventory.gd`
- `ui/character_section.gd`
- `ui/player_hud.tscn`

## Det virker nu
- Player HUD viser health bar, stamina bar, ammo og money.
- Health- og stamina-labels er skjult paa HUD, saa kun bars vises.
- Inventory kan aabnes/lukkes fra HUD.
- Inventory er delt op i:
  - `InventoryPanel` som wrapper
  - `InventoryView` som selve grid/listen
- CharacterSection kan vises fra inventory.
- Inventory bruger faste slots i stedet for kompakt liste.
- Items kan flyttes mellem inventory-slots ved drag/drop.
- Equipment kan flyttes mellem inventory og character equipment slots.
- Inventory status viser nu:
  - `Health 100%`
  - `Stamina 100%`
  - `Hunger 100%`
  - `Hydration 100%`
- Equipped preview i HUD kan vise aktivt item-ikon.
- Mouse-look paa player virker igen via `CameraSocket`.

## Det mangler stadig
- Rigtig gameplay-logik for `Hunger`.
- Rigtig gameplay-logik for `Hydration`.
- Decay over tid for hunger/hydration.
- Items der kan genskabe hunger/hydration.
- Et mere bevidst visual design for inventory status-blokken.
- Mere tydelig aktiv-slot feedback i HUD.
- Bedre equipped preview:
  - fallback for flere vaabentyper
  - ikoner for flere item-typer
- Et rigtigt corner weapon widget hvis vi vil vaek fra de nuvaerende bokse.
- Endelig layout-pass paa `InventoryPanel` og `CharacterSection`.

## Kendte ting der skal fixes eller ryddes op
- `EquippedSlot`/`EqiupedSlot` stavning er blandet.
  - Standardiser navnet til `EquippedSlot` senere.
- `player_hud.gd` har mange fallback-node-paths.
  - Naar scenerne er stabile, boer de ryddes op.
- `player.gd` bruger stadig baade inventory-state og combat-state i samme script.
  - Pa sigt boer noget af det flyttes ud i mindre komponenter.
- HUD og inventory visuals er stadig lidt blandet mellem gammel og ny struktur.
- `food` og `water` starter bare paa max i `player.gd`.
  - De er ikke koblet til survival-system endnu.
- Equipped preview viser aktivt slot ud fra HUD-state.
  - Det virker til pistol/fists nu, men boer senere laese mere generelt item-data.

## Nuværende HUD-struktur
- Top venstre:
  - Health bar
  - Stamina bar
  - Money
- Nederst:
  - Ammo
  - Slot-visning
  - Equipped preview-slot
- Inventory:
  - Header
  - Status bars
  - Grid slots
  - Character/gear adgang

## Næste gode opgaver
1. Standardiser node-navne i HUD og inventory.
2. Lav rigtig `Hunger` og `Hydration` gameplay-logik.
3. Giv status-blokken bedre spacing, labels og ikonografi.
4. Giv `EquippedSlot` et rent final layout i HUD.
5. Lav bedre weapon widget i hjørnet hvis det stadig oenskes.
6. Ryd fallback-paths op i scripts naar scene-træet er fast.

## Hurtig huskeliste
- HUD skal vaere simpel under gameplay.
- Inventory maa gerne vise flere detaljer og procenter.
- Samme player-data boer genbruges i baade HUD og inventory.
- Undgaa at lave dobbelt logik for health/stamina/food/water.
