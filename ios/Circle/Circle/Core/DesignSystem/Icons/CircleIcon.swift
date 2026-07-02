import SwiftUI

struct CircleIcon: View {
    let name: CircleIconName
    var selected = false
    var color: Color = AppColor.ink

    var body: some View {
        Canvas { context, size in
            let inset: CGFloat = 2
            let rect = CGRect(origin: .zero, size: size).insetBy(dx: inset, dy: inset)
            CircleIconDrawing.draw(name, in: rect, context: &context, selected: selected, color: color)
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

#Preview {
    HStack {
        ForEach(CircleIconName.allCases, id: \.self) { name in
            CircleIcon(name: name, selected: name == .home)
                .frame(width: 28, height: 28)
        }
    }
    .padding()
}
