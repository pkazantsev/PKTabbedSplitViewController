import Testing
import UIKit
@testable import PKTabbedSplitViewController

@MainActor
@Suite struct WindowControlsLayoutTests {

    @Test func verticalTabListUsesTheCornerAdaptedSafeArea() {
        guard #available(iOS 26.0, *) else { return }
        let controller = PKTabBar()
        controller.loadViewIfNeeded()

        expectCornerAdaptedTop(of: controller.tabBar.view, in: controller.view)
    }

    @Test func compactSideBarUsesTheCornerAdaptedSafeArea() {
        guard #available(iOS 26.0, *) else { return }
        let list = UIViewController()
        let controller = SideBarWrapper(childVC: list)
        controller.loadViewIfNeeded()

        expectCornerAdaptedTop(of: list.view, in: controller.view)
    }

    @available(iOS 26.0, *)
    private func expectCornerAdaptedTop(of list: UIView, in container: UIView) {
        // The package test host has no window chrome. Check which UIKit guide owns the live constraint.
        let cornerSafeArea = container.layoutGuide(for: .safeArea(cornerAdaptation: .vertical))
        #expect(container.constraints.contains { constraint in
            constraint.isActive &&
                constraint.relation == .equal &&
                constraint.firstAttribute == .top &&
                constraint.secondAttribute == .top &&
                ((constraint.firstItem === list && constraint.secondItem === cornerSafeArea) ||
                    (constraint.firstItem === cornerSafeArea && constraint.secondItem === list))
        })
    }
}
