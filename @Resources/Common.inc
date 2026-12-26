; The parts that all skins share. Include it after the graphs and after ScriptFade and ScriptDetails. The skin sets
; GraphW, DetailsX, DetailsY, DetailsW and DetailsValueW, the width of the columns with the numbers.

[Variables]
; 3 lines of text, a line of Segoe UI is about 1.8 px high per point
DetailsH=(Ceil(3*1.8*#TextSize#)+8)

[TimerFade]
Measure=ActionTimer
; More frames than fit between two updates, Fade.lua stops the timer
ActionList1=Repeat Step, 15, 140
Step=[!CommandMeasure ScriptFade "Step()"]

[MeasureMouse]
Measure=Mouse
MouseMoveAction=[!CommandMeasure ScriptDetails "MouseMove($MouseX$, $MouseY$)"]

; Keeps the space for the details while they are hidden
[MeterDetailsArea]
Meter=Image
X=#DetailsX#
Y=#DetailsY#
W=#DetailsW#
H=#DetailsH#

[MeterDetailsBackground]
Meter=Shape
Group=Details
Hidden=1
X=0r
Y=0r
Shape=Rectangle 0,0,#DetailsW#,#DetailsH#,#GraphCornerRadius# | Fill Color #TextBackground# | StrokeWidth 0

; The left side: top processes
[MeterDetailsProcessValues]
Meter=String
MeterStyle=StyleText
Group=Details
Hidden=1
X=(#DetailsX#+#DetailsValueW#)
Y=4r
StringAlign=Right

[MeterDetailsProcessNames]
Meter=String
MeterStyle=StyleText
Group=Details
Hidden=1
X=(#DetailsX#+#DetailsValueW#+4)
Y=0r

; The right side: totals and time
[MeterDetailsLabels]
Meter=String
MeterStyle=StyleText
Group=Details
Hidden=1
X=(#DetailsX#+#DetailsW#-#DetailsValueW#)
Y=0r
StringAlign=Right

[MeterDetailsValues]
Meter=String
MeterStyle=StyleText
Group=Details
Hidden=1
X=(#DetailsX#+#DetailsW#-6)
Y=0r
StringAlign=Right

; Details.lua adds a shape for every graph and moves them all with X
[MeterTimeLine]
Meter=Shape
Hidden=1
LineStyle=Fill Color #TimeLineColor# | StrokeWidth 0
