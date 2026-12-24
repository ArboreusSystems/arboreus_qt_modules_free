/* -------------------------------------------------------------------
 *  @doc
 *  @notice iOS part of AShare: sharing, text received by the extension, C bridge
 *
 *  @copyright Arboreus (http://arboreus.systems)
 *  @author Alexandr Kirilov (http://alexandr.kirilov.me)
 *  @created 22/12/2026
 * */// --------------------------------------------------------------

import Foundation;
import UIKit;

// Numeric values match ARB::AEnumShareError::AShareError in aenumshareerror.h
enum AShareErrorCode: Int32 {
	case alreadyInProgress = 4
	case noAllowedTargets = 5
	case noPresenter = 8
	case missingEntitlement = 9
	case systemError = 12
}

// The same types are declared in asharedriverios.cpp
typealias AShareCallbackText = @convention(c) (UnsafePointer<CChar>?, Int) -> Void;
typealias AShareCallbackFinished = @convention(c) (Bool, UnsafePointer<CChar>?) -> Void;
typealias AShareCallbackError = @convention(c) (Int32, UnsafePointer<CChar>?) -> Void;


// -----------
/*
	The system share sheet which reports that it is gone.

	UIKit can call the completion handler before the sheet is closed, or not
	call it at all. The sharing is finished by these two events together with
	the handler.
*/

private final class AShareActivityController: UIActivityViewController {

	private(set) var pIsGone = false;
	var pOnDisappear: (() -> Void)?;
	var pOnRelease: (() -> Void)?;


	// -----------
	/*
		The last chance to finish the sharing when the handler was never called.
	*/

	deinit {

		pOnRelease?();
	}


	// -----------
	/*
		Reports that the sheet is closed. Also called by UIKit when an activity
		covers the sheet: the sheet is not gone then.
	*/

	override func viewDidDisappear(_ inAnimated: Bool) {

		super.viewDidDisappear(inAnimated);
		if isBeingDismissed || presentingViewController == nil {
			pIsGone = true;
			pOnDisappear?();
		}
	}
}


// -----------
/*
	Content of the privacy screen of one scene.

	UIKit asks the topmost window for the status bar and the orientations. The
	answers are taken from the covered window: nothing changes or rotates when
	the cover is shown.
*/

private final class AShareCoverController: UIViewController {

	weak var pCovered: UIViewController?;


	// -----------
	/*
		Style of the status bar of the covered window.
	*/

	override var preferredStatusBarStyle: UIStatusBarStyle {

		return pCovered?.preferredStatusBarStyle ?? super.preferredStatusBarStyle;
	}


	// -----------
	/*
		Visibility of the status bar of the covered window.
	*/

	override var prefersStatusBarHidden: Bool {

		return pCovered?.prefersStatusBarHidden ?? super.prefersStatusBarHidden;
	}


	// -----------
	/*
		Orientations of the covered window.
	*/

	override var supportedInterfaceOrientations: UIInterfaceOrientationMask {

		return pCovered?.supportedInterfaceOrientations ?? super.supportedInterfaceOrientations;
	}
}


// -----------
/*
	Window of the privacy screen of one scene, also used to tell the covers from
	the windows of the application.
*/

private final class AShareCoverWindow: UIWindow {

	// -----------
	/*
		A touch must not take the keyboard focus from the application window.
	*/

	@available(iOS 15.0, *)
	override var canBecomeKey: Bool {

		return false;
	}
}


// -----------
/*
	Coordinator of sharing on iOS and the bridge between Swift and C++. The C++
	side is AShareDriverIOS (asharedriverios.cpp).

	The other files:
	- asharesensitiveitem.swift: sensitive text for the share sheet;
	- asharekeychain.swift: text passed from the extension to the application;
	- ashareextension.swift: extension which receives text from other
	  applications.

	The single object is used on the main thread only, so it has no locks. Only
	one sharing is possible at a time. Every sharing that was started ends with
	one call of the finished or of the error callback.
*/

final class AShareIOS {

	static let pShared = AShareIOS();

	private var pOnText: AShareCallbackText?;
	private var pOnFinished: AShareCallbackFinished?;
	private var pOnError: AShareCallbackError?;

