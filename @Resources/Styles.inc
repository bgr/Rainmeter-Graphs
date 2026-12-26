; Separate from the graph, because they need different alpha values to fade without flicker
[StyleGraphBackground]
Shape=Rectangle 0,0,#GraphW#,#GraphH#,#GraphCornerRadius# | StrokeWidth 0 | Extend BackgroundFill
BackgroundFill=Fill Color #GraphBackground#

; Rounded corners by YeyeBBC: the frame is the Container of the graph and clips it. The alpha of FrameFill applies to the
; graph.
[StyleGraphFrame]
Shape=Rectangle 0,0,#GraphW#,#GraphH#,#GraphCornerRadius# | StrokeWidth 0 | Extend FrameFill
FrameFill=Fill Color 255,255,255,255

[StyleGraph]
W=#GraphW#
H=#GraphH#
; Line reads LineColor, Histogram reads PrimaryColor
LineColor=#GraphColor#
PrimaryColor=#GraphColor#
AntiAlias=1

[StyleText]
FontFace=#TextFont#
FontSize=#TextSize#
FontColor=#TextColor#
AntiAlias=1

; Fades with the graph
[StyleGraphValue]
FontFace=#TextFont#
FontSize=#ValueTextSize#
FontColor=#GraphColor#
AntiAlias=1

[StyleCpuECore]
LineColor=#CpuECoreColor#
PrimaryColor=#CpuECoreColor#

[StyleCpuECoreBackground]
BackgroundFill=Fill Color #CpuECoreBackground#
