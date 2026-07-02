import SwiftUI

struct CircleIconView: View {
    let name: CircleIconName
    var selected = false
    var size: CGFloat = 24
    var color: Color = AppColor.ink
    var background: Color?

    var body: some View {
        CircleIcon(name: name, selected: selected, color: color)
            .frame(width: size, height: size)
            .frame(width: max(44, size + 16), height: max(44, size + 16))
            .background {
                if let background {
                    Circle().fill(background)
                }
            }
    }
}

#Preview {
    VStack {
        CircleIconView(name: .sleep, selected: true, background: AppColor.lavender)
        CircleIconView(name: .activity)
    }
}
