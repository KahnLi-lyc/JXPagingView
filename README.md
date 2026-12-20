> 自有 master 现面向 Swift 6.0+ 工具链、Swift 6 语言模式和 iOS 16+。
> 3.0.0 增加 iOS 26 原生底栏的滚动边缘集成。升级见 [3.0.0 迁移指南](docs/3.0.0-MIGRATION.md)和 [Swift 6 迁移指南](docs/SWIFT6_MIGRATION.md)。

# JXPagingView — Independently maintained SwiftPM fork

A Swift UIKit paging container for vertically coordinated headers and horizontally
paged lists. This fork ships the upstream Swift implementation as one SwiftPM
library; Objective-C, vendored example dependencies, and CocoaPods distribution
are intentionally absent from the maintained `master` distribution.

## Provenance and license

- Fork: https://github.com/KahnLi-lyc/JXPagingView (`master` maintenance branch).
- Upstream: https://github.com/pujiaxin33/JXPagingView
- Exact base: `a55dd07adfa9729677e2287943af5aa40f5df31f` (2.1.3).
- The original [MIT license](LICENSE) and Swift source author notices are retained.
- [Upstream documentation and examples at the base revision](https://github.com/pujiaxin33/JXPagingView/tree/a55dd07adfa9729677e2287943af5aa40f5df31f)
  remain available in the upstream repository.

## Swift Package Manager

Add `https://github.com/KahnLi-lyc/JXPagingView` and pin a reviewed full commit
from `master` or select the fork’s 3.0.0 release. Link product `JXPagingView`, then `import JXPagingView`.
The old `spm` branch is frozen for existing consumers. See the
[branching guide](docs/BRANCHING.md) for maintenance and upstream updates.

The package target uses `path: "Sources"`, `sources: ["JXPagingView"]`, Swift 6
language mode, and copies `PrivacyInfo.xcprivacy` into its SwiftPM resource bundle.
The library sources live under `Sources/JXPagingView`. The main
classes are `JXPagingView`, `JXPagingListContainerView`, `JXPagingListRefreshView`,
and `JXPagingSmoothView`.

Lists conform to `JXPagingViewListViewDelegate`; `JXPagingViewDelegate` supplies
header, pinned header, and list configuration. Keep segmented selection and the
list container's logical index in sync. This fork preserves upstream paging and
layout behavior; text direction and any visual mirroring belong to the host's
layout policy.

## SwiftFormat

Run `scripts/swiftformat.sh --lint` to check the library, tests, UIKit Demo, and
Swift consumer fixtures with SwiftFormat 0.64.8. The local and CI checks use
the same pinned macOS release, verify its SHA-256 and binary version, and
preserve upstream source headers. The download cache defaults to `.build/swiftformat`
and can be overridden with `SWIFTFORMAT_CACHE_DIR`.

## Verification

Use Xcode with a dedicated booted iOS Simulator:

```sh
scripts/verify-release.sh <simulator-uuid> <fresh-output-directory>
```

Verification runs the SwiftPM tests, a UIKit Demo with a native tab bar, and both Swift language mode consumer fixtures.
See [maintenance](docs/MAINTENANCE.md) and [recorded validation](docs/VALIDATION.md).
