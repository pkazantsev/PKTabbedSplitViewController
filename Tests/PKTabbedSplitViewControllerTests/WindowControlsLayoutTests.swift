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

    @Test(arguments: [
        // Window controls reach 52 pt below the safe area's top: the column is padded by that much.
        (cornerAdaptedTop: CGFloat(90), safeAreaTop: CGFloat(38), padding: CGFloat(52)),
        // No window controls over the column's corner: no padding.
        (cornerAdaptedTop: CGFloat(38), safeAreaTop: CGFloat(38), padding: CGFloat(0)),
        // A safe area already below the controls needs no padding, and never a negative one.
        (cornerAdaptedTop: CGFloat(30), safeAreaTop: CGFloat(38), padding: CGFloat(0))
    ])
    func listColumnPaddingBelowWindowControls(cornerAdaptedTop: CGFloat, safeAreaTop: CGFloat, padding: CGFloat) {
        let result = topPaddingBelowWindowControls(
            cornerAdaptedTop: cornerAdaptedTop,
            safeAreaTop: safeAreaTop,
            reachesLeadingEdge: true
        )
        #expect(result == padding)
    }

    /// Beside the vertical tab bar the column isn't under the window controls, though its container is.
    @Test func listColumnBesideTheTabBarIsNotPadded() {
        #expect(topPaddingBelowWindowControls(cornerAdaptedTop: 75, safeAreaTop: 32, reachesLeadingEdge: false) == 0)
    }

    @Test func listColumnDropsAPaddingTheWindowNoLongerNeeds() throws {
        guard #available(iOS 26.0, *) else { return }
        let list = UIViewController()
        let controller = MasterDetailContentViewController()
        controller.masterViewController = list
        controller.view.frame = CGRect(x: 0, y: 0, width: 768, height: 1024)
        controller.view.layoutIfNeeded()

        // The padding a narrow window with controls over the column's corner left behind, before it widened.
        let column = try #require(list.parent)
        column.additionalSafeAreaInsets.top = 52
        column.view.setNeedsLayout()
        controller.view.layoutIfNeeded()

        // The padding follows the container's corner-adapted safe area, not the 52 pt the column already had. The
        // test host has no window controls; its corner rounding alone still asks for a few points.
        let container = try #require(column.view.superview)
        let expected = topPaddingBelowWindowControls(
            cornerAdaptedTop: container.directionalEdgeInsets(for: .safeArea(cornerAdaptation: .vertical)).top,
            safeAreaTop: container.safeAreaInsets.top,
            reachesLeadingEdge: true
        )
        #expect(expected < 52)
        #expect(column.additionalSafeAreaInsets.top == expected)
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
