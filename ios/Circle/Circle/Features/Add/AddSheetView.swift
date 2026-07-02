import SwiftUI

struct AddSheetView: View {
    var onTalkToCircle: () -> Void = {}

    var body: some View {
        CircleActionSheet(onTalkToCircle: onTalkToCircle)
    }
}

#Preview {
    AddSheetView()
}