	private let pAppBundleId = Bundle.main.bundleIdentifier ?? "";
	private var pIsSharing = false;
	private var pIsObserving = false;

	private var pPrivacyObservers: [NSObjectProtocol] = [];
	private var pCovers: [AShareCoverWindow] = [];


	// -----------
	/*
		Not created outside: pShared is the only object.
	*/

	private init() {}


	// -----------
	/*
		Sets the callbacks to C++. They are called on the main thread, which is
		also the Qt thread on iOS. The pointers passed to them are valid only
		during the call: C++ copies the data before it returns.
	*/

	func mSetCallbacks(
		_ inOnText: @escaping AShareCallbackText,
		_ inOnFinished: @escaping AShareCallbackFinished,
		_ inOnError: @escaping AShareCallbackError
	) {
		pOnText = inOnText;
		pOnFinished = inOnFinished;
		pOnError = inOnError;
	}


	// -----------
	/*
		Clears the callbacks to C++.
	*/

	func mClearCallbacks() {

		pOnText = nil;
		pOnFinished = nil;
		pOnError = nil;
	}


	// -----------
	/*
		Reports an error to C++. The message must not contain the shared text.
	*/

	fileprivate func mError(_ inCode: AShareErrorCode, _ inMessage: String) {

		_ = inMessage.withCString { pOnError?(inCode.rawValue, $0) };
	}


	// -----------
	/*
		Starts receiving of text and takes the text stored before.

		The extension stores the text in the shared keychain group and opens the
		application. The text is taken every time the application becomes active,
		and by the notification of the extension: an application next to the
		other one on iPad is active already.

		Reports an error when the access group is missing in the entitlements or
		the team prefix is missing in Info.plist. Can be called more than once.
	*/

	func mInit() {

		if !pIsObserving {

			pIsObserving = true;

			NotificationCenter.default.addObserver(
				forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main
			) { _ in
				AShareIOS.pShared.mTakeReceived();
			};

			// Application already active next to the other one (iPad)
			CFNotificationCenterAddObserver(
				CFNotificationCenterGetDarwinNotifyCenter(),
				nil,
				{ _, _, _, _, _ in
					DispatchQueue.main.async {
						AShareIOS.pShared.mTakeReceived();
					};
				},
				AShareKeychain.mNotification(pAppBundleId),
				nil,
				.deliverImmediately
			);
		}

		if mTakeReceived() == errSecMissingEntitlement {
			mError(
				.missingEntitlement,
				"Keychain access group \(pAppBundleId).ashare is not in the application entitlements"
				+ " or AShareAppIdentifierPrefix is not in its Info.plist"
			);
		}
	}


	// -----------
	/*
		Drains all queued texts from the keychain in FIFO order, passing each to
		C++ and wiping its buffer as soon as the callback returns. Returns
		errSecSuccess when at least one item was delivered, or the terminal
		keychain status.
	*/

	@discardableResult
	func mTakeReceived() -> OSStatus {

		var oDelivered = false;
		while true {
			let oTaken = AShareKeychain.mTake(pAppBundleId);
			if let oData = oTaken.pData {
				if oData.length > 0 {
					// C++ makes its own copy before it returns
					pOnText?(UnsafePointer(oData.mutableBytes.assumingMemoryBound(to: CChar.self)), oData.length);
					oDelivered = true;
				}
				AShareKeychain.mWipe(oData);
				continue;
			}
			return oDelivered ? errSecSuccess : oTaken.pStatus;
		}
	}


	// -----------
	/*
		Shares text with the system share sheet.
	*/

	func mShareText(_ inText: String) {

		mPresent(inText, [], {});
	}


	// -----------
	/*
		Shares sensitive text with the system share sheet. The sheet shows the
		title instead of the text, and the text is given only to an allowed
		activity. The buffer is wiped at the end of the sharing, and also when it
		can't be started.
	*/

	func mShareTextSensitive(_ inBuffer: AShareSensitiveBuffer, _ inTitle: String, _ inAllowed: Set<String>) {

		let oItem = AShareSensitiveItem(inBuffer, inAllowed, inTitle);
		mPresent(oItem, AShareSensitiveItem.pExcluded, { oItem.mWipe() });
	}


