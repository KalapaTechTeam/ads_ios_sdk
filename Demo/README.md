# KalapaAdsDemo

App iOS mẫu tích hợp [KalapaAdsSDK](../README.md) qua Swift Package Manager, giống cách một app đối tác sẽ làm. Dùng để xem thử các loại quảng cáo, mini-app và luồng mở mini-app từ thông báo trên thiết bị thật hoặc simulator, và để tham khảo code tích hợp.

## Chạy app

Yêu cầu: Xcode 16 trở lên.

```bash
open Demo/KalapaAdsDemo.xcodeproj
```

Lần mở đầu tiên Xcode tự tải package `KalapaAdsSDK` từ GitHub (bản `0.2.x` mới nhất, từ `0.2.1`).

Chạy trên simulator không cần cấu hình gì thêm. Chạy trên máy thật thì vào target **KalapaAdsDemo → Signing & Capabilities**, chọn Team của anh/chị, và đổi Bundle Identifier nếu cần.

App kết nối server quảng cáo thật. Mini-app mặc định là bản UAT (`https://uat.moneyiq.vn/mini-app`), nên test không tạo hồ sơ vay thật.

## Các màn hình

| Màn | Nội dung |
|---|---|
| **Native Ads** | 1–3 vị trí native ad (UIKit) với các template strip, promo card, product card. Bấm vào ad để mở mini-app. Log ghi các sự kiện load, impression, viewable, click, đóng, mini-app |
| **SwiftUI** | Native ad đặt trong một feed SwiftUI bằng `NativeAdSlot` |
| **Banner** / **Interstitial** | Định dạng quảng cáo HTML |
| **Mini-app trực tiếp** | `session.openMiniApp` không qua quảng cáo: URL của app demo, URL tự nhập, domain khác, URL `http` (bị từ chối), và gửi thông báo thử |
| **Settings** (biểu tượng bánh răng) | Ad unit, thông tin user gửi sang mini-app, URL mini-app của app demo, ký click, server quảng cáo |

## Settings

| Mục | Ý nghĩa |
|---|---|
| Ad unit native | Một hoặc nhiều ad unit, cách nhau bằng dấu phẩy. Các vị trí ở màn Native lần lượt dùng từng ad unit |
| `user_id`, `full_name`, `phone_number`, `amount`, `period` | Truyền vào `AdsConfig`, được SDK gắn vào URL mini-app. Để trống thì SDK không gửi; giá trị sai bị SDK bỏ và ghi log `PROFILE_FIELD_DROPPED` |
| URL mini-app của app demo | Màn Mini-app trực tiếp và thông báo mở URL này khi ô URL để trống. SDK không có URL mặc định |
| Ký click (`source`, signing key) | Truyền vào `ClickAttribution`. Mặc định là cặp test, MoneyIQ không chấp nhận chữ ký này; nhập cặp MoneyIQ cấp để thử thật. Để trống cả hai thì không ký |
| `baseUrl`, `count`, `timeout` | Server quảng cáo, số ad mỗi lần tải, thời gian chờ. Để trống dùng mặc định của SDK |

Sửa xong là áp dụng ngay: app đóng session cũ (`session.close()`) và mở session mới với config mới, như khi app đối tác đổi user. Config sai (ví dụ `baseUrl` không phải `https`) thì SDK từ chối và app giữ config cũ.

## Thử mở mini-app từ thông báo

1. Vào **Mini-app trực tiếp**.
2. Nhập URL, hoặc để trống để mở URL của app demo.
3. Bấm **Gửi thông báo mở URL đã nhập (sau 5 giây)**. Lần đầu app hỏi quyền gửi thông báo.
4. Trong 5 giây đó, thử một trong ba trường hợp:
   - ở lại trong app;
   - về màn hình chính của máy;
   - vuốt tắt hẳn app.
5. Bấm vào thông báo: mini-app mở. Kết quả hiện trong log của màn, hoặc bằng alert nếu màn đó không mở.

## Code tích hợp nên xem

| File | Nội dung |
|---|---|
| [AppDelegate.swift](KalapaAdsDemo/App/AppDelegate.swift) | Gọi `KalapaAds.start` và giữ `AdsSession`, đặt delegate thông báo ngay khi app khởi động |
| [DemoSettings.swift](KalapaAdsDemo/Common/DemoSettings.swift) | Dựng `AdsConfig` (kèm `logHandler` in log của SDK ra console) và `ClickAttribution` |
| [SettingsViewController.swift](KalapaAdsDemo/Screens/Settings/SettingsViewController.swift) | Đổi user: `close()` session cũ, `KalapaAds.start` session mới |
| [NativeDemoViewController.swift](KalapaAdsDemo/Screens/Native/NativeDemoViewController.swift) | `session.makeController` + `NativeAdView`, `setPlacement`, xử lý `NativeAdControllerDelegate` |
| [SwiftUIDemoView.swift](KalapaAdsDemo/Screens/SwiftUI/SwiftUIDemoView.swift) | `@StateObject NativeAdController` + `NativeAdSlot` |
| [MiniAppDemoViewController.swift](KalapaAdsDemo/Screens/MiniApp/MiniAppDemoViewController.swift) | `session.openMiniApp(url:attribution:from:)` |
| [DemoNotifications.swift](KalapaAdsDemo/Common/DemoNotifications.swift) | Gửi local notification và mở mini-app khi user bấm vào |

Log của SDK in ra console Xcode với tiền tố `[KalapaAds]`. Ý nghĩa các mã lỗi: [docs/ERRORS.md](../docs/ERRORS.md).
