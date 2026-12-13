WORLD AND CONTROLLER UPDATE
Godot 4. Import project.godot.
Pits: 2/3/4 per world; falling costs 25 HP (shield may reduce damage) and returns to last safe ground.
Timed spike, flame and arcane traps have orange warnings. Enemies attempt to jump gaps and recover if they fall.
Controller defaults: left stick/D-pad move, south jump, west attack, east dash, north hammer, RB lightning, Back retry, Start settings.
Settings > Controls: choose action and press keyboard/mouse or controller button/axis. Keyboard and controller bindings coexist. Escape always opens settings or cancels capture. Controller UI uses standard Godot navigation.
Animation: acceleration, smoothed tilt/stretch, distinct airborne poses reused from existing artwork. No new hand-drawn frames.
Runtime testing not performed. Test gap crossing, trap damage, controller navigation/rebinding and settings persistence.
