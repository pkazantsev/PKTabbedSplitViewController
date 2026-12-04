import UIKit
import Testing
import PKTabbedSplitViewController

/// Opening the navigation side bar (the tab bar collapsed into a slide-in side bar) from app code, and
/// telling the app when the tabs move into or out of it, so it can offer its own button for it.
///
/// Package tests run in a bare `xctest` process with no `UIApplication`, so the tests drive
/// appearance and trait changes through a parent view controller instead of a window.
@MainActor
@Suite struct NavigationSideBarTests {

    private let narrow = CGSize(width: 375, height: 744)
    private let wide = CGSize(width: 1194, height: 834)

    private struct Fixture {
        let parent: UIViewController
        let controller: TabbedSplitViewController
        let navigation: UIViewController
    }

    /// `showsSideBar` decides, from the traits, whether the tabs live in the side bar.
    private func makeFixture(
        size: CGSize,
        showsSideBar: @escaping (UITraitCollection) -> Bool,
        detailInPlace: Bool = false,
        onChange: ((Bool) -> Void)? = nil
    ) -> Fixture {
        let item = PKTabBarItem<TabBarScreenConfiguration>(title: "Tab", image: UIImage(), action: UIViewController())
        let controller = TabbedSplitViewController(items: [item])
        var config = controller.config
        config.showTabBarAsSideBarWithSizeChange = { _, traits, _ in showsSideBar(traits) }
        // A width that follows the text size, so a text size change makes the controller lay out again.
        config.masterViewWidthWithSizeChange = { _, traits, _ in
            traits.preferredContentSizeCategory.isAccessibilityCategory ? 300 : 250
        }
        if detailInPlace {
            // A detail opens as a modal over the list, in place, as in MyPriceList at narrow widths.
            config.showDetailAsModalWithSizeChange = { _, _, _ in true }
            config.detailAsModalShouldStayInPlace = true
        }
        controller.config = config
        let navigation = UIViewController()
        controller.configureNavigationBar = { _, _, _, _, _ in navigation }
        controller.navigationSideBarDidChange = onChange

        let parent = UIViewController()
        parent.view.frame = CGRect(origin: .zero, size: size)
        parent.addChild(controller)
        controller.view.frame = parent.view.bounds
        parent.view.addSubview(controller.view)
        controller.didMove(toParent: parent)
        controller.beginAppearanceTransition(true, animated: false)
        controller.endAppearanceTransition()
        parent.view.layoutIfNeeded()
        return Fixture(parent: parent, controller: controller, navigation: navigation)
    }

    private func setTextSize(_ category: UIContentSizeCategory, in fixture: Fixture) {
        let traits = UITraitCollection(preferredContentSizeCategory: category)
        fixture.parent.setOverrideTraitCollection(traits, forChild: fixture.controller)
        fixture.parent.view.layoutIfNeeded()
    }

    private func sideBarMinX(_ fixture: Fixture) -> CGFloat {
        fixture.navigation.view.convert(fixture.navigation.view.bounds, to: fixture.controller.view).minX
    }

    @Test func reportsTheSideBarWhenItAppearsWithOne() {
        var reported: [Bool] = []
        let fixture = makeFixture(size: narrow, showsSideBar: { _ in true }, onChange: { reported.append($0) })

        #expect(fixture.controller.showsTabBarAsSideBar)
        #expect(reported == [true])
    }

    @Test func reportsNothingWhenTheTabBarStaysOnScreen() {
        var reported: [Bool] = []
        let fixture = makeFixture(size: wide, showsSideBar: { _ in false }, onChange: { reported.append($0) })

        #expect(!fixture.controller.showsTabBarAsSideBar)
        #expect(reported.isEmpty)
    }

    // One move per test: the controller records the tab bar's new place in the layout animation's
    // completion, and package tests have no window, so animation completions never run here.

    @Test func reportsAMoveIntoTheSideBar() {
        var reported: [Bool] = []
        let fixture = makeFixture(
            size: narrow,
            showsSideBar: { $0.preferredContentSizeCategory.isAccessibilityCategory },
            onChange: { reported.append($0) }
        )
        #expect(reported.isEmpty)

        setTextSize(.accessibilityLarge, in: fixture)

        #expect(fixture.controller.showsTabBarAsSideBar)
        #expect(reported == [true])
    }

    @Test func reportsAMoveBackToTheTabBar() {
        var reported: [Bool] = []
        let fixture = makeFixture(
            size: narrow,
            showsSideBar: { !$0.preferredContentSizeCategory.isAccessibilityCategory },
            onChange: { reported.append($0) }
        )
        #expect(reported == [true])

        setTextSize(.accessibilityLarge, in: fixture)

        #expect(!fixture.controller.showsTabBarAsSideBar)
        #expect(reported == [true, false])
    }

    @Test func opensTheSideBar() {
        let fixture = makeFixture(size: narrow, showsSideBar: { _ in true })
        #expect(sideBarMinX(fixture) < 0, "The side bar starts closed, parked off screen")

        fixture.controller.showNavigationSideBar()
        fixture.parent.view.layoutIfNeeded()

        #expect(sideBarMinX(fixture) == 0)
    }

    /// A detail open over the list in place locks the side bar, as it locks the edge pan, so the tabs
    /// can't change under the detail.
    @Test func staysClosedWhileADetailCoversTheList() {
        let fixture = makeFixture(size: narrow, showsSideBar: { _ in true }, detailInPlace: true)
        fixture.controller.showDetailViewController(UIViewController())

        fixture.controller.showNavigationSideBar()
        fixture.parent.view.layoutIfNeeded()
        #expect(sideBarMinX(fixture) < 0)

        fixture.controller.dismissDetailViewController(animated: false)
        fixture.controller.showNavigationSideBar()
        fixture.parent.view.layoutIfNeeded()
        #expect(sideBarMinX(fixture) == 0, "Closing the detail unlocks the side bar again")
    }
}
