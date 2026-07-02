import SwiftUI

enum AppTab: Hashable {
    case home
    case health
    case profile
}

struct AppRootView: View {
    @StateObject private var homeViewModel = HomeViewModel()
    @State private var selectedTab: AppTab = .home
    @State private var isShowingAddSheet = false
    @State private var isShowingCircleAI = false

    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch selectedTab {
                case .home:
                    NavigationStack {
                        HomeView(viewModel: homeViewModel)
                    }
                case .health:
                    NavigationStack {
                        MyHealthView(member: homeViewModel.currentUser)
                    }
                case .profile:
                    NavigationStack {
                        SettingsView(currentUser: homeViewModel.currentUser)
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            CircleNavigationBar(selectedTab: selectedTab) { tab in
                selectedTab = tab
            } onAdd: {
                isShowingAddSheet = true
            }
        }
        .tint(AppColor.ink)
        .sheet(isPresented: $isShowingAddSheet) {
            AddSheetView {
                isShowingAddSheet = false
                isShowingCircleAI = true
            }
                .presentationDetents([.height(470)])
                .presentationDragIndicator(.visible)
        }
        .fullScreenCover(isPresented: $isShowingCircleAI) {
            CircleChatView()
        }
    }
}

#Preview {
    AppRootView()
}
