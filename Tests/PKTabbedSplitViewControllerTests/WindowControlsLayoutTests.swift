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
        // Window controls reach 52 pt below the safe area and 86 pt into it sideways: the column is padded by 52 pt.
        (top: CGFloat(90), safeTop: CGFloat(38), leading: CGFloat(86), safeLeading: CGFloat(0), padding: CGFloat(52)),
        // A rounded corner alone reaches as far sideways as down, 6.5 pt on iPad mini and 18 pt on iPhone 17 Pro:
        // no padding.
        (top: CGFloat(6.5), safeTop: CGFloat(0), leading: CGFloat(6.5), safeLeading: CGFloat(0), padding: CGFloat(0)),
        (top: CGFloat(18), safeTop: CGFloat(0), leading: CGFloat(18), safeLeading: CGFloat(0), padding: CGFloat(0)),
        // Nothing over the column's corner: no padding.
        (top: CGFloat(38), safeTop: CGFloat(38), leading: CGFloat(0), safeLeading: CGFloat(0), padding: CGFloat(0)),
        // A safe area already below the controls needs no padding, and never a negative one.
        (top: CGFloat(30), safeTop: CGFloat(38), leading: CGFloat(86), safeLeading: CGFloat(0), padding: CGFloat(0))
    ])
    func listColumnPaddingBelowWindowControls(
        top: CGFloat,
        safeTop: CGFloat,
        leading: CGFloat,
        safeLeading: CGFloat,
        padding: CGFloat
    ) {
        let result = topPaddingBelowWindowControls(
            cornerAdaptedTop: top,
            safeAreaTop: safeTop,
            cornerAdaptedLeading: leading,
            safeAreaLeading: safeLeading
        )
        #expect(result == padding)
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

        // The test host has no window controls, only a rounded corner, which reaches as far sideways as down.
        #expect(column.additionalSafeAreaInsets.top == 0)
    }

    @Test func listColumnOpenAsASideBarIsNotPadded() throws {
        guard #available(iOS 26.0, *) else { return }
        let list = UIViewController()
        let controller = MasterDetailContentViewController()
        controller.masterViewController = list
        controller.view.frame = CGRect(x: 0, y: 0, width: 768, height: 1024)
        controller.view.layoutIfNeeded()
        let column = try #require(list.parent)
        column.additionalSafeAreaInsets.top = 52

        // As a side bar the column sits beside the tab bar, which keeps itself below the window controls: the
        // padding it had in place is dropped as it leaves.
        let sideBar = try #require(controller.prepareMasterForSideBar())
        #expect(column.additionalSafeAreaInsets.top == 0)

        // Its container there spans the tab bar and reports the window controls, so the column must not measure
        // itself while it is a side bar: a layout leaves its insets alone.
        let mainView = UIView(frame: controller.view.frame)
        mainView.addSubview(sideBar.view)
        sideBar.view.frame = CGRect(x: -320, y: 0, width: 320, height: 1024)
        column.additionalSafeAreaInsets.top = 52
        sideBar.view.setNeedsLayout()
        mainView.layoutIfNeeded()
        #expect(column.additionalSafeAreaInsets.top == 52)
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
