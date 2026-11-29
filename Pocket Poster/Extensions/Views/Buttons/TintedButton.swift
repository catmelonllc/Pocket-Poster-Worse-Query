//
//  TintedButton.swift
//  Pocket Poster
//
//  Created by lemin on 5/31/25.
//

import SwiftUI

struct TintedButton: ButtonStyle {
    var color: Color
    var material: UIBlurEffect.Style?
    var fullwidth: Bool = false

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: 16, style: .continuous)
    }

    @ViewBuilder
    private var fallbackBackground: some View {
        if let material {
            MaterialView(material)
        } else {
            color.opacity(0.14)
        }
    }

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(.vertical, 15)
            .padding(.horizontal, 18)
            .frame(maxWidth: fullwidth ? .infinity : nil)
            .foregroundStyle(color)
            .background {
                #if compiler(>=6.2)
                if #available(iOS 26.0, *) {
                    shape
                        .fill(.clear)
                        .glassEffect(
                            .regular.interactive().tint(color.opacity(0.20)),
                            in: shape
                        )
                } else {
                    fallbackBackground
                        .clipShape(shape)
                }
                #else
                fallbackBackground
                    .clipShape(shape)
                #endif
            }
            .overlay {
                shape.strokeBorder(
                    color.opacity(configuration.isPressed ? 0.42 : 0.22),
                    lineWidth: 1
                )
            }
            .scaleEffect(configuration.isPressed ? 0.985 : 1)
            .animation(.spring(response: 0.24, dampingFraction: 0.72), value: configuration.isPressed)
    }

    init(color: Color = .blue, fullwidth: Bool = false) {
        self.color = color
        self.fullwidth = fullwidth
    }

    init(color: Color = .blue, material: UIBlurEffect.Style, fullwidth: Bool = false) {
        self.color = color
        self.material = material
        self.fullwidth = fullwidth
    }
}

#if DEBUG
struct FullwidthTintedButton_Previews: PreviewProvider {
    static var previews: some View {
        Button("Example") {}
            .buttonStyle(TintedButton(color: .red, fullwidth: true))
            .padding()
    }
}
#endif