	// -----------
	/*
		Creates and presents the share sheet. The cleanup is called once in any
		case.

		The sharing is finished when there is a result and the sheet is gone, in
		any order. After a canceled activity the sheet can stay open for another
		choice. When UIKit never calls the handler, the sharing is finished after
		the release of the sheet.

		On iPad the sheet is a popover in the middle of the view.
	*/

	private func mPresent(
		_ inItem: Any,
		_ inExcluded: [UIActivity.ActivityType],
		_ inCleanup: @escaping () -> Void
	) {
		guard !pIsSharing else {
			inCleanup();
			mError(.alreadyInProgress, "Sharing is already in progress");
			return;
		}
		guard let oParent = mTopController() else {
			inCleanup();
			mError(.noPresenter, "No view controller to share from");
			return;
		}
		pIsSharing = true;

		let oController = AShareActivityController(activityItems: [inItem], applicationActivities: nil);
		oController.excludedActivityTypes = inExcluded;

		var oResult: (pCompleted: Bool, pType: UIActivity.ActivityType?, pError: Error?)?;
		var oIsFinished = false;

		// Once for this sheet: a late call can't finish the next sharing
		let oFinish: () -> Void = {
			guard !oIsFinished else {
				return;
			}
			oIsFinished = true;
			AShareIOS.pShared.mFinish(oResult?.pCompleted ?? false, oResult?.pType, oResult?.pError, inCleanup);
		};

		// Finished when there is a result and the sheet is gone, in any order.
		// The sheet can stay open for another choice and call the handler again
		oController.completionWithItemsHandler = { [weak oController] inType, inCompleted, _, inError in

			// Closing the sheet after a completed activity is not a cancel
			if inCompleted || oResult?.pCompleted != true {
				oResult = (inCompleted, inType, inError);
			}
			if oController?.pIsGone ?? true || oController?.presentingViewController == nil {
				oFinish();
			}
		};

		// No result yet: the chosen activity may still need the text
		oController.pOnDisappear = {
			if oResult != nil {
				oFinish();
			}
		};

		// The handler was never called. Next turn: UIKit may be about to call it
		oController.pOnRelease = {
			DispatchQueue.main.async {
				oFinish();
			};
		};

		// Required on iPad
		if let oPopover = oController.popoverPresentationController, let oView = oParent.view {
			oPopover.sourceView = oView;
			oPopover.sourceRect = CGRect(x: oView.bounds.midX, y: oView.bounds.midY, width: 0, height: 0);
			oPopover.permittedArrowDirections = [];
		}

		oParent.present(oController, animated: true);
	}


	// -----------
	/*
		Ends the sharing: runs the cleanup, then reports an error, or whether the
		activity was completed and its type. The type is an empty string when
		nothing was chosen.
	*/

	private func mFinish(
		_ inCompleted: Bool,
		_ inType: UIActivity.ActivityType?,
		_ inError: Error?,
		_ inCleanup: () -> Void
	) {
		guard pIsSharing else {
			return;
		}
		pIsSharing = false;
		inCleanup();

		if let oError = inError {
			mError(.systemError, oError.localizedDescription);
			return;
		}
		_ = (inType?.rawValue ?? "").withCString { pOnFinished?(inCompleted, $0) };
	}


	// -----------
	/*
		Returns the key window of the active scene, or of the inactive one when
		there is no active. The windows of the privacy screen are skipped.
	*/

