//
//  PrivacyPolicyViewController.swift
//  Nextcloud Gallery
//

import UIKit

final class PrivacyPolicyViewController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Privacy Policy"
        view.backgroundColor = .systemBackground

        let scrollView = UIScrollView()
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scrollView)

        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 16
        stack.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(stack)
        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.contentLayoutGuide.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor),
            stack.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor, constant: 16),
            stack.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor, constant: -24),
            stack.leadingAnchor.constraint(equalTo: view.readableContentGuide.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: view.readableContentGuide.trailingAnchor),
        ])

        // The published source uses headings and paragraphs separated by blank lines.
        guard let url = Bundle.main.url(forResource: "PrivacyPolicy", withExtension: "md"),
              let policy = try? String(contentsOf: url, encoding: .utf8) else {
            assertionFailure("Missing bundled privacy policy")
            stack.addArrangedSubview(label("Please see the Privacy Policy on the app’s App Store page."))
            return
        }
        for block in policy.components(separatedBy: "\n\n") {
            let paragraph = block.trimmingCharacters(in: .whitespacesAndNewlines)
            if paragraph.hasPrefix("# ") {
                stack.addArrangedSubview(label(String(paragraph.dropFirst(2)), style: .title1))
            } else if paragraph.hasPrefix("## ") {
                stack.addArrangedSubview(label(String(paragraph.dropFirst(3)), style: .title2))
            } else if !paragraph.isEmpty {
                stack.addArrangedSubview(label(paragraph))
            }
        }
    }

    private func label(_ text: String, style: UIFont.TextStyle = .body) -> UILabel {
        let label = UILabel()
        label.text = text
        label.font = .preferredFont(forTextStyle: style)
        label.adjustsFontForContentSizeCategory = true
        label.numberOfLines = 0
        if style != .body { label.accessibilityTraits.insert(.header) }
        return label
    }
}
