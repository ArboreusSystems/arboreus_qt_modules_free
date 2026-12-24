/* -------------------------------------------------------------------
 *  @doc
 *  @notice Sensitive text for the iOS share sheet
 *
 *  @copyright Arboreus (http://arboreus.systems)
 *  @author Alexandr Kirilov (http://alexandr.kirilov.me)
 *  @created 22/12/2026
 * */// --------------------------------------------------------------

import Foundation;
import LinkPresentation;
import UIKit;


// -----------
/*
	The only copy of the sensitive bytes on the Swift side: one allocation made
	here, zeroed in place. Data is not used: it copies its storage on write when
	it is shared, and keeps short content inline in every copy of the value.

	Wiped on the main thread, read by UIKit on its background queues: the bytes
	and the flag are used under the lock only. A reader gets the whole text or
	nothing, never a part of it.
*/

final class AShareSensitiveBuffer: @unchecked Sendable {

	private let pBytes: UnsafeMutableRawBufferPointer;
	private var pIsWiped = false;
	private let pLock = NSLock();


	// -----------
	/*
		Copies the bytes. No bytes or a negative count: an empty buffer.
	*/

	init(_ inBytes: UnsafeRawPointer?, _ inCount: Int) {

		let oCount = inBytes == nil ? 0 : max(0, inCount);
		pBytes = UnsafeMutableRawBufferPointer.allocate(
			byteCount: oCount, alignment: MemoryLayout<UInt8>.alignment
		);
		pBytes.copyMemory(from: UnsafeRawBufferPointer(start: inBytes, count: oCount));
	}


	// -----------
	/*
		Wipes the bytes before their memory is released.
	*/

	deinit {

		mWipe();
		pBytes.deallocate();
	}


	// -----------
	/*
		Fills the bytes with zeros. Can be called more than once.

		memset_s: the compiler can't remove it as a dead store before the
		deallocation.
	*/

	func mWipe() {

		pLock.lock();
		defer {
			pLock.unlock();
		};

		if let oAddress = pBytes.baseAddress, !pBytes.isEmpty {
			_ = memset_s(oAddress, pBytes.count, 0, pBytes.count);
		}
		pIsWiped = true;
	}


	// -----------
	/*
		Returns the text, or nil after the wipe. The string can't be wiped and
		stays in memory until it is released, but UIKit requires it.
	*/

	func mString() -> String? {

		pLock.lock();
		defer {
			pLock.unlock();
		};

		return pIsWiped ? nil : String(decoding: pBytes, as: UTF8.self);
	}
}


// -----------
/*
	Sensitive text for the share sheet. The sheet shows a neutral title instead
	of the text. The text becomes a string only for the activity the user has
	chosen, and only when it is allowed. The bytes are wiped when the share
	sheet is closed.

	The chosen activity gets its own copy of the text and is responsible for it.
*/

final class AShareSensitiveItem: NSObject {

	// The only way to allow every activity: an empty list allows none. Best
	// effort only: the lists below can't have every unsafe activity, such as
	// clipboard, note, cloud and automation extensions of other developers and
	// of new versions of iOS. For secrets list the activity types instead
	static let pAllowedAll = "*";

