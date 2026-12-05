import UIKit
import Testing
import PKTabbedSplitViewController

/// The vertical separator on the master view's right edge divides the master view from the detail view.
/// While the detail view is hidden (`showDetailAsModalWithSizeChange` returns true) the master view
/// reaches the window's right edge, and the separator would be a stray line there.
///
/// Package tests run in a bare `xctest` process with no `UIApplication`, so the tests drive
/// appearance and text size changes through a parent view controller instead of a window.
@MainActor
@Suite struct MasterSeparatorTests {

    private let size = CGSize(width: 375, height: 1024)

    /// - Parameter hideDetail: what `showDetailAsModalWithSizeChange` answers for a text size.
    private func makeController(hideDetail: @escaping (UIContentSizeCategory) -> Bool) -> TabbedSplitViewController {
        let item = PKTabBarItem<TabBarScreenConfiguration>(title: "Tab", image: UIImage(), action: UIViewController())
        let controller = TabbedSplitViewController(items: [item])
        var config = controller.config
        config.masterViewWidth = 300
        // A width that changes with the text size, so a text size change asks the layout callbacks again.
        config.masterViewWidthWithSizeChange = { _, traits, _ in
            traits.preferredContentSizeCategory.isAccessibilityCategory ? 360 : 300
        }
        config.showDetailAsModalWithSizeChange = { _, traits, _ in
            hideDetail(traits.preferredContentSizeCategory)
        }
        controller.config = config
        return controller
    }

    private func present(_ controller: UIViewController) -> UIViewController {
        let parent = UIViewController()
        parent.view.frame = CGRect(origin: .zero, size: size)
        parent.addChild(controller)
        controller.view.frame = parent.view.bounds
        parent.view.addSubview(controller.view)
        controller.didMove(toParent: parent)

        controller.beginAppearanceTransition(true, animated: false)
        controller.endAppearanceTransition()
        parent.view.layoutIfNeeded()
        return parent
    }

    private func masterSeparator(in controller: UIViewController) throws -> UIView {
        let master = try #require(controller.view.firstDescendant { $0.accessibilityIdentifier == "Master View" })
        return try #require(master.subviews.first { $0.accessibilityIdentifier == "Vertical Separator" })
    }

    /// Waits for the layout change's completion, which runs when its animation ends.
    private func waitUntil(_ condition: () -> Bool) async {
        for _ in 0..<100 where !condition() {
            try? await Task.sleep(nanoseconds: 20_000_000)
        }
    }

    @Test func hidesTheSeparatorWhileTheDetailViewIsHidden() throws {
        let controller = makeController { _ in true }
        _ = present(controller)

        #expect(try masterSeparator(in: controller).isHidden)
    }

    @Test func showsTheSeparatorBesideTheDetailView() throws {
        let controller = makeController { _ in false }
        _ = present(controller)

        #expect(try !masterSeparator(in: controller).isHidden)
    }

    @Test func followsTheDetailViewWhenItHidesAndComesBack() async throws {
        let controller = makeController { $0.isAccessibilityCategory }
        let parent = present(controller)
        let separator = try masterSeparator(in: controller)
        #expect(!separator.isHidden)

        parent.setOverrideTraitCollection(UITraitCollection(preferredContentSizeCategory: .accessibilityLarge), forChild: controller)
        parent.view.layoutIfNeeded()
        await waitUntil { separator.isHidden }
        #expect(separator.isHidden)

        parent.setOverrideTraitCollection(UITraitCollection(preferredContentSizeCategory: .large), forChild: controller)
        parent.view.layoutIfNeeded()
        await waitUntil { !separator.isHidden }
        #expect(!separator.isHidden)
    }
}

private extension UIView {
    func firstDescendant(where predicate: (UIView) -> Bool) -> UIView? {
        for subview in subviews {
            if predicate(subview) {
                return subview
            }
            if let match = subview.firstDescendant(where: predicate) {
                return match
            }
        }
        return nil
    }
}
