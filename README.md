# KalapaAdsSDK cho iOS

Hướng dẫn tích hợp Kalapa Ads SDK vào app iOS.

SDK hiển thị quảng cáo của Kalapa Ads Network, chủ yếu là sản phẩm tài chính như vay và thẻ tín dụng. SDK có:

- **Native ad:** quảng cáo vẽ bằng UIKit theo 3 template `strip`, `promo_card`, `product_card`. Dùng được với UIKit và SwiftUI.
- **Mini-app:** khi user bấm ad, SDK mở trang mini-app toàn màn hình. App cũng có thể tự mở mini-app không qua ad, ví dụ khi user bấm thông báo.
- **Banner và interstitial dạng HTML:** định dạng cũ chuyển sang từ KalapaScoreSDK, xem [mục 8](#8-banner-và-interstitial-định-dạng-cũ).

Mã lỗi và log: [docs/ERRORS.md](docs/ERRORS.md).

---

## 1. Yêu cầu

| | |
|---|---|
| iOS | 15.1 trở lên |
| Swift | 5.9 trở lên |
| Cài đặt | Swift Package Manager (khuyên dùng) hoặc CocoaPods |
| Framework hệ thống | UIKit, WebKit, SwiftUI, Combine (tự link) |

## 2. Cài đặt

SDK được phát hành dạng binary (`KalapaAdsSDK.xcframework` kèm `KalapaAdsSDK.bundle`) trên [GitHub](https://github.com/KalapaTechTeam/ads_ios_sdk/releases). Khi build, Xcode (SPM) hoặc CocoaPods tự copy `KalapaAdsSDK.bundle` (giao diện các template, màn mini-app, privacy manifest) vào app; app không cần làm gì thêm.

### 2.1 Swift Package Manager (khuyên dùng)

Trong Xcode: **File → Add Package Dependencies…**, nhập URL:

```
https://github.com/KalapaTechTeam/ads_ios_sdk
```

Chọn **Dependency Rule: Up to Next Minor Version** từ `0.2.1`, rồi thêm product `KalapaAdsSDK` vào target của app.

Hoặc trong `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/KalapaTechTeam/ads_ios_sdk", .upToNextMinor(from: "0.2.1")),
],
targets: [
    .target(name: "YourApp", dependencies: [
        .product(name: "KalapaAdsSDK", package: "ads_ios_sdk"),
    ]),
]
```

Khi SDK còn ở `0.x`, bản minor mới (`0.3.0`) có thể đổi API, nên dùng **Up to Next Minor**, không dùng Up to Next Major.

**Cập nhật lên bản mới:** Xcode → **File → Packages → Update to Latest Package Versions**, hoặc sửa version trong dependency rule.

### 2.2 CocoaPods

CocoaPods trunk đã ngừng nhận bản mới từ 02/12/2026, nên `pod 'KalapaAdsSDK', '~> 0.2'` không tìm thấy bản `0.2.0` trở đi. Trỏ thẳng tới podspec trên GitHub, theo đúng version cần dùng:

```ruby
platform :ios, '15.1'

target 'YourApp' do
  use_frameworks!
  pod 'KalapaAdsSDK', :podspec => 'https://raw.githubusercontent.com/KalapaTechTeam/ads_ios_sdk/0.2.1/KalapaAdsSDK.podspec'
end
```

Rồi chạy `pod install`. **Cập nhật lên bản mới:** đổi `0.2.1` trong URL thành version mới rồi chạy `pod update KalapaAdsSDK`.

### 2.3 Nâng cấp từ 0.1.x

Bản 0.2 đổi API. Các chỗ cần sửa:

- `KalapaAds.initialize(config:)` → `let session = try KalapaAds.start(config)`, app tự giữ `session` ([mục 3](#3-khởi-tạo)).
- `KalapaAdsConfig` → `AdsConfig`. `amount` là `Int64?` thay vì `String?`. Bỏ `miniAppURL`, `miniAppAllowedHosts`, `allowsInsecureURLs`; `requestTimeout` → `timeout`.
- `NativeAdController(adUnitId:)` → `session.makeController(adUnitId:)`.
- `KalapaAds.openMiniApp(...)` → `session.openMiniApp(url:from:)`: luôn truyền URL và màn hình để present; kết quả báo về `session.miniAppListener`.
- `MiniAppEvent.adId` là `String?`: `nil` với mini-app mở bằng `openMiniApp`.

## 3. Khởi tạo

Gọi `KalapaAds.start` với config của user hiện tại. Hàm trả về một `AdsSession`: **app tự giữ session này** trong suốt thời gian hiển thị ad, SDK không giữ hộ. Controller, mini-app và event đều đi qua session.

```swift
import KalapaAdsSDK

final class AppAds {
    static let shared = AppAds()
    private(set) var session: AdsSession?

    /// Gọi khi user đăng nhập, hoặc lúc app khởi động nếu đã có user.
    @MainActor
    func start(for user: User) throws {
        session?.close()
        session = try KalapaAds.start(AdsConfig(
            userId: user.idCardNumber,
            fullName: user.fullName,
            phoneNumber: user.phone,
            amount: 50000000,
            period: "12",
            logHandler: { level, action, screenId, data, metadata in
                print("[KalapaAds] \(level.stringValue) \(action) @\(screenId) \(data)")
            }
        ))
    }

    /// Gọi khi user đăng xuất.
    @MainActor
    func stop() {
        session?.close()
        session = nil
    }
}
```

**Đổi user (đăng xuất rồi đăng nhập user khác):** gọi `close()` trên session cũ rồi `start` session mới với config của user mới. Config của một session không đổi được.

`close()`:
- dispose mọi controller của session; request load đang chạy bị huỷ và không gọi callback nữa;
- đóng mini-app do session này mở, với `reason = HOST_DISMISS`;
- dừng gửi event. Event chưa gửi được giữ lại trên máy và được session sau gửi tiếp.

Sau `close()`, gọi `load()` trên controller của session trả `.failed(SESSION_CLOSED)`; gọi `openMiniApp` thì `miniAppListener` nhận `.openFailed(adId: nil, error: SESSION_CLOSED)`.

Gọi `start` nhiều lần sẽ tạo nhiều session độc lập, mỗi session một hàng đợi event riêng. Dù có bao nhiêu session, mỗi lúc chỉ mở được một mini-app.

### `AdsConfig`

Mọi tham số đều không bắt buộc.

| Tham số | Kiểu | Mặc định | Ý nghĩa |
|---|---|---|---|
| `userId` | `String?` | `nil` | Số CCCD của user (`id_card_number`). Dùng `String` để giữ số 0 ở đầu |
| `fullName` | `String?` | `nil` | Họ tên. Chỉ gồm chữ (có dấu), khoảng trắng và `'` `.` `-`, ví dụ `"Nguyễn Văn A"`, `"O'Neil-Smith Jr."`. Có số hoặc ký tự khác thì bị bỏ |
| `phoneNumber` | `String?` | `nil` | Số điện thoại |
| `amount` | `Int64?` | `nil` | Số tiền vay mong muốn (VND), từ `0` trở lên. Số âm bị bỏ |
| `period` | `String?` | `nil` | Kỳ hạn vay (tháng), từ `"1"` đến `"999"`, không có số 0 ở đầu. Giá trị khác bị bỏ |
| `baseUrl` | `URL` | `https://ads.kalapa.vn` | Server quảng cáo, dùng cho cả load ad và gửi event. Phải là `https` ở mọi bản build. Để test UAT thì truyền URL UAT |
| `count` | `Int` | `10` | Số ad xin mỗi lần load, từ 1 đến 50 |
| `timeout` | `TimeInterval` | `15` | Thời gian tối đa cho một lần load ad (giây), từ 1 đến 120. Quá thời gian thì load trả `TIMEOUT` |
| `idGenerator` | `(() -> String)?` | `nil` | Hàm tạo id riêng cho event và phiên hiển thị. Không truyền thì SDK tự tạo |
| `logHandler` | `KLPAdLogHandler?` | `nil` | Nhận mọi log của SDK, xem [mục 7](#7-log-và-lỗi) |

`baseUrl` không phải `https`, `count` ngoài 1…50 hoặc `timeout` ngoài 1…120 giây thì `KalapaAds.start` ném `KLPAdError` mã `INVALID_CONFIG`, với `field` là tên tham số sai.

`userId`, `fullName`, `phoneNumber`, `amount` và `period` được gắn vào URL mini-app để user không phải nhập lại. Field nào để `nil` thì SDK không gửi field đó. Field có giá trị sai (chuỗi rỗng, hoặc sai quy tắc trong bảng) cũng không được gửi: `KalapaAds.start` vẫn chạy bình thường, SDK chỉ ghi log `WARNING` `PROFILE_FIELD_DROPPED` với tên field, không ghi giá trị.

SDK chỉ dùng `https`, ở mọi bản build (cả Debug): `baseUrl`, `target_url` của ad và URL truyền vào `openMiniApp`. Môi trường test dùng URL UAT `https`.

---

## 4. Native ad với UIKit

Mỗi vị trí đặt ad cần hai thứ:
- `NativeAdController`: giữ trạng thái và dữ liệu của ad.
- `NativeAdView`: view hiển thị ad.

Controller được tạo từ session: `session.makeController(adUnitId:)`. **App giữ controller** (ví dụ trong view controller của màn hình). View có thể bị tạo lại, ví dụ khi cell được tái sử dụng, nhưng controller thì phải giữ nguyên.

```swift
import KalapaAdsSDK

final class HomeViewController: UIViewController {

    private let adController: NativeAdController
    private let adView = NativeAdView()

    init(adsSession: AdsSession) {
        adController = adsSession.makeController(adUnitId: "<ad unit id>")
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        adController.delegate = self
        adView.controller = adController
        adView.isHidden = true

        adView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(adView)
        NSLayoutConstraint.activate([
            adView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 16),
            adView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            adView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            // Chiều cao lấy theo template, qua intrinsicContentSize
        ])
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        if adController.state == .idle {
            adController.load()
        }
    }

    deinit {
        let controller = adController
        Task { @MainActor in controller.dispose() }
    }
}

extension HomeViewController: NativeAdControllerDelegate {
    func nativeAdController(_ controller: NativeAdController, didFinishLoading result: NativeAdLoadResult) {
        switch result {
        case .loaded:
            adView.isHidden = false
        case .noFill, .failed:
            adView.isHidden = true
        }
    }

    func nativeAdController(_ controller: NativeAdController, didRequestClose info: NativeAdEventInfo) {
        adView.isHidden = true   // user bấm × trên strip
    }
}
```

### Kích thước

| Template | Kích thước tối thiểu của `NativeAdView` |
|---|---|
| `strip` | 320 × 80 |
| `promo_card`, `product_card` | 320 × 250 |

Template giãn ra theo chiều rộng của view và giữ nguyên chiều cao.

- Nên đặt view vào layout **trước khi gọi `load()`**. Khi đó SDK biết kích thước slot và tự bỏ qua các ad không vừa.
- Nếu slot nhỏ hơn template, load trả về `.failed(SLOT_TOO_SMALL)`. Slot co lại sau khi ad đã hiện (ví dụ xoay màn hình) cũng cho lỗi này.

### Vòng đời

| Hàm | Khi nào gọi |
|---|---|
| `load(datasetId:)` | Load hoặc load lại ad. Load lại sẽ kết thúc phiên hiển thị hiện tại. `datasetId` chỉ dùng khi Kalapa yêu cầu |
| `dispose()` | Khi bỏ hẳn vị trí ad. Gọi nhiều lần cũng không sao. Sau `dispose()`, các lần gọi `load()` đều không có tác dụng |
| `setVisibleRatio(_:)` | Khi app biết rõ hơn SDK phần ad đang hiển thị (0...1), ví dụ ad bị UI của app che. Truyền `nil` để SDK tự đo lại |
| `setPlacement(_:)` | Đặt tên vị trí của ad trong app, ví dụ `"home"`. Giá trị được trả lại trong `info.placement` của các event delegate xảy ra sau đó. Không được gắn vào URL mini-app, không gửi về Kalapa. Truyền `nil` để xoá |

`controller.state` có các giá trị `idle`, `loading`, `ready(NativeAd)`, `noFill`, `failed(KLPAdError)`, `hidden` (user đã đóng), `disposed`.

### `NativeAdControllerDelegate`

Mọi hàm đều không bắt buộc và đều được gọi trên main thread.

| Hàm | Khi nào |
|---|---|
| `didFinishLoading(_:)` | Load xong: `.loaded`, `.noFill` hoặc `.failed` |
| `didRecordImpression(_:)` | Ad bắt đầu hiện trên màn hình; mỗi phiên hiển thị chỉ gọi một lần |
| `didRecordViewableImpression(_:)` | Ad hiện từ 50% diện tích trở lên, liên tục 1 giây |
| `didClick(_:)` | User bấm ad. Hai lần bấm cách nhau dưới 1 giây chỉ tính một |
| `didRequestClose(_:)` | User bấm × trên `strip`; ad đã bị ẩn, app thu gọn slot nếu cần |
| `didRequestInfo(_:)` | User bấm nhãn "Quảng cáo" |
| `didReceive(_ miniAppEvent:)` | Mini-app mở được, mở lỗi, hoặc đã đóng, xem [mục 6](#6-mini-app) |

`NativeAdEventInfo` gồm `adId`, `adUnitId`, `displaySessionId` và `placement` (giá trị `setPlacement` lúc event xảy ra, `nil` nếu chưa đặt).

SDK tự gửi event display/click về Kalapa. App không cần gọi API nào.

### Trong `UITableView` / `UICollectionView`

Giữ controller theo vị trí trong danh sách, không giữ theo cell. Khi cấu hình cell thì gán `cell.adView.controller = controllerForRow`. Gán controller cho view mới không tính thêm impression.

---

## 5. Native ad với SwiftUI

```swift
import KalapaAdsSDK
import SwiftUI

struct FeedView: View {
    @StateObject private var ad: NativeAdController

    init(adsSession: AdsSession) {
        _ad = StateObject(wrappedValue: adsSession.makeController(adUnitId: "<ad unit id>"))
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                // ... nội dung
                NativeAdSlot(controller: ad)
                    .frame(maxWidth: .infinity)
            }
        }
        .onAppear {
            if ad.state == .idle { ad.load() }
        }
    }
}
```

`NativeAdSlot` tự lấy kích thước theo template đã load. Khi chưa có ad thì slot có kích thước 0, nên không cần tự ẩn. `NativeAdController` là `ObservableObject`, nên view tự cập nhật theo `ad.state`.

---

## 6. Mini-app

### 6.1 Mở từ ad

User bấm ad thì SDK tự mở mini-app toàn màn hình, app không cần làm gì. URL được lấy từ `target_url` mà server trả về, cộng thêm:

| Tham số | Lấy từ |
|---|---|
| `user_id`, `full_name`, `phone_number`, `amount`, `period` | `AdsConfig` của session |
| `source`, `click_id`, `click_sig` | `ClickAttribution` truyền vào `makeController` (mục 6.5) |

SDK bỏ `placement={placement}` khỏi `target_url`. Nếu `target_url` đã có sẵn một trong các tham số trên, SDK xoá bản có sẵn rồi thêm giá trị của mình vào cuối, nên mỗi tham số chỉ xuất hiện một lần. Các tham số khác của `target_url` giữ nguyên. `openMiniApp(url:)` cũng tạo URL theo đúng các bước này.

Mỗi lúc chỉ mở được một mini-app.

### 6.2 Theo dõi mini-app

Mini-app mở từ ad báo về qua `NativeAdControllerDelegate.didReceive(_ miniAppEvent:)`. `AdsSession.miniAppListener` nhận event của mọi vị trí ad của session, và là nơi duy nhất nhận event của `openMiniApp` (mục 6.3), với `adId = nil`:

```swift
final class MiniAppTracker: MiniAppEventListener {
    func miniApp(didReceive event: MiniAppEvent) {
        switch event {
        case .opened(let adId, let sessionId): break
        case .openFailed(let adId, let error): print(error)   // xem docs/ERRORS.md
        case .closed(let adId, let sessionId, let reason, let result): break
        }
    }
}

// Giữ tham chiếu mạnh tới tracker; listener là weak.
session.miniAppListener = tracker
```

`reason` cho biết mini-app đóng vì sao: `CALLBACK` (trang tự đóng bằng cách điều hướng tới `kalapaads://v1/close?flow_id=...&nonce=...`, `kalapaads://adclose?type=close_ad` hoặc `los-miniapp://success|failure|cancel|close`), `CLOSE_BUTTON`, `BACK_AT_ROOT` (vuốt back ở trang đầu), `HOST_DISMISS`. `result` (`SUCCESS`, `FAILURE`, `CANCEL`, `CLOSE`) chỉ có khi `reason` là `CALLBACK`. Đây là điều trang báo lại, không phải xác nhận nghiệp vụ từ backend.

### Nút đóng của SDK

Màn mini-app hiện nút × của SDK ở góc trên bên phải, đè lên trang web, giống nhau khi mở từ ad (6.1) và khi mở bằng `openMiniApp` (6.3):

| Lúc | Nút × của SDK |
|---|---|
| Đang tải trang đầu tiên | Hiện |
| Trang đã tải xong | Ẩn: trang tự có header và nút đóng |
| Màn lỗi (mất mạng, trang lỗi, trang bị crash) | Hiện, cho tới khi bấm "Thử lại" và trang tải xong |

Bấm nút × thì mini-app đóng với `reason = CLOSE_BUTTON`. App không bật tắt được nút này.

Khi nút × đã ẩn, user đóng mini-app bằng:
- nút đóng hoặc nút hoàn tất của chính trang (trang gọi callback, `reason = CALLBACK`);
- vuốt từ mép trái màn hình khi đang ở trang đầu tiên (`reason = BACK_AT_ROOT`). Ở các trang sau, vuốt từ mép trái là quay lại trang trước.

Mini-app không đóng được bằng cách vuốt xuống.

### 6.3 Mở mini-app không qua ad (ví dụ từ thông báo)

```swift
session.openMiniApp(url: URL(string: "https://moneyiq.vn/mini-app")!, from: viewController)
```

| Tham số | Ý nghĩa |
|---|---|
| `url` | Trang cần mở, bắt buộc. Domain nào cũng được, miễn là URL `https` hợp lệ. SDK không có URL mặc định |
| `from` | View controller của app dùng để present. SDK present từ màn hình đang được present trên cùng của nó, và không tự tìm màn hình trong window của app |

URL được tạo giống luồng ad (mục 6.1): thêm `user_id`, `full_name`, `phone_number`, `amount`, `period` từ `AdsConfig`. Vì SDK không giới hạn domain, app chỉ truyền URL của trang mình tin cậy.

Kết quả báo về `session.miniAppListener` (mục 6.2), với `adId = nil`:

| Event | Khi nào |
|---|---|
| `.openFailed(nil, MINIAPP_INVALID_URL)` | URL không phải `https` hoặc không hợp lệ |
| `.openFailed(nil, MINIAPP_ALREADY_OPEN)` | Đang có mini-app khác mở |
| `.openFailed(nil, MINIAPP_PRESENTATION_FAILED)` | Không present được từ `from` (ví dụ màn đó đang bị dismiss) |
| `.openFailed(nil, SESSION_CLOSED)` | Session đã `close()` |
| `.opened(nil, sessionId)`, rồi `.closed(nil, sessionId, reason, result)` | Mở được, rồi đóng |

`attribution` (không bắt buộc) ký URL như mục 6.5, mỗi lần gọi một `click_id` mới. Luồng này không gửi event về backend quảng cáo, kể cả CLICK.

### 6.4 Mở mini-app khi user bấm thông báo

Đặt delegate của `UNUserNotificationCenter` **ngay trong `didFinishLaunching`**. Nếu đặt muộn hơn, app sẽ không nhận được lượt bấm khi thông báo làm app khởi động từ trạng thái đã tắt.

```swift
import KalapaAdsSDK
import UserNotifications

@main
class AppDelegate: UIResponder, UIApplicationDelegate, UNUserNotificationCenterDelegate {

    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        try? AppAds.shared.start(for: currentUser)          // AppAds: xem mục 3
        UNUserNotificationCenter.current().delegate = self
        return true
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        // "mini_app_url" là khóa do app tự đặt trong payload thông báo.
        let url = (response.notification.request.content.userInfo["mini_app_url"] as? String)
            .flatMap(URL.init(string:))
        Task { @MainActor in
            // Màn hình gốc của app; SDK present từ màn đang được present trên cùng của nó.
            let root = UIApplication.shared.connectedScenes
                .compactMap { ($0 as? UIWindowScene)?.keyWindow?.rootViewController }
                .first
            if let url = url, let root = root {
                AppAds.shared.session?.openMiniApp(url: url, from: root)   // kết quả về miniAppListener
            }
            completionHandler()
        }
    }
}
```

App truyền màn hình gốc của window đang hiển thị. Cách này chạy được cả khi app đang mở, đang ở background, hoặc vừa khởi động từ thông báo.

---

### 6.5 Ký click cho MoneyIQ (`ClickAttribution`)

MoneyIQ cấp cho mỗi đối tác một `source` và một signing key. Truyền cặp này cho các vị trí ad dẫn về MoneyIQ và cho `openMiniApp`, để MoneyIQ biết click đến từ app của bạn:

```swift
let attribution = ClickAttribution(source: "<source>", signingKey: keyFromYourBackend)
let controller = session.makeController(adUnitId: "<ad unit id>", attribution: attribution)
session.openMiniApp(url: url, attribution: attribution, from: viewController)
```

- Mỗi lần user bấm ad (hoặc mỗi lần gọi `openMiniApp`), SDK sinh một `click_id` mới (UUID v4 chữ thường) và thêm `source`, `click_id`, `click_sig` vào cuối URL, sau các tham số profile. `click_sig` là HMAC-SHA256 của `click_id` với key. `click_id`, `click_sig` có sẵn trong URL luôn bị xoá; `source` có sẵn bị thay.
- Event CLICK gửi về Kalapa mang thêm `click_id` (cùng giá trị trong URL) và `source`. Chữ ký và key không bao giờ được gửi.
- `source` phải khớp `^[a-z0-9_-]{1,64}$` (chữ thường) và key không rỗng. Sai thì SDK bỏ cả attribution, URL không được ký, không báo lỗi ra app, chỉ ghi log `WARNING` `CLICK_ATTRIBUTION_DROPPED`.
- Không truyền `attribution` thì không ký, và `source` có sẵn trong URL được giữ nguyên.
- Key không xuất hiện trong log, event hay `description` (`ClickAttribution(source: <source>, signingKey: ***)`). URL trong log có `click_sig=***`.

Nên lấy key từ backend của bạn lúc chạy, không hard-code trong app.

## 7. Log và lỗi

Mọi lỗi đều là `KLPAdError`, với `code` (ví dụ `NO_VALID_CREATIVE`), `field`, `httpStatus` và `rejections`. Danh sách mã lỗi và cách xử lý: [docs/ERRORS.md](docs/ERRORS.md).

`logHandler` nhận mọi log của SDK trên main thread:

```swift
logHandler: { level, action, screenId, data, metadata in
    // level: KLPAdLogLevel (verbose, debug, info, warning, error)
    // action: "AD_LOAD_FAILED", "MINIAPP_OPEN_FAILED", …
    // screenId: "NATIVE_AD" hoặc "MINI_APP"
}
```

Log từ mức `INFO` trở lên được gửi về hệ thống log của Kalapa (`sdk-log.kalapa.vn`), giống eKYC và FaceOTP SDK. Log không chứa số CCCD, họ tên, số điện thoại, số tiền hay URL mini-app đầy đủ.

---

## 8. Banner và interstitial (định dạng cũ)

Đây là quảng cáo HTML chuyển sang từ KalapaScoreSDK. Hai định dạng này không cần `AdsSession`.

**Banner:**

```swift
let bannerView = KLPBannerView(adSize: .banner)       // 320×50; có .largeBanner, .mediumRectangle,
bannerView.adUnitID = "<ad unit id>"                  // .adaptiveBanner(for: width)…
bannerView.rootViewController = self
bannerView.delegate = self                            // KLPBannerViewDelegate
view.addSubview(bannerView)
bannerView.load(KLPRequest())
```

**Interstitial:**

```swift
KLPInterstitialAd.load(with: "<ad unit id>", request: KLPRequest(), adType: "interstitial") { result in
    switch result {
    case .success(let ad):
        ad.fullScreenContentDelegate = self           // KLPFullScreenContentDelegate
        ad.present(fromRootViewController: self)
    case .failure(let error):
        print(error)
    }
}
```

`adType` là `"interstitial"` (toàn màn hình) hoặc `"overlay"` (popup).

---

## 9. Checklist trước khi release

- [ ] Gọi `KalapaAds.start` khi có user và giữ `AdsSession` trả về. Khi user đăng xuất hoặc đổi user, gọi `close()` rồi `start` lại với config mới.
- [ ] URL truyền vào `openMiniApp` là URL production `https`, không phải UAT.
- [ ] Ad unit dẫn về MoneyIQ và `openMiniApp` tới MoneyIQ đều được truyền `ClickAttribution` với `source` và key production, key lấy từ backend.
- [ ] `NativeAdView` có kích thước ít nhất bằng template (320×80 hoặc 320×250).
- [ ] Ẩn slot khi nhận `.noFill`, `.failed` hoặc `didRequestClose`.
- [ ] Giữ `NativeAdController` theo vị trí đặt ad, không theo view hay cell. Gọi `dispose()` khi bỏ vị trí ad.
- [ ] Nếu mở mini-app từ thông báo: đặt delegate thông báo trong `didFinishLaunching`. Đã test cả lúc app đang mở, ở background và đã bị tắt.

## 10. Phiên bản

| Version | Ngày | Thay đổi |
|---|---|---|
| 0.2.1 | 07/12/2026 | Sửa lỗi cài qua Swift Package Manager: template native thiếu icon và nhãn "Quảng cáo". Dùng bản này thay 0.2.0 |
| 0.2.0 | 07/12/2026 | Cài qua Swift Package Manager. `AdsSession` thay `initialize`, `ClickAttribution` ký click cho MoneyIQ, `setPlacement`, kiểm tra profile, `baseUrl`/`count`/`timeout`. Xem [mục 2.3](#23-nâng-cấp-từ-01x) để nâng cấp |
| 0.1.0 | 02/11/2026 | Bản đầu tiên: native ad (UIKit, SwiftUI), mini-app, `openMiniApp`, log lỗi, banner và interstitial |
