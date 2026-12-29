//
//  Copyright (c) Microsoft Corporation. All rights reserved.
//  Licensed under the MIT License.
//

import AppKit
import FluentUI
import SwiftUI

/// Test view controller for the MessageBar class
class TestMessageBarController: NSViewController {
	private let stackingView = MessageBarStackHostingView()
	private let customIconBarID: Int = 3
	private let customIconToggleButton: NSButton = NSButton(checkboxWithTitle: "Show bar with a custom icon", target: nil, action: nil)

	override func viewDidLoad() {
		stackingView.translatesAutoresizingMaskIntoConstraints = false

		view.addSubview(stackingView)

		let toggleButton = NSButton(
			title: "Draw top divider",
			target: self,
			action: #selector(toggleDrawsTopDivider(_:))
		)
		toggleButton.setButtonType(.switch)
		toggleButton.state = .on
		toggleButton.translatesAutoresizingMaskIntoConstraints = false
		view.addSubview(toggleButton)

		view.addConstraints([
			view.leadingAnchor.constraint(equalTo: stackingView.leadingAnchor),
			view.trailingAnchor.constraint(equalTo: stackingView.trailingAnchor),
			view.topAnchor.constraint(equalTo: stackingView.topAnchor),
			toggleButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
			toggleButton.topAnchor.constraint(equalTo: stackingView.bottomAnchor, constant: 16),
		])

		for ii in 0..<3 {
			let configuration = MessageBarConfigurationObject()
			configuration.title = "Descriptive Title"
			configuration.message = "Message providing information to the user with actionable insights."
			configuration.hasCloseButton = true
			configuration.actionTitles = ["One", "Two"]
			configuration.onAction = { index in
				let alert = NSAlert()
				alert.messageText = "Action button \(index) on the MessageBarView was pressed."
				alert.runModal()
			}
			configuration.onClose = {
				let alert = NSAlert()
				alert.messageText = "Close button on the MessageBarView was pressed."
				alert.runModal()
			}
			stackingView.addBar(barID: ii, configuration: configuration)
			stackingView.showBar(barID: ii)
		}

		// A bar with its own icon in place of the warning triangle.
		let customIconConfiguration = MessageBarConfigurationObject()
		customIconConfiguration.title = "Custom Icon"
		customIconConfiguration.message = "This message bar shows its own icon in place of the warning triangle."
		customIconConfiguration.hasCloseButton = true
		customIconConfiguration.leadingImage = Image(systemName: "star.fill")
		customIconConfiguration.leadingImageAccessibilityLabel = "Star"
		customIconConfiguration.onClose = { [weak self] in
			self?.customIconToggleButton.state = .off
			self?.setCustomIconBarShown(false)
		}
		stackingView.addBar(barID: customIconBarID, configuration: customIconConfiguration)
		stackingView.showBar(barID: customIconBarID)
		stackingView.updateLayout()

		customIconToggleButton.target = self
		customIconToggleButton.action = #selector(toggleCustomIconBar(_:))
		customIconToggleButton.state = .on
		customIconToggleButton.translatesAutoresizingMaskIntoConstraints = false
		view.addSubview(customIconToggleButton)
		view.addConstraints([
			customIconToggleButton.leadingAnchor.constraint(equalTo: toggleButton.leadingAnchor),
			customIconToggleButton.topAnchor.constraint(equalTo: toggleButton.bottomAnchor, constant: 8)
		])
	}

	@objc private func toggleDrawsTopDivider(_ sender: NSButton) {
		stackingView.drawsTopDivider = (sender.state == .on)
	}

	@objc private func toggleCustomIconBar(_ sender: NSButton) {
		setCustomIconBarShown(sender.state == .on)
	}

	private func setCustomIconBarShown(_ isShown: Bool) {
		if isShown {
			stackingView.showBar(barID: customIconBarID)
		} else {
			stackingView.hideBar(barID: customIconBarID)
		}
		stackingView.updateLayout()
	}
}
