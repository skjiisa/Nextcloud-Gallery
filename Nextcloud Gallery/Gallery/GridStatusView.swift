//
//  GridStatusView.swift
//  Nextcloud Gallery
//
//  The centered loading / empty / error overlay shown over a grid when it has no
//  content — the UIKit stand-in for SwiftUI's `ProgressView` and
//  `ContentUnavailableView`.
//

import UIKit

final class GridStatusView: UIView {
    private let spinner = UIActivityIndicatorView(style: .large)
    private let glyph = UIImageView()
    private let titleLabel = UILabel()
    private let messageLabel = UILabel()
    private let retryButton = UIButton(configuration: .bordered())
    private let stack = UIStackView()

    /// Invoked when the user taps Retry in the error state.
    var onRetry: (() -> Void)?

    override init(frame: CGRect) {
        super.init(frame: frame)
        glyph.contentMode = .scaleAspectFit
        glyph.tintColor = .secondaryLabel
        glyph.preferredSymbolConfiguration = .init(pointSize: 40)

        titleLabel.font = .preferredFont(forTextStyle: .headline)
        titleLabel.textColor = .label
        titleLabel.textAlignment = .center

        messageLabel.font = .preferredFont(forTextStyle: .subheadline)
        messageLabel.textColor = .secondaryLabel
        messageLabel.textAlignment = .center
        messageLabel.numberOfLines = 0

        retryButton.configuration?.title = "Retry"
        retryButton.addTarget(self, action: #selector(retryTapped), for: .touchUpInside)

        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = 8
        stack.translatesAutoresizingMaskIntoConstraints = false
        [spinner, glyph, titleLabel, messageLabel, retryButton].forEach(stack.addArrangedSubview)
        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.centerXAnchor.constraint(equalTo: centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: centerYAnchor),
            stack.leadingAnchor.constraint(greaterThanOrEqualTo: leadingAnchor, constant: 32),
            stack.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchor, constant: -32),
        ])
        hide()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func showLoading() {
        isHidden = false
        spinner.startAnimating()
        spinner.isHidden = false
        [glyph, titleLabel, messageLabel, retryButton].forEach { $0.isHidden = true }
    }

    func showEmpty(symbol: String, title: String, message: String) {
        configureMessage(symbol: symbol, title: title, message: message, showRetry: false)
    }

    func showError(symbol: String, title: String, message: String) {
        configureMessage(symbol: symbol, title: title, message: message, showRetry: true)
    }

    func hide() {
        isHidden = true
        spinner.stopAnimating()
    }

    private func configureMessage(symbol: String, title: String, message: String, showRetry: Bool) {
        isHidden = false
        spinner.stopAnimating()
        spinner.isHidden = true
        glyph.image = UIImage(systemName: symbol)
        glyph.isHidden = false
        titleLabel.text = title
        titleLabel.isHidden = false
        messageLabel.text = message
        messageLabel.isHidden = false
        retryButton.isHidden = !showRetry
    }

    @objc private func retryTapped() { onRetry?() }
}

/// A failed refresh shouldn't cover the photos or Home buttons that still work.
/// Keep the grid edge-to-edge until there's a message, then make room above it.
final class RefreshNotice {
    private let button = UIButton(configuration: .tinted())
    private var fullHeight: NSLayoutConstraint!
    private var belowNotice: NSLayoutConstraint!

    func install(above grid: UICollectionView, in view: UIView, retry: @escaping () -> Void) {
        button.isHidden = true
        button.configuration?.titleAlignment = .center
        button.configuration?.subtitleLineBreakMode = .byWordWrapping
        button.addAction(UIAction { _ in retry() }, for: .touchUpInside)
        button.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(button)

        grid.translatesAutoresizingMaskIntoConstraints = false
        fullHeight = grid.topAnchor.constraint(equalTo: view.topAnchor)
        belowNotice = grid.topAnchor.constraint(equalTo: button.bottomAnchor, constant: 8)
        NSLayoutConstraint.activate([
            button.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 4),
            button.leadingAnchor.constraint(equalTo: view.layoutMarginsGuide.leadingAnchor),
            button.trailingAnchor.constraint(equalTo: view.layoutMarginsGuide.trailingAnchor),
            fullHeight,
            grid.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            grid.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            grid.trailingAnchor.constraint(equalTo: view.trailingAnchor),
        ])
    }

    func show(_ message: String?, loading: Bool = false) {
        if loading {
            guard !button.isHidden else { return }
            button.isEnabled = false
            button.configuration?.title = "Refreshing…"
            button.configuration?.showsActivityIndicator = true
            return
        }
        guard !button.isHidden || message != nil else { return }
        button.isEnabled = true
        button.configuration?.title = "Retry"
        button.configuration?.showsActivityIndicator = false
        button.configuration?.subtitle = message
        button.isHidden = message == nil
        if message == nil {
            belowNotice.isActive = false
            fullHeight.isActive = true
        } else {
            fullHeight.isActive = false
            belowNotice.isActive = true
        }
    }
}
