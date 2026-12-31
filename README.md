# FEP

A game made with [Godot](https://godotengine.org/) 4.8. "FEP" is a working title.

## Run the game

1. Download **Godot 4.8** (the standard version, not .NET) from the [Godot 4.8 download page](https://godotengine.org/download/archive/4.8-stable/). Unzip it. There is nothing to install.
2. Get this project: on GitHub choose **Code > Download ZIP** and unzip it, or run `git clone https://github.com/EvanLindsay0/FEP.git`.
3. Open Godot, choose **Import**, and select the `project.godot` file in this folder.
4. Press **F5** (**Cmd+B** on a Mac) to play. Press **Start battle** on the title screen.

## Play the battle

Knock out all three wild creatures to win. You lose if all three of yours are knocked out.

| To do this | Mouse | Keyboard |
| --- | --- | --- |
| Look at a creature or square | Point at it | Arrow keys |
| Choose a creature, square, move or target | Left click | Enter or Space |
| Go back, including undoing a walk | Right click | Esc |
| End your turn early | **End turn** button | E |

On your turn, choose a creature, choose a blue square to walk to, then choose a move and a target. Before you commit, the box at the bottom shows the damage, the chance to hit and what the target will strike back with. Choose an enemy to see how far it can reach.

- **Springs** heal 5 Hit Points and **steam vents** take 6, in the Other Phase. Vents go off every second round and have an orange outline on those rounds.
- **Thickets** are slow to enter but make a creature harder to hit.
- A creature at 0 Hit Points stays where it fell. Mossfawn's **Rouse** brings it back.

## Change the battle

You can change all of this in Godot without writing code. Double-click a file in the FileSystem panel, edit the values in the Inspector, and save.

| To change | Open |
| --- | --- |
| Experience amounts, critical damage, how strong revives are | `data/battle_tuning.tres` |
| A creature's stats, movement or moves | `data/species/` |
| A move's power, accuracy or range | `data/moves/` |
| What a kind of square does | `data/terrain/` |
| The map, and who starts where | `data/maps/first_battle.tres` |
| The placeholder pictures | Replace the PNG files in `assets/placeholder/`, keeping their names |

## What is where

| Path | What it holds |
| --- | --- |
| `project.godot` | Project settings, such as the window size |
| `scenes/` | Scenes: the screens and objects you edit visually in Godot |
| `data/` | Creatures, moves, terrain, maps and battle numbers |
| `scripts/data/` | What each kind of data file contains |
| `scripts/battle/` | The battle rules and the enemy's decisions, with no graphics |
| `scripts/ui/` | The battle screen: input, drawing and playing back what happens |
| `assets/` | Pictures and the font ([Departure Mono](https://departuremono.com/), SIL Open Font License) |
| `tests/` | Checks for the battle rules |

The game draws at 640x360 and scales up by whole numbers, so pixel art stays sharp at 720p, 1080p, 1440p and 4K.

## Check the battle rules

After changing a script in `scripts/battle/`, run this in the project folder (use the path to your Godot program if `godot` is not found). It should end with 0 failed and 0 errors.

```
godot --headless --import
godot --headless -s tests/run_tests.gd
```
