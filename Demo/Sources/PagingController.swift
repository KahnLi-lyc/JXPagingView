import JXPagingView
import UIKit

final class PagingController: UIViewController, JXPagingViewDelegate {
    let collection: Bool
    let refresh: Bool
    let manualInsets: Bool
    let pages = UIStackView()
    var enablesTabBarScrollEdge = false
    private(set) lazy var paging: JXPagingView = {
        let type: JXPagingListContainerType = collection ? .collectionView : .scrollView
        return refresh ? JXPagingListRefreshView(delegate: self, listContainerType: type)
            : JXPagingView(delegate: self, listContainerType: type)
    }()

    init(collection: Bool, refresh: Bool, manualInsets: Bool) {
        self.collection = collection
        self.refresh = refresh
        self.manualInsets = manualInsets
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("Use init(collection:refresh:manualInsets:)") }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Paging"
        view.backgroundColor = .systemBackground
        view.addSubview(paging)
        paging.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            paging.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            paging.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            paging.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            paging.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
        if enablesTabBarScrollEdge { paging.setTabBarScrollEdgeHost(self) }
        navigationItem.rightBarButtonItem = UIBarButtonItem(title: "Bottom", primaryAction: UIAction { [weak self] _ in
            self?.scrollSelectedListToBottom()
        })
        let barItem = UIBarButtonItem(title: "Bar", primaryAction: UIAction { [weak self] _ in
            guard #available(iOS 26.0, *), let tabs = self?.tabBarController else { return }
            tabs.setTabBarHidden(!tabs.isTabBarHidden, animated: false)
        })
        barItem.accessibilityIdentifier = "demo.bar"
        navigationItem.leftBarButtonItem = barItem
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        paging.listContainerView.layoutIfNeeded()
        if paging.validListDict.isEmpty && paging.listContainerView.bounds.width > 0 {
            paging.reloadData()
        }
    }

    func scrollSelectedListToBottom() {
        paging.mainTableView.contentOffset.y = 180
        paging.layoutIfNeeded()
        paging.mainTableView.layoutIfNeeded()
        let index = paging.listContainerView.currentIndex
        guard let table = list(at: index) else { return }
        table.layoutIfNeeded()
        table.setContentOffset(CGPoint(x: 0, y: table.contentSize.height + table.adjustedContentInset.bottom - table.bounds.height), animated: false)
        table.layoutIfNeeded()
        describeLastRow(in: table, page: index + 1)
    }

    private func describeLastRow(in table: UITableView, page: Int) {
        let item = navigationItem.rightBarButtonItem
        guard let window = table.window, let bar = tabBarController?.tabBar,
              let cell = table.cellForRow(at: IndexPath(row: TableSource.rowCount - 1, section: 0)) else {
            item?.accessibilityValue = "Page \(page), last row unavailable"
            return
        }
        let row = cell.convert(cell.bounds, to: window)
        let viewport = table.convert(table.bounds, to: window)
        let barTop = bar.convert(bar.bounds, to: window).minY
        if window.bounds.contains(row), viewport.contains(row), row.maxY <= barTop + 1 {
            item?.accessibilityValue = "Page \(page), last row fully visible above tab bar"
        } else {
            item?.accessibilityValue = "Page \(page), last row bottom \(row.maxY), tab bar top \(barTop)"
        }
    }

    func selectPage(_ index: Int) {
        let container = paging.listContainerView
        container.didClickSelectedItem(at: index)
        container.scrollView.setContentOffset(CGPoint(x: CGFloat(index) * container.bounds.width, y: 0), animated: false)
        container.layoutIfNeeded()
        container.scrollView.layoutIfNeeded()
    }

    func list(at index: Int) -> UITableView? {
        paging.validListDict[index]?.listScrollView() as? UITableView
    }

    func tableHeaderViewHeight(in pagingView: JXPagingView) -> Int { 180 }
    func tableHeaderView(in pagingView: JXPagingView) -> UIView { UIView() }
    func heightForPinSectionHeader(in pagingView: JXPagingView) -> Int { 48 }
    func viewForPinSectionHeader(in pagingView: JXPagingView) -> UIView { pages }

    func numberOfLists(in pagingView: JXPagingView) -> Int {
        if pages.arrangedSubviews.isEmpty {
            pages.distribution = .fillEqually
            pages.backgroundColor = .systemBackground
            for index in 0 ..< 3 {
                let button = UIButton(configuration: .plain(), primaryAction: UIAction { [weak self] _ in
                    self?.selectPage(index)
                })
                button.setTitle("Page \(index + 1)", for: .normal)
                button.accessibilityIdentifier = "demo.page.\(index)"
                pages.addArrangedSubview(button)
            }
        }
        return 3
    }

    func pagingView(_ pagingView: JXPagingView, listIdentifierAtIndex index: Int) -> String? { "page-\(index)" }

    func pagingView(_ pagingView: JXPagingView, initListAtIndex index: Int) -> JXPagingViewListViewDelegate {
        let source = TableSource(page: index)
        source.table.contentInsetAdjustmentBehavior = manualInsets ? .never : .automatic
        source.table.contentInset.bottom = manualInsets ? 34 : 9
        if index == 1 {
            return ListController(source: source)
        }
        return ListView(source: source)
    }
}

private final class TableSource: NSObject, UITableViewDataSource, UITableViewDelegate {
    static let rowCount = 32
    let table = UITableView(frame: .zero, style: .plain)
    let page: Int
    var callback: (@MainActor (UIScrollView) -> Void)?

    init(page: Int) {
        self.page = page
        super.init()
        table.rowHeight = 44
        table.estimatedRowHeight = 0
        table.dataSource = self
        table.delegate = self
        table.register(UITableViewCell.self, forCellReuseIdentifier: "row")
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { Self.rowCount }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "row", for: indexPath)
        cell.textLabel?.text = "Page \(page + 1) · Row \(indexPath.row + 1)"
        cell.accessibilityIdentifier = "demo.row.\(page).\(indexPath.row)"
        return cell
    }

    func scrollViewDidScroll(_ scrollView: UIScrollView) { callback?(scrollView) }
}

private final class ListView: UIView, JXPagingViewListViewDelegate {
    let source: TableSource

    init(source: TableSource) {
        self.source = source
        super.init(frame: .zero)
        addSubview(source.table)
        source.table.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    }

    required init?(coder: NSCoder) { fatalError("Use init(source:)") }

    func listView() -> UIView { self }
    func listScrollView() -> UIScrollView { source.table }
    func listViewDidScrollCallback(callback: @escaping @MainActor (UIScrollView) -> Void) { source.callback = callback }
}

private final class ListController: UIViewController, JXPagingViewListViewDelegate {
    let source: TableSource

    init(source: TableSource) {
        self.source = source
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("Use init(source:)") }

    override func loadView() { view = source.table }
    func listView() -> UIView { view }
    func listScrollView() -> UIScrollView { source.table }
    func listViewDidScrollCallback(callback: @escaping @MainActor (UIScrollView) -> Void) { source.callback = callback }
}
