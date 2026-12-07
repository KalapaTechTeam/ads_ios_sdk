//
//  MiniAppDemoViewController.swift
//  KalapaAdsDemo
//
//  Created by thachlh on 29/10/26.
//

import KalapaAdsSDK
import UIKit

/// `AdsSession.openMiniApp` with no ad on screen, as an app would call it after a notification tap.
final class MiniAppDemoViewController: UIViewController {

    /// Refused in every build: the SDK opens only `https`.
    private static let insecureURL = "http://uat.moneyiq.vn/mini-app"
    /// Any `https` domain opens; there is no allow-list.
    private static let otherDomainURL = "https://example.com/"

    private let stack = UIStackView()
    private let urlField = UITextField()
    private let logTextView = UITextView()
    private var log: EventLog!

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Mở mini-app trực tiếp"
        view.backgroundColor = UIColor(named: "Background")
        layout()
        log = EventLog(textView: logTextView)
        log.add("ready", "URL của app demo: \(DemoSettings.current.miniAppURL ?? "chưa cấu hình")")
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        DemoNotifications.shared.onLog = { [weak self] tag, message, tone in
            self?.log.add(tag, message, tone: tone)
        }
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        // The mini-app covers this screen without removing it: keep logging here while it is open.
        if isMovingFromParent {
            DemoNotifications.shared.onLog = nil
        }
    }

    private func layout() {
        stack.axis = .vertical
        stack.spacing = 12
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)

        urlField.text = "https://uat.moneyiq.vn/mini-app?creative_id=P5-C&persona_id=P5"
        urlField.borderStyle = .roundedRect
        urlField.font = .systemFont(ofSize: 14, weight: .medium)
        urlField.keyboardType = .URL
        urlField.autocapitalizationType = .none
        urlField.autocorrectionType = .no
        urlField.clearButtonMode = .whileEditing

        stack.addArrangedSubview(makeLabel("URL", size: 13, weight: .medium))
        stack.addArrangedSubview(urlField)
        stack.addArrangedSubview(makeButton("Mở URL của app demo", action: #selector(didTapDefault)))
        stack.addArrangedSubview(makeButton("Mở URL đã nhập", action: #selector(didTapGivenURL)))
        stack.addArrangedSubview(makeButton("Mở domain khác (example.com)", action: #selector(didTapOtherDomain)))
        stack.addArrangedSubview(makeButton("Mở URL http (bị từ chối)", action: #selector(didTapInsecure)))
        stack.addArrangedSubview(makeButton("Gửi thông báo mở URL đã nhập (sau 5 giây)", action: #selector(didTapNotify)))
        let notifyNote = makeLabel("Gửi xong, có thể ở lại app, về màn hình chính hoặc vuốt tắt app rồi bấm thông báo. Ô URL để trống thì mở URL của app demo (Cài đặt). Nút Đóng của SDK chỉ hiện khi trang đang tải lần đầu và ở màn lỗi.", size: 12, weight: .regular)
        notifyNote.numberOfLines = 0
        notifyNote.textColor = UIColor(named: "TextSecondary")
        stack.addArrangedSubview(notifyNote)

        logTextView.isEditable = false
        logTextView.backgroundColor = UIColor(named: "Card")
        logTextView.layer.cornerRadius = 12
        logTextView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(logTextView)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 16),
            stack.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -20),
            logTextView.topAnchor.constraint(equalTo: stack.bottomAnchor, constant: 16),
            logTextView.leadingAnchor.constraint(equalTo: stack.leadingAnchor),
            logTextView.trailingAnchor.constraint(equalTo: stack.trailingAnchor),
            logTextView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -16),
        ])
    }

    private func makeLabel(_ text: String, size: CGFloat, weight: UIFont.Weight) -> UILabel {
        let label = UILabel()
        label.text = text
        label.font = .systemFont(ofSize: size, weight: weight)
        label.textColor = UIColor(named: "TextPrimary")
        return label
    }

    private func makeButton(_ title: String, action: Selector) -> UIButton {
        var configuration = UIButton.Configuration.filled()
        configuration.title = title
        configuration.baseBackgroundColor = UIColor(named: "Primary")
        configuration.cornerStyle = .large
        let button = UIButton(configuration: configuration)
        button.addTarget(self, action: action, for: .touchUpInside)
        return button
    }

    @objc private func didTapDefault() {
        open(DemoSettings.current.miniAppURL.flatMap(URL.init(string:)))
    }

    @objc private func didTapGivenURL() {
        let text = urlField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard let url = URL(string: text), !text.isEmpty else {
            log.add("invalid", "Không đọc được URL đã nhập", tone: .failure)
            return
        }
        open(url)
    }

    @objc private func didTapOtherDomain() {
        open(URL(string: Self.otherDomainURL))
    }

    @objc private func didTapInsecure() {
        open(URL(string: Self.insecureURL))
    }

    @objc private func didTapNotify() {
        view.endEditing(true)
        let text = urlField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard let url = text.isEmpty ? DemoSettings.current.miniAppURL.flatMap(URL.init(string:)) : URL(string: text) else {
            log.add("invalid", "Không đọc được URL", tone: .failure)
            return
        }
        DemoNotifications.shared.schedule(url: url, after: 5) { [weak self] error in
            if let error = error {
                self?.log.add("notification", error, tone: .failure)
            } else {
                self?.log.add("notification", "Thông báo sẽ đến sau 5 giây", tone: .progress)
            }
        }
    }

    /// Events come back through the session's listener, `DemoNotifications`, which logs here.
    private func open(_ url: URL?) {
        view.endEditing(true)
        guard let url = url else {
            log.add("invalid", "Chưa có URL: nhập URL hoặc cấu hình trong Cài đặt", tone: .failure)
            return
        }
        log.add("open", url.absoluteString, tone: .progress)
        DemoAds.session.openMiniApp(url: url, attribution: DemoSettings.current.clickAttribution, from: self)
    }
}
