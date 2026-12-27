extends RefCounted
# In an orthographic view an object H metres above focus can still enter
# the *bottom* pixel at depth (H + zoom/2*cos(pitch))/sin(pitch).
# The guild ridge is 16 m above the square. At 26°/16 that is >51 m.
# Offset the whole depth interval, never the projected scale or aim point.
const EYE := 54.0
const EXTRA := EYE - 22.0
