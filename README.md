# FEP

A game made with [Godot](https://godotengine.org/) 4.8. "FEP" is a working title.

## Run the game

1. Download **Godot 4.8** (the standard version, not .NET) from the [Godot 4.8 download page](https://godotengine.org/download/archive/4.8-stable/). Unzip it. There is nothing to install.
2. Get this project: on GitHub choose **Code > Download ZIP** and unzip it, or run `git clone https://github.com/EvanLindsay0/FEP.git`.
3. Open Godot, choose **Import**, and select the `project.godot` file in this folder.
4. Press **F5** (**Cmd+B** on a Mac) to play. Press **New game** to start the prologue.

## Play the prologue

You meet the Hero, choose one of three creatures and fight a short first battle with it. Click or press Enter to move the conversation on, or Esc to skip it. The game saves when you choose your creature, and **Continue** on the title screen picks up from there.

After that you can fight the wild creatures in the meadow as often as you like. As many of them turn up as you have creatures fighting, up to three.

## Play a battle

Knock out all the wild creatures to win. You lose if all of yours are knocked out.

| To do this | Mouse | Keyboard |
| --- | --- | --- |
| Look at a creature or square | Point at it | Arrow keys |
| Choose a creature, square, move or target | Left click | Enter or Space |
| Go back, including undoing a walk | Right click | Esc |
| End your turn early | **End turn** button | E |
| Skip a battle scene | Click anywhere | Enter or Esc |
| Turn battle scenes off or on | **Battle scenes** button | B |

On your turn, choose a creature, choose a blue square to walk to, then choose a move and a target. Before you commit, the box on the right shows the damage, the chance to hit and what the target will strike back with. Choose an enemy to see how far it can reach.

- **Types:** Water is strong against Fire, Fire against Grass, and Grass against Water. Light and Dark are strong against each other. A strong hit does 1.5 times the damage and a weak one does half. When you point at a move, the enemies it can reach are marked **Strong** or **Weak**.
- A creature using a move of its own type does 1.25 times the damage.
- The yellow part of an enemy's health bar is what your attack would take off.
- **Springs** heal 5 Hit Points and **steam vents** take 6, in the Other Phase. Vents go off every second round and have an orange outline on those rounds.
- **Thickets** are slow to enter but make a creature harder to hit.
- A creature at 0 Hit Points stays where it fell. Mossfawn's **Rouse** brings it back.

## Build a team

- After you win in the meadow, the wild creatures you knocked out may ask to join you. You can welcome them or turn them down.
- The stronger your creature is compared with the wild one it knocks out, the higher the chance. Strength is level plus all stats. When you aim an attack, the box on the right shows the chance.
- On the **Choose your team** screen, click a creature to put it in your team or take it out. Up to three can fight. The rest wait for you.
- Your creatures, levels and experience are saved after every battle, won or lost, and everyone is healed. If you leave a battle early, nothing from it is kept.
- **Continue** on the title screen brings your team back. **New game** starts over.

The save is a file called `team.json`. In Godot, choose **Project > Open User Data Folder** to find it. It holds the stats of creatures you already have, so start a new game to see changes you make to starting stats.

## Change the story

Everything people say is in `data/story/`. Double-click a file in Godot and edit **Script Text** in the Inspector. Each line is one click in the game:

| Write | To get |
| --- | --- |
| `hero: Hello.` | Someone speaking. The name is a file in `data/characters/` |
| `The river is quiet.` | Narration |
| `{hero}` or `{starter}` | The Hero's name, or the name of the creature the player chose |
| `[backdrop village]` | A backdrop from `assets/backdrops/` |
| `[enter keeper]`, `[leave keeper]` | Someone's portrait appearing or going away. The Hero stands on the left, everyone else on the right |
| `[show duskflit]`, `[show starter]`, `[hide]` | A creature from `data/species/` appearing on the right, or going away |
| `# text` | A note to yourself that the game ignores |

To rename the Hero everywhere, change **Display Name** in `data/characters/hero.tres`. To change which creatures the player can choose from, open `scenes/prologue.tscn`, click the **Prologue** node and edit **Starters**.

## Change the battle

You can change all of this in Godot without writing code. Double-click a file in the FileSystem panel, edit the values in the Inspector, and save.

| To change | Open |
| --- | --- |
| Experience amounts, critical damage, type effectiveness, how strong revives are | `data/battle_tuning.tres` |
| How likely wild creatures are to ask to join | The Recruiting part of `data/battle_tuning.tres` |
| Which type is strong against which | `data/types/` |
| A creature's type, stats, movement, moves or description | `data/species/` |
| A move's type, power, accuracy or range | `data/moves/` |
| What a kind of square does | `data/terrain/` |
| The map, who starts where, and which enemies can join | `data/maps/prologue.tres` and `data/maps/first_battle.tres` |

## Change the pictures

All the pictures except the Hero, Siltpaw, Kindlewren and Mossfawn are placeholders. To change one, save yours over the old file with the same name, then go back to Godot. Nothing else needs changing.

| Picture | File | Size in pixels |
| --- | --- | --- |
| A creature | `assets/creatures/<name>/idle.png` | 1024 x 1024 |
| The Hero beside the map | `assets/hero/battle.png` | 768 x 1152 |
| The Hero in conversations | The same file, `assets/hero/battle.png` | 768 x 1152 |
| The Pactkeeper | `assets/characters/pactkeeper/portrait.png` | 768 x 1152 |
| The meadow, and the village by day and in the dark | `assets/backdrops/` | 1600 x 900 |
| Ground, rocks and other squares | `assets/terrain/` | Square |

Draw a creature facing right, on a transparent background, with no shadow. Centre it, with its feet 942 pixels from the top. Enemies are flipped to face left for you.

Each creature only needs `idle.png`. You can add any of these beside it, at the same size, and the game will use them:

- `attack.png`: striking
- `hurt.png`: being hit
- `down.png`: knocked out, lying on the ground
- `map.png`: a simpler version for the small map squares

## What is where

| Path | What it holds |
| --- | --- |
| `project.godot` | Project settings, such as the window size |
| `scenes/` | Scenes: the screens and objects you edit visually in Godot |
| `data/` | Story text, characters, creatures, types, moves, terrain, maps and battle numbers |
| `scripts/data/` | What each kind of data file contains |
| `scripts/battle/` | The battle rules and the enemy's decisions, with no graphics |
| `scripts/story/` | The prologue, and reading the story files |
| `scripts/team/` | The player's creatures, and saving them |
| `scripts/ui/` | The battle, story and team screens: input, drawing and playing back what happens |
| `assets/` | Pictures and the font ([Alegreya Sans](https://github.com/huertatipografica/Alegreya-Sans), SIL Open Font License) |
| `tests/` | Checks for the battle rules |

The game is laid out at 1280x720 and scales to fit the window.

## Check the battle rules

After changing a script in `scripts/battle/` or `scripts/team/`, run this in the project folder (use the path to your Godot program if `godot` is not found). It should end with 0 failed and 0 errors.

```
godot --headless --import
godot --headless -s tests/run_tests.gd
```