	private func mKeyWindow() -> UIWindow? {

		let oScenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene };
		let oScene = oScenes.first { $0.activationState == .foregroundActive }
			?? oScenes.first { $0.activationState == .foregroundInactive };
		let oWindows = oScene?.windows.filter { !($0 is AShareCoverWindow) };
		return oWindows?.first { $0.isKeyWindow } ?? oWindows?.first;
	}


	// -----------
	/*
		Returns the controller to present from: the last one presented in the key
		window which is not being closed.
	*/

	private func mTopController() -> UIViewController? {

		var oController = mKeyWindow()?.rootViewController;
		while let oPresented = oController?.presentedViewController, !oPresented.isBeingDismissed {
			oController = oPresented;
		}
		return oController;
	}


	// -----------
	/*
		Turns the privacy screen on or off: an opaque window over all windows of
		a scene while the scene is not active, or while its screen is captured:
		recorded, mirrored by AirPlay or shared. The picture in the application
		switcher doesn't have the text.

		Unlike FLAG_SECURE of Android, the cover is also seen on the device: the
		application can't be used until the capture ends. The system reports the
		capture after its start, so the first frames can have the text.
		Screenshots are still possible.

		A window, not a view: nothing presented later in the scene gets above it.

		The notifications of the application are not enough on iPad: they are not
		posted when one scene goes to the background and another one stays
		active. Only an active scene is uncovered: an inactive one of Split View
		stays covered until it is activated.

		Scenes not active or captured already are covered at once: there is no
		notification until their next transition.
	*/

	func mSetPrivacyScreenEnabled(_ inIsEnabled: Bool) {

		let oCenter = NotificationCenter.default;

		if !inIsEnabled {
			pPrivacyObservers.forEach { oCenter.removeObserver($0) };
			pPrivacyObservers.removeAll();
			mUncover { _ in true };
			return;
		}
		guard pPrivacyObservers.isEmpty else {
			return;
		}

		pPrivacyObservers = [
			oCenter.addObserver(
				forName: UIApplication.willResignActiveNotification, object: nil, queue: .main
			) { _ in
				UIApplication.shared.connectedScenes.forEach { AShareIOS.pShared.mCover($0) };
			},
			oCenter.addObserver(
				forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main
			) { _ in
				// The other scenes are uncovered by their own didActivateNotification
				AShareIOS.pShared.mUpdateCaptured();
			},
			oCenter.addObserver(
				forName: UIScene.willDeactivateNotification, object: nil, queue: .main
			) { inNotification in
				AShareIOS.pShared.mCover(inNotification.object);
			},
			oCenter.addObserver(
				forName: UIScene.didEnterBackgroundNotification, object: nil, queue: .main
			) { inNotification in
				AShareIOS.pShared.mCover(inNotification.object);
			},
			oCenter.addObserver(
				forName: UIScene.didActivateNotification, object: nil, queue: .main
			) { inNotification in
				// A new scene of a captured screen has no cover yet
				guard let oScene = inNotification.object as? UIWindowScene, !AShareIOS.mIsCaptured(oScene) else {
					AShareIOS.pShared.mCover(inNotification.object);
					return;
				}
				AShareIOS.pShared.mUncover { $0 === oScene };
			},
			oCenter.addObserver(
				forName: UIScreen.capturedDidChangeNotification, object: nil, queue: .main
			) { _ in
				AShareIOS.pShared.mUpdateCaptured();
			}
		];

		// Scenes not active already: no notification until the next transition
		UIApplication.shared.connectedScenes
			.filter { $0.activationState != .foregroundActive }
			.forEach { mCover($0) };
		mUpdateCaptured();
	}


	// -----------
	/*
		Covers the scenes of captured screens and uncovers the active scenes of
		the other ones. A scene which is not active is left as it is.
	*/

	private static func mIsCaptured(_ inScene: UIWindowScene) -> Bool {

		if #available(iOS 17.0, *) {
			return inScene.traitCollection.sceneCaptureState == .active;
		}
		return inScene.screen.isCaptured;
	}


	private func mUpdateCaptured() {

		UIApplication.shared.connectedScenes
			.compactMap { $0 as? UIWindowScene }
			.filter { Self.mIsCaptured($0) }
			.forEach { mCover($0) };
		mUncover { $0.activationState == .foregroundActive && !Self.mIsCaptured($0) };
	}


	// -----------
	/*
		Shows the cover of a scene, does nothing when the scene already has one.
	*/

	private func mCover(_ inScene: Any?) {

		guard let oScene = inScene as? UIWindowScene else {
			return;
		}
		guard !pCovers.contains(where: { $0.windowScene === oScene }) else {
			return;
		}

		let oWindows = oScene.windows.filter { !($0 is AShareCoverWindow) };
		let oController = AShareCoverController();
		oController.pCovered = (oWindows.first { $0.isKeyWindow } ?? oWindows.first)?.rootViewController;
		oController.view.backgroundColor = .systemBackground;

		// Shown, but not made key: the keyboard focus stays where it is
		let oCover = AShareCoverWindow(windowScene: oScene);
		oCover.windowLevel = .alert + 1;
		oCover.backgroundColor = .systemBackground;
		oCover.rootViewController = oController;
		oCover.isHidden = false;
		pCovers.append(oCover);
	}


	// -----------
	/*
		Removes the covers of the scenes selected by the condition, and the
		covers of closed scenes.
	*/

	private func mUncover(_ inIsUncovered: (UIWindowScene) -> Bool) {

		pCovers.removeAll { inCover in
			if let oScene = inCover.windowScene, oScene.activationState != .unattached, !inIsUncovered(oScene) {
				return false;
			}
			inCover.isHidden = true;
			inCover.windowScene = nil;
			return true;
		};
	}
}


