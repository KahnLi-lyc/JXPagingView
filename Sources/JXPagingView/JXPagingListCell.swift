import UIKit

/// 复用时更新库提供的默认定位标识，保留宿主设置的标识。
final class JXPagingListCell: UICollectionViewCell {
    private var defaultAccessibilityIdentifier: String?

    func updateAccessibilityIdentifier(_ identifier: String) {
        if accessibilityIdentifier == nil || accessibilityIdentifier == defaultAccessibilityIdentifier {
            accessibilityIdentifier = identifier
        }
        defaultAccessibilityIdentifier = identifier
    }
}
