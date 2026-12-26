[Variables]
; Line or Histogram
GraphMeter=Line
; Width of a CPU graph, wider graphs span several columns. The width of a graph in pixels is also the length of its history
; in seconds.
ColumnW=50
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
; The glow behind the text on hover, GlowBlur is in pixels
GlowColor=0,0,0,255
GlowBlur=3
; Shadow 1 px below the graph lines, and 1 px around the values that are always visible. They don't fade, so that idle
; graphs are visible on a light desktop.
GraphShadowColor=0,0,0,120
ValueShadowColor=0,0,0,100
TextFont=Segoe UI
TextSize=9
; The current value next to a graph while the mouse is outside of the skin
ValueTextSize=8

; Graphs fade with the current usage: GraphIdleOpacity up to <skin>IdleUsage, then linearly to full opacity at
; <skin>BusyUsage. The background is invisible up to <skin>BackgroundUsage and also reaches full opacity at
; <skin>BusyUsage. All are percentages, <skin>BusyUsage has to be higher than the other two usages.
GraphIdleOpacity=10
; Of the values next to the graphs, small text needs more to be readable
ValueIdleOpacity=40
; Of all graphs of a skin while the mouse is on one of them
GraphHoverOpacity=63

CpuColumns=6
CpuIdleUsage=40
CpuBackgroundUsage=40
CpuBusyUsage=70
; A graph lights up at once when the usage rises by this much, smaller changes have less effect so that it doesn't flicker
CpuJumpUsage=50
; Time constant of the fade out in seconds, a drop from 100% to idle fades for about 3 times as long
CpuFadeOutTime=5
; Processors drawn in the E-core colors, numbered from 0 like in Task Manager, e.g. 16-23 or 4-7,12-15
CpuECores=
CpuECoreColor=220,255,220,160
CpuECoreBackground=50,80,50,100

; 1 shows the graph, 0 hides it. Both are in percent of the RAM size.
RamShowCommit=1
RamShowPhysical=0
RamIdleUsage=85
RamBackgroundUsage=85
RamBusyUsage=95

; In GB, Windows has no counter for it
VramSize=24
VramIdleUsage=85
VramBackgroundUsage=85
VramBusyUsage=95

; Speeds are in MB/s, 1 MB/s is 8 Mbit/s. NetworkMaxSpeed is the top of both graphs.
NetworkMaxSpeed=75
; The height is this root of the speed, so that low speeds are visible: 1 is linear, 2 the square root, 3 the cube root
NetworkRoot=3
NetworkIdleSpeed=0.5
NetworkBackgroundSpeed=0.5
NetworkBusySpeed=5
; Processes left out of the top processes, separated with |. A VPN counts the traffic of all programs that use it again.
NetworkIgnoredProcesses=netbird

; Drives from top to bottom, separated with |. Every drive has a letter and the free GB where it gets DiskWarningColor and
; DiskBusyColor. It starts to fade in as far above the first limit as the second one is below it: C from 60 GB.
DiskDrives=C 40 20 | D 80 20
DiskWarningColor=255,255,0,200
DiskBusyColor=255,0,0,255
; Like the network settings above, in MB/s
DiskMaxSpeed=7000
DiskRoot=3
DiskIdleSpeed=20
DiskBusySpeed=200
