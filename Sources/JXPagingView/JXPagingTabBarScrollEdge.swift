import UIKit

/// 管理当前列表的底边绑定和由库写入的底部 inset。
@MainActor
final class JXPagingTabBarScrollEdge {
    private weak var host: UIViewController?
    private weak var previousEdgeScrollView: UIScrollView?
    private weak var boundScrollView: UIScrollView?
    private weak var activeList: UIScrollView?
    private weak var observedBar: UITabBar?
    private var ownsBinding = false
    private var hostReplacedBinding = false
    private var baselineBottom: CGFloat = 0
    private var writtenBottom: CGFloat?
    private var listObservations: [NSKeyValueObservation] = []
    private var barObservations: [NSKeyValueObservation] = []
    private var isUpdating = false
    private(set) var isWritingListInset = false
    private var needsUpdate = false

    init(host: UIViewController) {
        self.host = host
    }

    func isConfigured(for host: UIViewController) -> Bool { self.host === host }

    /// 仅处理已附着的当前页。UIKit 的底部调整可能在绑定后的布局阶段才生效。
    @available(iOS 26.0, *)
    func update(in pagingView: JXPagingView, list: UIScrollView?) {
        guard !isUpdating else { return }
        isUpdating = true
        defer { isUpdating = false }

        if ownsBinding, host?.contentScrollView(for: .bottom) !== boundScrollView {
            ownsBinding = false
            hostReplacedBinding = true
            previousEdgeScrollView = nil
            boundScrollView = nil
        }

        guard let host, let window = pagingView.window, let tabs = host.tabBarController,
              let list, list.window === window, list.isDescendant(of: pagingView),
              let hostView = host.viewIfLoaded, pagingView.isDescendant(of: hostView),
              tabs.selectedViewController?.viewIfLoaded.map({ pagingView.isDescendant(of: $0) }) == true else {
            suspend()
            return
        }

        let bar = tabs.tabBar
        if observedBar !== bar {
            observedBar = bar
            barObservations = [
                bar.observe(\.frame) { [weak self, weak pagingView] _, _ in
                    self?.requestUpdate(in: pagingView)
                },
                bar.observe(\.isHidden) { [weak self, weak pagingView] _, _ in
                    self?.requestUpdate(in: pagingView)
                },
                bar.observe(\.alpha) { [weak self, weak pagingView] _, _ in
                    self?.requestUpdate(in: pagingView)
                }
            ]
        }

        if activeList !== list {
            restoreListInset()
            activeList = list
            baselineBottom = list.contentInset.bottom
            listObservations = [
                list.observe(\.adjustedContentInset) { [weak self, weak pagingView] _, _ in
                    self?.requestUpdate(in: pagingView)
                },
                list.observe(\.contentInset) { [weak self, weak pagingView] _, _ in
                    self?.requestUpdate(in: pagingView)
                },
                list.observe(\.frame) { [weak self, weak pagingView] _, _ in
                    self?.requestUpdate(in: pagingView)
                }
            ]
        }

        if !hostReplacedBinding, boundScrollView !== list {
            if !ownsBinding {
                previousEdgeScrollView = host.contentScrollView(for: .bottom)
                ownsBinding = true
            }
            boundScrollView = list
            host.setContentScrollView(list, for: .bottom)
            requestUpdate(in: pagingView)
        }

        let currentBottom = list.contentInset.bottom
        if currentBottom != writtenBottom {
            baselineBottom = currentBottom
            writtenBottom = nil
        }
        let systemBottom = max(0, list.adjustedContentInset.bottom - currentBottom)
        let overlap = tabs.isTabBarHidden ? 0 : bottomOverlap(of: list, by: bar, in: window, tabContent: tabs.view)
        let targetBottom = baselineBottom + max(0, overlap - systemBottom)
        if abs(targetBottom - currentBottom) > 0.001 {
            writtenBottom = targetBottom
            writeBottom(targetBottom, to: list)
        }
    }

    /// 只归还仍由库持有的 UIKit 绑定和底部 inset。
    func suspend() {
        restoreListInset()
        if ownsBinding, let host, host.contentScrollView(for: .bottom) === boundScrollView {
            host.setContentScrollView(previousEdgeScrollView, for: .bottom)
        } else if ownsBinding {
            hostReplacedBinding = true
        }
        ownsBinding = false
        boundScrollView = nil
        previousEdgeScrollView = nil
        observedBar = nil
        barObservations.removeAll()
    }

    nonisolated private func requestUpdate(in pagingView: JXPagingView?) {
        // UIKit 的几何和 inset 在主线程修改。延后到下一轮读取完整布局结果。
        guard Thread.isMainThread else { return }
        MainActor.assumeIsolated {
            guard !needsUpdate else { return }
            needsUpdate = true
            Task { @MainActor [weak self, weak pagingView] in
                self?.needsUpdate = false
                pagingView?.updateTabBarScrollEdge()
            }
        }
    }

    private func restoreListInset() {
        listObservations.removeAll()
        if let list = activeList, let writtenBottom, list.contentInset.bottom == writtenBottom {
            writeBottom(baselineBottom, to: list)
        }
        writtenBottom = nil
        activeList = nil
    }

    private func writeBottom(_ bottom: CGFloat, to list: UIScrollView) {
        isWritingListInset = true
        defer { isWritingListInset = false }
        list.contentInset.bottom = bottom
    }

    private func bottomOverlap(of list: UIScrollView, by bar: UITabBar, in window: UIWindow, tabContent: UIView) -> CGFloat {
        guard bar.window === window else { return 0 }
        var view: UIView? = bar
        while let ancestor = view, ancestor !== window {
            guard !ancestor.isHidden, ancestor.alpha > 0.01 else { return 0 }
            view = ancestor.superview
        }

        var viewport = list.convert(list.bounds, to: window).intersection(window.bounds)
        var parent = list.superview
        while let ancestor = parent, ancestor !== window {
            if ancestor.clipsToBounds {
                viewport = viewport.intersection(ancestor.convert(ancestor.bounds, to: window))
            }
            parent = ancestor.superview
        }
        let barFrame = bar.convert(bar.bounds, to: window).intersection(window.bounds)
        let tabFrame = tabContent.convert(tabContent.bounds, to: window)
        guard barFrame.midY >= tabFrame.midY, viewport.intersects(barFrame) else { return 0 }
        // 浮动底栏下方的屏幕区域仍属于遮挡范围，末行应滚到栏上方。
        return viewport.maxY - max(viewport.minY, barFrame.minY)
    }
}