// -----------
/*
	C function called from asharedriverios.cpp, as all the functions below. The
	names and the types must be the same in both files. They can be called from
	any thread: the arguments are copied, the work is done on the main thread
	later.

	Sets the callbacks to C++.
*/

@_cdecl("AShareIOS_SetCallbacks")
func AShareIOS_SetCallbacks(
	_ inOnText: @escaping AShareCallbackText,
	_ inOnFinished: @escaping AShareCallbackFinished,
	_ inOnError: @escaping AShareCallbackError
) {
	DispatchQueue.main.async {
		AShareIOS.pShared.mSetCallbacks(inOnText, inOnFinished, inOnError);
	};
}


@_cdecl("AShareIOS_ClearCallbacks")
func AShareIOS_ClearCallbacks() {

	DispatchQueue.main.async {
		AShareIOS.pShared.mClearCallbacks();
	};
}


// -----------
/*
	Starts receiving of text.
*/

@_cdecl("AShareIOS_Init")
func AShareIOS_Init() {

	DispatchQueue.main.async {
		AShareIOS.pShared.mInit();
	};
}


// -----------
/*
	Shares UTF-8 text with the system share sheet. A null pointer or a negative
	length is an empty text.
*/

@_cdecl("AShareIOS_ShareText")
func AShareIOS_ShareText(_ inText: UnsafePointer<CChar>?, _ inLength: Int) {

	let oCount = inText == nil ? 0 : max(0, inLength);
	let oText = String(decoding: UnsafeRawBufferPointer(start: inText, count: oCount), as: UTF8.self);
	DispatchQueue.main.async {
		AShareIOS.pShared.mShareText(oText);
	};
}


// -----------
/*
	Shares sensitive UTF-8 text. The bytes are copied to a wipeable buffer
	before the function returns: the caller can wipe its own ones at once.

	inAllowed: activity types separated by "\n", "*" allows every activity
	except the excluded ones, best effort only (asharesensitiveitem.swift).
	Null or empty is an error and the share sheet is not opened: a mistake of
	the caller must not allow every activity.
*/

@_cdecl("AShareIOS_ShareTextSensitive")
func AShareIOS_ShareTextSensitive(
	_ inText: UnsafePointer<CChar>?,
	_ inLength: Int,
	_ inTitle: UnsafePointer<CChar>?,
	_ inAllowed: UnsafePointer<CChar>?
) {
	let oAllowedText = inAllowed.map { String(cString: $0) } ?? "";
	let oAllowed = Set(
		oAllowedText.split(separator: "\n")
			.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
			.filter { !$0.isEmpty }
	);
	guard !oAllowed.isEmpty else {
		DispatchQueue.main.async {
			AShareIOS.pShared.mError(.noAllowedTargets, "No list of allowed activities for the sensitive text");
		};
		return;
	}
	let oBuffer = AShareSensitiveBuffer(inText, inLength);
	let oTitle = inTitle.map { String(cString: $0) } ?? "";
	DispatchQueue.main.async {
		AShareIOS.pShared.mShareTextSensitive(oBuffer, oTitle, oAllowed);
	};
}


// -----------
/*
	Turns the privacy screen on or off.
*/

@_cdecl("AShareIOS_SetPrivacyScreenEnabled")
func AShareIOS_SetPrivacyScreenEnabled(_ inIsEnabled: Bool) {

	DispatchQueue.main.async {
		AShareIOS.pShared.mSetPrivacyScreenEnabled(inIsEnabled);
	};
}
