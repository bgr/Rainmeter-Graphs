[Variables]
; Line or Histogram
GraphMeter=Line
; The width in pixels is also the length of the history in seconds
GraphW=50
GraphH=50
GraphWPad=4
GraphHPad=4
GraphCornerRadius=4

; Colors are R,G,B,Alpha
GraphColor=255,255,255,160
GraphBackground=80,80,80,100
TextColor=170,170,170,255
TextBackground=30,30,30,64
; Marks the time under the mouse on all graphs
TimeLineColor=255,255,255,16
TextFont=Segoe UI
TextSize=9

CpuColumns=6
; Graphs fade with the current usage of the core: CpuIdleOpacity up to CpuIdleUsage, then linearly to full opacity at
; CpuBusyUsage. The background is invisible up to CpuBackgroundUsage and also reaches full opacity at CpuBusyUsage.
; All are percentages, CpuBusyUsage has to be higher than the other two usages.
CpuIdleOpacity=10
CpuIdleUsage=40
CpuBackgroundUsage=40
CpuBusyUsage=70
; Of all graphs while the mouse is on one of them, in percent
CpuHoverOpacity=63
; A graph lights up at once when the usage rises by this much, smaller changes have less effect so that it doesn't flicker
CpuJumpUsage=50
; Time constant of the fade out in seconds, a drop from 100% to idle fades for about 3 times as long
CpuFadeOutTime=5
; Processors drawn in the E-core colors, numbered from 0 like in Task Manager, e.g. 16-23 or 4-7,12-15
CpuECores=
CpuECoreColor=220,255,220,160
CpuECoreBackground=50,80,50,100
