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
    var minHeight: CGFloat? = nil

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: 12, style: .continuous)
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
            .padding(.vertical, minHeight == nil ? 5 : 11)
            .padding(.horizontal, minHeight == nil ? 9 : 14)
            .frame(maxWidth: fullwidth ? .infinity : nil, minHeight: minHeight)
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

    init(color: Color = .blue, fullwidth: Bool = false, minHeight: CGFloat? = nil) {
        self.color = color
        self.fullwidth = fullwidth
        self.minHeight = minHeight
    }

    init(color: Color = .blue, material: UIBlurEffect.Style, fullwidth: Bool = false, minHeight: CGFloat? = nil) {
        self.color = color
        self.material = material
        self.fullwidth = fullwidth
        self.minHeight = minHeight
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


/// Compact native-feeling Liquid Glass switch used throughout the app.
struct LiquidGlassToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 12) {
            configuration.label
            Spacer(minLength: 12)
            Button {
                withAnimation(.spring(response: 0.28, dampingFraction: 0.78)) {
                    configuration.isOn.toggle()
                }
            } label: {
                ZStack(alignment: configuration.isOn ? .trailing : .leading) {
                    Capsule()
                        .fill(.clear)
                        .frame(width: 48, height: 29)
                        #if compiler(>=6.2)
                        .glassEffect(
                            .regular.interactive().tint(configuration.isOn ? Color.green.opacity(0.42) : Color.gray.opacity(0.18)),
                            in: Capsule()
                        )
                        #else
                        .background(Capsule().fill(configuration.isOn ? Color.green.opacity(0.55) : Color.gray.opacity(0.28)))
                        #endif
                    Circle()
                        .fill(.white)
                        .frame(width: 23, height: 23)
                        .shadow(color: .black.opacity(0.18), radius: 2, y: 1)
                        .padding(3)
                }
                .overlay {
                    Capsule().strokeBorder(.white.opacity(0.16), lineWidth: 0.8)
                }
                .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("Toggle"))
            .accessibilityValue(configuration.isOn ? Text("On") : Text("Off"))
        }
    }
}
