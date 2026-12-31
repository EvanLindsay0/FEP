# FEP

A game made with [Godot](https://godotengine.org/) 4.8. "FEP" is a working title.

## Run the game

1. Download **Godot 4.8** (the standard version, not .NET) from the [Godot 4.8 download page](https://godotengine.org/download/archive/4.8-stable/). Unzip it. There is nothing to install.
2. Get this project: on GitHub choose **Code > Download ZIP** and unzip it, or run `git clone https://github.com/EvanLindsay0/FEP.git`.
3. Open Godot, choose **Import**, and select the `project.godot` file in this folder.
4. Press **F5** (**Cmd+B** on a Mac) to play. You should see a title screen. Press **Esc** to quit.

## What is where

| Path | What it holds |
| --- | --- |
| `project.godot` | Project settings, such as the window size |
| `scenes/` | Scenes: the screens and objects you edit visually in Godot |
| `scripts/` | Code, written in GDScript |

The game draws at 640x360 and scales up by whole numbers, so pixel art stays sharp at 720p, 1080p, 1440p and 4K.
