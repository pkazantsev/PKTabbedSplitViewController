import UIKit

class SideBarWrapper<T>: UIViewController where T: UIViewController {

    let childVC: T

    init(childVC: T) {
        self.childVC = childVC

        super.init(nibName: nil, bundle: nil)
    }
    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()

        view.backgroundColor = .white

        addChild(childVC)
        childVC.view.translatesAutoresizingMaskIntoConstraints = false
        if #available(iOS 11.0, *) {
            view.addSubview(childVC.view)
            // The list starts below the window controls; the wrapper's background still fills the corner.
            let safeArea = view.safeAreaLayoutGuide
            NSLayoutConstraint.activate([
                childVC.view.topAnchor.constraint(equalTo: view.safeAreaBelowWindowControls.topAnchor),
                childVC.view.bottomAnchor.constraint(equalTo: safeArea.bottomAnchor),
                childVC.view.leadingAnchor.constraint(equalTo: safeArea.leadingAnchor),
                childVC.view.trailingAnchor.constraint(equalTo: safeArea.trailingAnchor)
            ])
        } else {
            addChildView(childVC.view)
        }
        childVC.didMove(toParent: self)
    }
}
