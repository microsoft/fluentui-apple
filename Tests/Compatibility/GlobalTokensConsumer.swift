//
//  Copyright (c) Microsoft Corporation. All rights reserved.
//  Licensed under the MIT License.
//

import FluentUI
import SwiftUI
import UIKit

protocol PaletteProviding {
    func neutralColor() -> Color
}

struct Palette: PaletteProviding, Sendable {
    func neutralColor() -> Color {
        Color(GlobalTokens.neutralColor(.grey20))
    }
}

func paletteColors() -> [UIColor] {
    [GlobalTokens.brandColor(.comm10), GlobalTokens.sharedColor(.anchor, .primary)]
}

func paletteTint() -> Color {
    Color(hexValue: 0x0F6CBD)
}

func layoutMetrics() -> [CGFloat] {
    [GlobalTokens.spacing(.size20), GlobalTokens.fontSize(.size100), GlobalTokens.icon(.size160),
     GlobalTokens.corner(.radius40), GlobalTokens.stroke(.width10)]
}
