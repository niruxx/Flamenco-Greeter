import QtQuick
import qs.Widgets

// The login layout can scale independently of the output's device pixel ratio.
// Render the glyph outlines at the final size instead of stretching a bitmap.
FIcon {
    // Shader masks for symbolic theme icons are unavailable in software.
    text: themed && !(themed.s && GraphicsInfo.api === GraphicsInfo.Software) ? "\u2003" : icon
    renderType: GraphicsInfo.api === GraphicsInfo.Software ? Text.NativeRendering : Text.CurveRendering
}
