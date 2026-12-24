/* -------------------------------------------------------------------
 *  @doc
 *  @notice Share Extension: takes text and opens the application
 *
 *  @copyright Arboreus (http://arboreus.systems)
 *  @author Alexandr Kirilov (http://alexandr.kirilov.me)
 *  @created 22/12/2026
 * */// --------------------------------------------------------------

import os;
import UIKit;


// -----------
/*
	Share Extension: receives text shared by other applications. Set as
	NSExtensionPrincipalClass in Info.plist.in, every application linking AShare
	gets its own extension (CMakeLists.txt).

	Has no UI: stores the text in the shared keychain group, opens the
	application and closes. The URL and the notification never contain the text.

	Errors are written to the system log only: Console.app, filter "AShare". The
	state is used on the main thread only.
*/

@objc(AShareExtensionController)
final class AShareExtensionController: UIViewController {

	// Console.app, filter "AShare". The text is never logged
	private let pLog = Logger(subsystem: "AShare", category: "extension");
	private var pIsStarted = false;
	private var pIsClosed = false;

	// UTF-8 bytes. A keychain item is not made for more, and the memory of an
	// extension is limited
	private static let pTextLimit = 256 * 1024;

	// Seconds to wait for the answer of UIApplication.open
	private static let pOpenTimeout = 3.0;

	// Attachments not tried yet and the text used when none of them has one
	private var pSources: [(NSItemProvider, String)] = [];
	private var pItemText: String?;

	// "<application bundle id>.AShareExtension" -> "<application bundle id>"
	private let pAppBundleId = ((Bundle.main.bundleIdentifier ?? "") as NSString).deletingPathExtension;


	// -----------
	/*
		Starts the work. UIKit can call it more than once, only the first call is
		used.
	*/

	override func viewDidAppear(_ inAnimated: Bool) {

		super.viewDidAppear(inAnimated);

		guard !pIsStarted else {
			return;
		}
		pIsStarted = true;
		mLoad();
	}


	// -----------
	/*
		Collects the sources of the text: plain text first, then a link, then the
		text of the item itself.
	*/

	private func mLoad() {

		let oItems = (extensionContext?.inputItems ?? []).compactMap { $0 as? NSExtensionItem };
		let oProviders = oItems.flatMap { $0.attachments ?? [] };

		for oType in ["public.plain-text", "public.url"] {
			for oProvider in oProviders where oProvider.hasItemConformingToTypeIdentifier(oType) {
				pSources.append((oProvider, oType));
			}
		}
		pItemText = oItems.compactMap { $0.attributedContentText?.string }.first { !$0.isEmpty };

		mLoadNext();
	}


	// -----------
	/*
		Loads the next source. The first one with a text wins, a failed or empty
		one is skipped. The result comes on another thread and is posted to the
		main one.
	*/

	private func mLoadNext() {

		guard !pSources.isEmpty else {
			mFinish(pItemText);
			return;
		}

		let (oProvider, oType) = pSources.removeFirst();
		oProvider.loadItem(forTypeIdentifier: oType, options: nil) { [weak self] inItem, inError in
			let oText = AShareExtensionController.mText(inItem);
			let oError = inError?.localizedDescription;
			DispatchQueue.main.async {
				guard let oSelf = self else {
					return;
				}
				if let oText = oText, !oText.isEmpty {
					oSelf.mFinish(oText);
					return;
				}
				oSelf.pLog.error("no text in \(oType, privacy: .public): \(oError ?? "empty or not supported", privacy: .public)");
				oSelf.mLoadNext();
			};
		};
	}


	// -----------
	/*
		Converts a loaded item to a string: text, formatted text, link or UTF-8
		data. Returns nil for everything else.

		A path of a local file is not a text: the application has no access to
		it.
	*/

	nonisolated private static func mText(_ inItem: NSSecureCoding?) -> String? {

		if let oText = inItem as? String {
			return oText;
		}
		if let oText = inItem as? NSAttributedString {
			return oText.string;
		}
		if let oUrl = inItem as? URL {
			return oUrl.isFileURL ? nil : oUrl.absoluteString;
		}
		if let oData = inItem as? Data {
			return String(data: oData, encoding: .utf8);
		}
		return nil;
	}


	// -----------
	/*
		Stores the text and opens the application. The application is opened in
		any case, also without a text.

		The text is stored before both signals: the notification is for a running
		application, one started by the URL reads the text at its start.

		A text longer than pTextLimit is refused, not cut. The size is checked
		after the text is loaded: the limit protects the keychain, not the memory
		used by the loading.
	*/

	private func mFinish(_ inText: String?) {

		let oSize = inText?.utf8.count ?? 0;
		if oSize > Self.pTextLimit {
			// Not cut: a part of the text would look like the whole one
			pLog.error("text is not stored: \(oSize, privacy: .public) bytes, the limit is \(Self.pTextLimit, privacy: .public)");
			mClose();
			return;
		}
		guard let oText = inText, !oText.isEmpty else {
			pLog.error("no text in the shared items");
			mClose();
			return;
		}

		let oStatus = AShareKeychain.mStore(oText, pAppBundleId);
		guard oStatus == errSecSuccess else {
			pLog.error("text is not stored: \(oStatus, privacy: .public), check keychain-access-groups and AShareAppIdentifierPrefix");
			mClose();
			return;
		}

		CFNotificationCenterPostNotification(
			CFNotificationCenterGetDarwinNotifyCenter(),
			CFNotificationName(AShareKeychain.mNotification(pAppBundleId)),
			nil,
			nil,
			true
		);
		mOpenApplication();
	}


	// -----------
	/*
		Opens the application by the URL "ashare.<application bundle id>://open".

		Limitation of iOS: a custom URL scheme belongs to nobody. Any application
		can register the same one, and the system doesn't define which of them is
		opened. Such an application can come to the foreground instead of the
		right one, for example to imitate it, and it learns that something was
		shared. It can't get the text: the URL has none, and the keychain group is
		closed for other teams. The text waits there until the right application
		is opened. The application must not trust this URL or put data in it.
		Only universal links are bound to one application, they need a domain.

		UIApplication is found in the responder chain. The extension is closed by
		the answer of the system, or after pOpenTimeout seconds without it.
	*/

	private func mOpenApplication() {

		let oScheme = "ashare.\(pAppBundleId)".lowercased();
		guard let oUrl = URL(string: "\(oScheme)://open") else {
			pLog.error("invalid URL scheme \(oScheme, privacy: .public)");
			mClose();
			return;
		}

		var oResponder: UIResponder? = self;
		while let oCurrent = oResponder {
			if let oApplication = oCurrent as? UIApplication {
				// The handler may never be called
				DispatchQueue.main.asyncAfter(deadline: .now() + Self.pOpenTimeout) { [weak self] in
					self?.mClose();
				};
				oApplication.open(oUrl, options: [:]) { [weak self] inIsOpened in
					DispatchQueue.main.async {
						guard let oSelf = self else {
							return;
						}
						if !inIsOpened {
							oSelf.pLog.error("not opened, is \(oScheme, privacy: .public) in Info.plist of the application?");
						}
						oSelf.mClose();
					};
				};
				return;
			}
			oResponder = oCurrent.next;
		}

		pLog.error("UIApplication is not in the responder chain");
		mClose();
	}


	// -----------
	/*
		Closes the extension. Called by the answer of the system and by the
		timeout, the second call is ignored.
	*/

	private func mClose() {

		guard !pIsClosed else {
			return;
		}
		pIsClosed = true;
		extensionContext?.completeRequest(returningItems: [], completionHandler: nil);
	}
}
