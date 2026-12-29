//
//  Copyright (c) Microsoft Corporation. All rights reserved.
//  Licensed under the MIT License.
//

import SwiftUI

/// Configuration struct to populate the `MessageBarView` structure.
public struct MessageBarConfiguration {
	/// Configuration struct to describe the action buttons in a `MessageBarView`.
	public struct ActionButtonConfiguration {
		/// Creates an `ActionButtonConfiguration` with one action button.
		/// - Parameters:
		///   - actionButton1Title: The title for the sole action button in the `MessageBarView`.
		///   - callback: Handler for when the action button is activated.
		public init(
			actionButton1Title: String,
			callback: @escaping ((UInt8) -> Void)
		) {
			self.actionButton1Title = actionButton1Title
			self.actionButton2Title = nil
			self.actionButton3Title = nil
			self.callback = callback
		}

		/// Creates an `ActionButtonConfiguration` with two action buttons.
		/// - Parameters:
		///   - actionButton1Title: The title for the first action button in the `MessageBarView`.
		///   - actionButton2Title: The title for the second action button in the `MessageBarView`.
		///   - callback: Handler for when an action button is activated.
		public init(
			actionButton1Title: String,
			actionButton2Title: String,
			callback: @escaping ((UInt8) -> Void)
		) {
			self.actionButton1Title = actionButton1Title
			self.actionButton2Title = actionButton2Title
			self.actionButton3Title = nil
			self.callback = callback
		}

		/// Creates an `ActionButtonConfiguration` with three action buttons.
		/// - Parameters:
		///   - actionButton1Title: The title for the first action button in the `MessageBarView`.
		///   - actionButton2Title: The title for the second action button in the `MessageBarView`.
		///   - actionButton3Title: The title for the third action button in the `MessageBarView`.
		///   - callback: Handler for when an action button is activated.
		public init(
			actionButton1Title: String,
			actionButton2Title: String,
			actionButton3Title: String,
			callback: @escaping ((UInt8) -> Void)
		) {
			self.actionButton1Title = actionButton1Title
			self.actionButton2Title = actionButton2Title
			self.actionButton3Title = actionButton3Title
			self.callback = callback
		}

		var actionButtons: [String] {
			var actionButtons: [String] = []
			if let actionButton1Title {
				actionButtons.append(actionButton1Title)
				if let actionButton2Title {
					actionButtons.append(actionButton2Title)
					if let actionButton3Title {
						actionButtons.append(actionButton3Title)
					}
				}
			}
			return actionButtons
		}

		let callback: ((UInt8) -> Void)?

		private let actionButton1Title: String?
		private let actionButton2Title: String?
		private let actionButton3Title: String?
	}

	/// Creates a `MessageBarConfiguration` to describe the `MessageBarView`.
	/// - Parameters:
	///   - title: The primary title of the message bar.
	///   - message: Additional information to be portrayed in the message bar.
	///   - actionButtonConfiguration: Describes the action buttons in the message bar. Optional.
	///   - leadingImage: Shown in place of the warning triangle, at its own size, which should be 16 × 16 points. With the template
	///     rendering mode, it takes the message bar's text color. Optional.
	///   - leadingImageAccessibilityLabel: What VoiceOver reads for `leadingImage`; without one, VoiceOver skips the image. Optional.
	public init(
		title: String,
		message: String,
		actionButtonConfiguration: ActionButtonConfiguration? = nil,
		leadingImage: Image? = nil,
		leadingImageAccessibilityLabel: String? = nil,
		hasCloseButton: Bool,
		onCloseCallback: @escaping () -> Void
	) {
		self.title = title
		self.message = message
		self.actionButtonConfiguration = actionButtonConfiguration
		self.leadingImage = leadingImage
		self.leadingImageAccessibilityLabel = leadingImageAccessibilityLabel
		self.hasCloseButton = hasCloseButton
		self.onCloseCallback = onCloseCallback
	}

	let title: String
	let message: String
	let actionButtonConfiguration: ActionButtonConfiguration?
	let leadingImage: Image?
	let leadingImageAccessibilityLabel: String?
	let hasCloseButton: Bool

	let onCloseCallback: () -> Void
}

