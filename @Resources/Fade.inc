[TimerFade]
Measure=ActionTimer
; More frames than fit between two updates, Fade.lua stops the timer
ActionList1=Repeat Step, 15, 140
Step=[!CommandMeasure ScriptFade "Step()"]
