import JXPagingView
import UIKit
import XCTest
@testable import JXPagingViewDemo

@MainActor
final class TabBarIntegrationTests: XCTestCase {
    func testLastRowClearsRealTabBarWithManualInsets() async throws {
        guard #available(iOS 26.0, *) else { throw XCTSkip("Requires the iOS 26 tab bar") }
        try await verifyLastRows(collection: true, refresh: false, manual: true)
    }

    func testLastRowClearsRealTabBarWithAutomaticInsets() async throws {
        guard #available(iOS 26.0, *) else { throw XCTSkip("Requires the iOS 26 tab bar") }
        try await verifyLastRows(collection: false, refresh: true, manual: false)
    }

    private func verifyLastRows(collection: Bool, refresh: Bool, manual: Bool) async throws {
        let (host, tabs, window) = try mount(collection: collection, refresh: refresh, manual: manual)
        defer { window.isHidden = true }
        #if !JX_PAGING_BASELINE
            host.paging.setTabBarScrollEdgeHost(host)
        #endif
        await layout(window)
        for index in [1, 2, 0, 1] {
            host.selectPage(index)
            await layout(window)
            host.scrollSelectedListToBottom()
            await layout(window)
            let table = try XCTUnwrap(host.list(at: index))
            let bar = tabs.tabBar.convert(tabs.tabBar.bounds, to: window)
            let viewport = table.convert(table.bounds, to: window)
            let lastRow = table.convert(table.rectForRow(at: IndexPath(row: 31, section: 0)), to: window)
            XCTAssertTrue(tabs.tabBar.isTranslucent)
            XCTAssertGreaterThan(viewport.maxY, bar.minY + 10, "The viewport must extend behind the tab bar")
            XCTAssertLessThanOrEqual(lastRow.maxY, bar.minY + 1,
                                     "Page \(index + 1): last row \(lastRow.maxY), bar top \(bar.minY), adjusted inset \(table.adjustedContentInset.bottom)")
        }
    }

    func testCompensationTracksBarVisibilityAndRestoresCachedLists() async throws {
        guard #available(iOS 26.0, *) else { throw XCTSkip("Requires the iOS 26 tab bar") }
        let (host, tabs, window) = try mount(collection: true, refresh: true, manual: true)
        defer { window.isHidden = true }
        host.paging.allowsCacheList = true
        host.paging.setTabBarScrollEdgeHost(host)
        await layout(window)
        let first = try XCTUnwrap(host.list(at: 0))
        XCTAssertTrue(host.contentScrollView(for: .bottom) === first)
        let originalCompensation = first.contentInset.bottom
        XCTAssertGreaterThan(originalCompensation, 34)
        host.paging.setTabBarScrollEdgeHost(host)
        XCTAssertEqual(first.contentInset.bottom, originalCompensation, accuracy: 1)

        host.paging.isHidden = true
        XCTAssertEqual(first.contentInset.bottom, 34, accuracy: 1)
        XCTAssertFalse(host.contentScrollView(for: .bottom) === first)
        host.paging.isHidden = false
        await layout(window)
        XCTAssertTrue(host.contentScrollView(for: .bottom) === first)
        XCTAssertEqual(first.contentInset.bottom, originalCompensation, accuracy: 1)

        tabs.setTabBarHidden(true, animated: false)
        await layout(window)
        XCTAssertEqual(first.contentInset.bottom, 34, accuracy: 1)
        tabs.setTabBarHidden(false, animated: false)
        await layout(window)
        XCTAssertEqual(first.contentInset.bottom, originalCompensation, accuracy: 1)

        host.selectPage(1)
        await layout(window)
        let second = try XCTUnwrap(host.list(at: 1))
        XCTAssertEqual(first.contentInset.bottom, 34, accuracy: 1)
        XCTAssertTrue(host.contentScrollView(for: .bottom) === second)
        host.paging.reloadData()
        await layout(window)
        XCTAssertTrue(second === host.list(at: 1))
        XCTAssertTrue(host.contentScrollView(for: .bottom) === second)
        XCTAssertGreaterThan(second.contentInset.bottom, 34)

        tabs.selectedIndex = 1
        await layout(window)
        XCTAssertEqual(second.contentInset.bottom, 34, accuracy: 1)
        XCTAssertFalse(host.contentScrollView(for: .bottom) === second)
        tabs.selectedIndex = 0
        await layout(window)
        XCTAssertTrue(host.contentScrollView(for: .bottom) === second)
        XCTAssertGreaterThan(second.contentInset.bottom, 34)
    }

