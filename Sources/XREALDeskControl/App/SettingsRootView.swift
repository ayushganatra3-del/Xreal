import SwiftUI

/// The main preferences/control window, opened from the menu (Settings scene).
///
/// Each tab's root view is implemented in `Features/…`. The tab identifiers and
/// view type names here are the contract those feature views must match.
struct SettingsRootView: View {
    enum Tab: Hashable {
        case general, controls, profiles, shortcuts, advanced, about
    }

    @State private var selection: Tab = .controls

    var body: some View {
        TabView(selection: $selection) {
            GeneralSettingsView()
                .tabItem { Label("General", systemImage: "gearshape") }
                .tag(Tab.general)

            ControlsTabView()
                .tabItem { Label("Display", systemImage: "slider.horizontal.3") }
                .tag(Tab.controls)

            ProfilesTabView()
                .tabItem { Label("Profiles", systemImage: "square.stack.3d.up") }
                .tag(Tab.profiles)

            ShortcutsTabView()
                .tabItem { Label("Shortcuts", systemImage: "keyboard") }
                .tag(Tab.shortcuts)

            AdvancedTabView()
                .tabItem { Label("Advanced", systemImage: "wrench.and.screwdriver") }
                .tag(Tab.advanced)

            AboutTabView()
                .tabItem { Label("About", systemImage: "info.circle") }
                .tag(Tab.about)
        }
        .scenePadding()
    }
}

#if DEBUG
#Preview {
    SettingsRootView().withAppEnvironment(.preview())
}
#endif
