; Separate from the graph, because they need different alpha values to fade without flicker
[StyleGraphBackground]
Shape=Rectangle 0,0,#GraphW#,#GraphH#,#GraphCornerRadius# | StrokeWidth 0 | Extend BackgroundFill
BackgroundFill=Fill Color #GraphBackground#

; 1 px below the graph line. Outside of the container, because it doesn't fade. It has to be between the background and
; the frame, because a container draws its content together with itself.
[StyleGraphShadow]
X=0r
Y=1r
W=#GraphW#
H=#GraphH#
LineColor=#GraphShadowColor#
AntiAlias=1

; Rounded corners by YeyeBBC: the frame is the Container of the graph and clips it. The alpha of FrameFill applies to the
; graph.
[StyleGraphFrame]
X=0r
Y=-1r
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
InlineSetting=Shadow | 0 | 0 | #GlowBlur# | #GlowColor#
InlinePattern=(?s).*

; Fades with the graph
[StyleGraphValue]
FontFace=#TextFont#
FontSize=#ValueTextSize#
FontColor=#GraphColor#
AntiAlias=1
; The alpha of an inline Shadow would be multiplied by the one of the text
StringEffect=Border
FontEffectColor=#ValueShadowColor#

[StyleCpuECore]
LineColor=#CpuECoreColor#
PrimaryColor=#CpuECoreColor#

[StyleCpuECoreBackground]
BackgroundFill=Fill Color #CpuECoreBackground#