    func testDisableRestoresPreviousBindingAndPreservesLaterHostSettings() async throws {
        guard #available(iOS 26.0, *) else { throw XCTSkip("Requires the iOS 26 tab bar") }
        let (host, _, window) = try mount(collection: false, refresh: false, manual: true)
        defer { window.isHidden = true }
        await layout(window)
        let first = try XCTUnwrap(host.list(at: 0))
        let hostScroll = UIScrollView()
        host.view.addSubview(hostScroll)
        host.setContentScrollView(hostScroll, for: .bottom)
        let hostEdges = host.edgesForExtendedLayout

        host.paging.setTabBarScrollEdgeHost(host)
        await layout(window)
        XCTAssertTrue(host.contentScrollView(for: .bottom) === first)
        XCTAssertGreaterThan(first.contentInset.bottom, 34)
        host.paging.setTabBarScrollEdgeHost(nil)
        XCTAssertTrue(host.contentScrollView(for: .bottom) === hostScroll)
        XCTAssertEqual(first.contentInset.bottom, 34, accuracy: 1)

        let replacement = UIScrollView()
        host.view.addSubview(replacement)
        host.paging.setTabBarScrollEdgeHost(host)
        first.contentInset = UIEdgeInsets(top: 7, left: 2, bottom: 21, right: 3)
        host.setContentScrollView(replacement, for: .bottom)
        await layout(window)
        host.paging.setTabBarScrollEdgeHost(nil)
        XCTAssertEqual(first.contentInset, UIEdgeInsets(top: 7, left: 2, bottom: 21, right: 3))
        XCTAssertTrue(host.contentScrollView(for: .bottom) === replacement)
        XCTAssertEqual(host.edgesForExtendedLayout, hostEdges)
    }

    func testOlderOSKeepsOriginalBottomBindingAndInset() async throws {
        if #available(iOS 26.0, *) { throw XCTSkip("Exercises the iOS 16–25 fallback on the older CI Simulator") }
        let (host, _, window) = try mount(collection: true, refresh: false, manual: true)
        defer { window.isHidden = true }
        await layout(window)
        let sentinel = UIScrollView()
        host.view.addSubview(sentinel)
        host.setContentScrollView(sentinel, for: .bottom)
        host.paging.setTabBarScrollEdgeHost(host)
        for page in [0, 1, 2] {
            host.selectPage(page)
            await layout(window)
            XCTAssertEqual(try XCTUnwrap(host.list(at: page)).contentInset.bottom, 34, accuracy: 1)
            XCTAssertTrue(host.contentScrollView(for: .bottom) === sentinel)
        }
        host.paging.setTabBarScrollEdgeHost(nil)
        XCTAssertTrue(host.contentScrollView(for: .bottom) === sentinel)
    }

    private func mount(collection: Bool, refresh: Bool, manual: Bool) throws -> (PagingController, UITabBarController, UIWindow) {
        let host = PagingController(collection: collection, refresh: refresh, manualInsets: manual)
        let tabs = UITabBarController()
        let navigation = UINavigationController(rootViewController: host)
        navigation.tabBarItem = UITabBarItem(title: "Paging", image: UIImage(systemName: "list.bullet"), tag: 0)
        let other = UIViewController()
        other.tabBarItem = UITabBarItem(title: "Other", image: UIImage(systemName: "square"), tag: 1)
        tabs.viewControllers = [navigation, other]
        let windowScene = try XCTUnwrap(UIApplication.shared.connectedScenes.first as? UIWindowScene)
        let window = UIWindow(windowScene: windowScene)
        window.rootViewController = tabs
        window.makeKeyAndVisible()
        return (host, tabs, window)
    }

    private func layout(_ window: UIWindow) async {
        for _ in 0 ..< 3 {
            window.layoutIfNeeded()
            await Task.yield()
        }
    }
}
