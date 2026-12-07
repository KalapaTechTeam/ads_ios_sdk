//
//  SettingsViewController.swift
//  KalapaAdsDemo
//
//  Created by thachlh on 26/10/26.
//

import UIKit
import KalapaAdsSDK

/// The native ad unit and the SDK config the demo uses, kept on the device (`DemoSettings`).
final class SettingsViewController: UIViewController {

    private enum Field: CaseIterable {
        case adUnit, userId, fullName, phoneNumber, amount, period, miniAppURL, attributionSource, attributionKey, baseUrl, count, timeout
    }

    private let stack = UIStackView()
    private var fields: [Field: UITextField] = [:]

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Cài đặt"
        view.backgroundColor = UIColor(named: "Background")
        layoutForm()
        buildForm()
        let tap = UITapGestureRecognizer(target: self, action: #selector(dismissKeyboard))
        tap.cancelsTouchesInView = false
        view.addGestureRecognizer(tap)
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        view.endEditing(true)
    }

    private func layoutForm() {
        let scrollView = UIScrollView()
        scrollView.alwaysBounceVertical = true
        scrollView.keyboardDismissMode = .interactive
        stack.axis = .vertical
        stack.spacing = 12
        for subview in [scrollView, stack] {
            subview.translatesAutoresizingMaskIntoConstraints = false
        }
        view.addSubview(scrollView)
        scrollView.addSubview(stack)
        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.keyboardLayoutGuide.topAnchor),
            stack.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor, constant: 16),
            stack.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor, constant: 20),
            scrollView.contentLayoutGuide.trailingAnchor.constraint(equalTo: stack.trailingAnchor, constant: 20),
            scrollView.contentLayoutGuide.bottomAnchor.constraint(equalTo: stack.bottomAnchor, constant: 20),
            stack.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor, constant: -40),
        ])
    }

    private func buildForm() {
        let settings = DemoSettings.current
        addSection("AD UNIT")
        addField(.adUnit, caption: "Ad unit native, cách nhau bằng dấu phẩy", text: settings.nativeAdUnitIds.joined(separator: ", "), keyboard: .asciiCapable)
        let adUnitNote = makeLabel("Các vị trí ở màn Native lần lượt dùng từng ad unit, nên ad unit trả strip và ad unit trả card hiện cùng lúc. Màn SwiftUI dùng ad unit đầu tiên.", size: 12, weight: .regular)
        adUnitNote.numberOfLines = 0
        stack.addArrangedSubview(adUnitNote)
        addSection("SDK CONFIG · THAM SỐ MINI-APP")
        addField(.userId, caption: "user_id (id_card_number)", text: settings.userId, keyboard: .numberPad)
        addField(.fullName, caption: "full_name", text: settings.fullName, keyboard: .default)
        addField(.phoneNumber, caption: "phone_number", text: settings.phoneNumber, keyboard: .phonePad)
        addField(.amount, caption: "amount (số nguyên ≥ 0)", text: settings.amount, keyboard: .numbersAndPunctuation)
        addField(.period, caption: "period (1–999, không có số 0 ở đầu)", text: settings.period, keyboard: .numberPad)
        let note = makeLabel("Để trống trường nào thì SDK không truyền trường đó. Giá trị sai cũng bị bỏ và SDK ghi log WARN PROFILE_FIELD_DROPPED: full_name chỉ được có chữ, dấu, khoảng trắng và '.-; amount âm; period ngoài 1–999 hoặc có số 0 ở đầu. Áp dụng cho quảng cáo tải sau khi sửa.", size: 12, weight: .regular)
        note.numberOfLines = 0
        stack.addArrangedSubview(note)
        addSection("MỞ MINI-APP TRỰC TIẾP")
        addField(.miniAppURL, caption: "URL mini-app của app demo", text: settings.miniAppURL, keyboard: .URL)
        let urlNote = makeLabel("Màn Mở mini-app trực tiếp và thông báo dùng URL này khi ô URL để trống. SDK không có URL mặc định: app luôn truyền URL.", size: 12, weight: .regular)
        urlNote.numberOfLines = 0
        stack.addArrangedSubview(urlNote)
        addSection("KÝ CLICK (CLICK ATTRIBUTION)")
        addField(.attributionSource, caption: "source (a-z 0-9 _ -, tối đa 64 ký tự)", text: settings.attributionSource, keyboard: .asciiCapable)
        addField(.attributionKey, caption: "signing key", text: settings.attributionKey, keyboard: .asciiCapable)
        let attributionNote = makeLabel("Mặc định là cặp test (test-partner), MoneyIQ không chấp nhận chữ ký này; nhập cặp source và key MoneyIQ cấp để thử thật. Để trống cả hai thì không ký. Source sai hoặc key rỗng: SDK bỏ attribution và ghi log WARN CLICK_ATTRIBUTION_DROPPED. Áp dụng cho các vị trí tạo sau khi lưu và cho Mở mini-app trực tiếp.", size: 12, weight: .regular)
        attributionNote.numberOfLines = 0
        stack.addArrangedSubview(attributionNote)
        addSection("SERVER QUẢNG CÁO")
        addField(.baseUrl, caption: "baseUrl (để trống = https://ads.kalapa.vn)", text: settings.baseUrl, keyboard: .URL)
        addField(.count, caption: "count, số ad mỗi lần tải (1…50, để trống = 10)", text: settings.count, keyboard: .numberPad)
        addField(.timeout, caption: "timeout, giây (1…120, để trống = 15)", text: settings.timeout, keyboard: .decimalPad)
        let serverNote = makeLabel("baseUrl phải là https; giá trị ngoài khoảng bị SDK từ chối (INVALID_CONFIG) và app giữ cấu hình cũ.", size: 12, weight: .regular)
        serverNote.numberOfLines = 0
        stack.addArrangedSubview(serverNote)
    }

    private func addSection(_ title: String) {
        let label = makeLabel(title, size: 12, weight: .semibold)
        stack.addArrangedSubview(label)
        if let previous = stack.arrangedSubviews.dropLast().last {
            stack.setCustomSpacing(24, after: previous)
        }
    }

    private func addField(_ field: Field, caption: String, text: String?, keyboard: UIKeyboardType) {
        let textField = UITextField()
        textField.text = text
        textField.borderStyle = .roundedRect
        textField.font = .systemFont(ofSize: 14, weight: .medium)
        textField.keyboardType = keyboard
        textField.autocapitalizationType = .none
        textField.autocorrectionType = .no
        textField.clearButtonMode = .whileEditing
        textField.returnKeyType = .done
        textField.delegate = self
        fields[field] = textField

        let row = UIStackView(arrangedSubviews: [makeLabel(caption, size: 13, weight: .medium), textField])
        row.axis = .vertical
        row.spacing = 4
        stack.addArrangedSubview(row)
    }

    private func makeLabel(_ text: String, size: CGFloat, weight: UIFont.Weight) -> UILabel {
        let label = UILabel()
        label.text = text
        label.font = .systemFont(ofSize: size, weight: weight)
        label.textColor = UIColor(named: "TextSecondary")
        return label
    }

    @objc private func dismissKeyboard() {
        view.endEditing(true)
    }

    private func save() {
        func value(_ field: Field) -> String? {
            let text = fields[field]?.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            return text.isEmpty ? nil : text
        }
        var settings = DemoSettings.current
        let adUnitIds = DemoSettings.adUnitIds(from: value(.adUnit) ?? "")
        if !adUnitIds.isEmpty {
            settings.nativeAdUnitIds = adUnitIds
        }
        settings.userId = value(.userId)
        settings.fullName = value(.fullName)
        settings.phoneNumber = value(.phoneNumber)
        settings.amount = value(.amount)
        settings.period = value(.period)
        settings.miniAppURL = value(.miniAppURL)
        settings.attributionSource = value(.attributionSource)
        settings.attributionKey = value(.attributionKey)
        settings.baseUrl = value(.baseUrl)
        settings.count = value(.count)
        settings.timeout = value(.timeout)
        // A session's config is fixed: a new user means closing the session and starting a new one.
        do {
            let session = try KalapaAds.start(settings.adsConfig)
            DemoAds.session?.close()
            DemoAds.session = session
        } catch {
            showRejected(error)
            return
        }
        DemoSettings.current = settings
        fields[.adUnit]?.text = settings.nativeAdUnitIds.joined(separator: ", ")
    }

    /// The SDK refused the config: put the saved values back and say why.
    private func showRejected(_ error: Error) {
        let saved = DemoSettings.current
        fields[.baseUrl]?.text = saved.baseUrl
        fields[.count]?.text = saved.count
        fields[.timeout]?.text = saved.timeout
        let alert = UIAlertController(title: "SDK từ chối config", message: "\(error)\nGiữ cấu hình cũ.", preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
}

extension SettingsViewController: UITextFieldDelegate {
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
    }

    func textFieldDidEndEditing(_ textField: UITextField) {
        save()
    }
}