	// Never offered for sensitive text, and never given the text, even when
	// they are in the list of allowed ones.
	//
	// UIKit hides only the activities named here. It has no way to hide an
	// extension because it is not allowed: such an extension stays in the sheet
	// and gets nil instead of the text when it is chosen
	static let pExcluded: [UIActivity.ActivityType] = {

		var oTypes: [UIActivity.ActivityType] = [
			.copyToPasteboard,
			.print,
			.assignToContact,
			.addToReadingList,
			.saveToCameraRoll,
			.openInIBooks,
			.markupAsPDF,
			.airDrop,
			// No public constants in UIKit. Files, Notes and Reminders: synced by
			// iCloud. Reminders has another name before iOS 13
			UIActivity.ActivityType("com.apple.DocumentManagerUICore.SaveToFiles"),
			UIActivity.ActivityType("com.apple.mobilenotes.SharingExtension"),
			UIActivity.ActivityType("com.apple.reminders.sharingextension"),
			UIActivity.ActivityType("com.apple.reminders.RemindersEditorExtension")
		];
		if #available(iOS 15.4, *) {
			oTypes.append(.sharePlay);
		}
		if #available(iOS 16.0, *) {
			oTypes.append(.collaborationInviteWithLink);
			oTypes.append(.collaborationCopyLink);
		}
		if #available(iOS 16.4, *) {
			oTypes.append(.addToHomeScreen);
		}
		return oTypes;
	}();

	// Applications of Apple whose extensions are never given the text, also
	// when they are in the list of allowed ones: synced by iCloud or run
	// automations. The names of the extensions are not documented and change,
	// but they begin with the bundle id of the application. The sheet can still
	// show them when they are not in pExcluded
	private static let pExcludedApplications = [
		"com.apple.freeform",
		"com.apple.journal",
		"com.apple.mobilenotes",
		"com.apple.reminders",
		"com.apple.shortcuts",
		"is.workflow.my.workflows"
	];

	private let pBuffer: AShareSensitiveBuffer;
	private let pAllowed: Set<String>;
	private let pTitle: String;


	// -----------
	/*
		Takes the buffer, the allowed activity types and the title. An empty list
		allows no activity, pAllowedAll in it allows every one except the
		excluded ones.
	*/

	init(_ inBuffer: AShareSensitiveBuffer, _ inAllowed: Set<String>, _ inTitle: String) {

		pBuffer = inBuffer;
		pAllowed = inAllowed;
		pTitle = inTitle;
		super.init();
	}


	// -----------
	/*
		Wipes the buffer: no activity can get the text after it.
	*/

	func mWipe() {

		pBuffer.mWipe();
	}


	// -----------
	/*
		Returns the text for an activity, or nil when the activity is excluded,
		is not in the list of allowed ones, or the buffer is already wiped. The
		excluded activities are checked first: the list can't allow them.
	*/

	fileprivate func mText(_ inType: String?) -> String? {

		if Self.mIsExcluded(inType ?? "") {
			return nil;
		}
		guard pAllowed.contains(Self.pAllowedAll) || pAllowed.contains(inType ?? "") else {
			return nil;
		}
		return pBuffer.mString();
	}


	// -----------
	/*
		Checks the activity with both lists of the excluded ones. The bundle id of
		an application matches itself and its extensions, not a longer word:
		"com.apple.journal" is not "com.apple.journaling".
	*/

	private static func mIsExcluded(_ inType: String) -> Bool {

		if pExcluded.contains(where: { $0.rawValue == inType }) {
			return true;
		}
		let oType = inType.lowercased();
		return pExcludedApplications.contains { oType == $0 || oType.hasPrefix($0 + ".") };
	}


	// -----------
	/*
		Returns the title shown instead of the text.
	*/

	fileprivate func mTitle() -> String {

		return pTitle;
	}
}


// -----------
/*
	Data source of the share sheet. UIKit can call it on a background queue.
*/

extension AShareSensitiveItem: UIActivityItemSource {

	// -----------
	/*
		Placeholder used by the sheet to select the activities. Only the type
		matters: the same as of the text.
	*/

	func activityViewControllerPlaceholderItem(_ inController: UIActivityViewController) -> Any {

		return "";
	}


	// -----------
	/*
		Text for the chosen activity, nil when it is not allowed.
	*/

	func activityViewController(
		_ inController: UIActivityViewController,
		itemForActivityType inType: UIActivity.ActivityType?
	) -> Any? {

		return mText(inType?.rawValue);
	}


	// -----------
	/*
		Subject, for example of a mail: the neutral title.
	*/

	func activityViewController(
		_ inController: UIActivityViewController,
		subjectForActivityType inType: UIActivity.ActivityType?
	) -> String {

		return mTitle();
	}


	// -----------
	/*
		Header of the share sheet: the neutral title, without it the sheet could
		show a preview of the text.
	*/

	func activityViewControllerLinkMetadata(_ inController: UIActivityViewController) -> LPLinkMetadata? {

		let oMetadata = LPLinkMetadata();
		oMetadata.title = mTitle();
		return oMetadata;
	}
}
