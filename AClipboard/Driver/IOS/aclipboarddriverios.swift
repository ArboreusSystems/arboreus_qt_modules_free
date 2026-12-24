// ----------------------------------------------------------
//  AClipboardDriverIOS native part (Swift)
//
//  @copyright Arboreus (http://arboreus.systems)
//  @author Alexandr Kirilov (http://alexandr.kirilov.me)
//  @created 20/12/2026
//
//  C callable functions used by aclipboarddriverios.cpp.
//  Text crosses the boundary as UTF-16 code units; buffers returned
//  to C++ are allocated here and must be released with
//  fAClipboardDriverIOS_Free (zeroed before freeing).
//
//  Threading: UIPasteboard is a UIKit API, main thread only. Every
//  function may be called from any thread: off the main thread it runs
//  the pasteboard access synchronously on the main queue. Don't call
//  them from a thread the main thread is blocked waiting for (e.g. the
//  receiver side of a Qt::BlockingQueuedConnection from the GUI
//  thread): that would deadlock.
//
//  Memory: the String values UIKit returns live on the Swift heap and
//  can't be zeroed; only the UTF-16 buffers handed to C++ are under
//  our control and are zeroed on release.
//
//  Destruction: fAClipboardDriverIOS_Register installs a
//  UIApplication.willTerminateNotification observer clearing a sensitive
//  copy at once, whatever its expirationDate. The pasteboard is left
//  alone when it holds anything else (changeCount moved).
//  iOS posts it when a running (foreground or background, not
//  suspended) app terminates; a suspended app is killed without notice,
//  then the expirationDate of sensitive items applies.
// ----------------------------------------------------------

import UIKit;
import UniformTypeIdentifiers;
import Darwin;


// ----------------------------------------
// Constants

// Plain text types accepted by the sensitive paste (no URL, no rich text)
private let cAClipboardPlainTextTypes: [String] = [
	UTType.utf8PlainText.identifier,
	UTType.plainText.identifier
];


// ----------------------------------------
// Helpers

private func fAClipboardString(_ inText: UnsafePointer<UInt16>?, _ inLength: Int) -> String {

	guard let oText = inText, inLength > 0 else { return ""; }
	return String(decoding: UnsafeBufferPointer(start: oText, count: inLength), as: UTF16.self);
}

private func fAClipboardBuffer(_ inText: String, _ inOutLength: UnsafeMutablePointer<Int>?) -> UnsafeMutablePointer<UInt16>? {

	let oUTF16 = inText.utf16;
	let oLength = oUTF16.count;
	inOutLength?.pointee = oLength;
	if oLength == 0 { return nil; }

	let oBuffer = UnsafeMutablePointer<UInt16>.allocate(capacity: oLength);
	var oIndex = 0;
	for oUnit in oUTF16 {
		oBuffer[oIndex] = oUnit;
		oIndex += 1;
	}
	return oBuffer;
}

// Runs inBody on the main thread and returns its result: directly when
// already there, else synchronously through the main queue. Only
// Sendable values (String, Bool, Void) cross back, buffers are built
// by the caller.
private func fAClipboardOnMain<T: Sendable>(_ inBody: @MainActor () -> T) -> T {

	if Thread.isMainThread {
		return MainActor.assumeIsolated(inBody);
	}
	return DispatchQueue.main.sync {
		return MainActor.assumeIsolated(inBody);
	}
}

// changeCount right after the last sensitive copy, nil when there is none
// (never copied, cleared or replaced through this library)
@MainActor
private var gAClipboardSensitiveChangeCount: Int? = nil;

// Removes every item at once, items with a pending expirationDate
// included. numberOfItems, like hasStrings, does not trigger the paste
// prompt: if anything is left, the items are reset again.
@MainActor
private func fAClipboardClearOnMain() {

	let oPasteboard = UIPasteboard.general;
	oPasteboard.setItems([], options: [.localOnly: true]);
	if oPasteboard.numberOfItems > 0 {
		oPasteboard.items = [];
	}
	gAClipboardSensitiveChangeCount = nil;
}

// Clears only if the sensitive copy is still on the pasteboard. Reading
// changeCount does not trigger the paste prompt.
@MainActor
private func fAClipboardClearSensitiveOnMain() {

	guard let oChangeCount = gAClipboardSensitiveChangeCount else { return; }
	gAClipboardSensitiveChangeCount = nil;
	if UIPasteboard.general.changeCount == oChangeCount {
		fAClipboardClearOnMain();
	}
}


// ----------------------------------------
// Destruction hook, installed once per process

@MainActor
private var gAClipboardTerminateObserver: NSObjectProtocol? = nil;

@MainActor
private func fAClipboardRegisterOnMain() {

	guard gAClipboardTerminateObserver == nil else { return; }

	// queue nil: the block runs synchronously on the posting (main)
	// thread, before iOS goes on with the termination
	gAClipboardTerminateObserver = NotificationCenter.default.addObserver(
		forName: UIApplication.willTerminateNotification, object: nil, queue: nil
	) { _ in
		fAClipboardDriverIOS_ClearSensitive();
	};
}


// ----------------------------------------
// Register: installs the destruction hook (idempotent). Off the main
// thread it is installed asynchronously on the main queue, so it never
// waits for a busy main thread.

@_cdecl("fAClipboardDriverIOS_Register")
public func fAClipboardDriverIOS_Register() {

	if Thread.isMainThread {
		MainActor.assumeIsolated {
			fAClipboardRegisterOnMain();
		}
		return;
	}
	DispatchQueue.main.async {
		MainActor.assumeIsolated {
			fAClipboardRegisterOnMain();
		}
	}
}


// ----------------------------------------
// Clear: removes every item at once, a sensitive item with a pending
// expirationDate included, local only (nothing goes to Universal
// Clipboard / Handoff).

@_cdecl("fAClipboardDriverIOS_Clear")
public func fAClipboardDriverIOS_Clear() {

	fAClipboardOnMain {
		fAClipboardClearOnMain();
	}
}


// ----------------------------------------
// Clear sensitive: as Clear, only if the last sensitive copy is still on
// the pasteboard

@_cdecl("fAClipboardDriverIOS_ClearSensitive")
public func fAClipboardDriverIOS_ClearSensitive() {

	fAClipboardOnMain {
		fAClipboardClearSensitiveOnMain();
	}
}


// ----------------------------------------
// Regular copy

@_cdecl("fAClipboardDriverIOS_CopyText")
public func fAClipboardDriverIOS_CopyText(_ inText: UnsafePointer<UInt16>?, _ inLength: Int) {

	let oText = fAClipboardString(inText, inLength);
	fAClipboardOnMain {
		UIPasteboard.general.string = oText;
		gAClipboardSensitiveChangeCount = nil;
	}
}


// ----------------------------------------
// Sensitive copy: local only, the item never leaves the device
// (no Universal Clipboard / Handoff / iCloud sync). With inExpireTime
// (seconds) above 0, iOS removes the item by itself after that time,
// even if the app is suspended, killed or crashes before it is pasted.

@_cdecl("fAClipboardDriverIOS_CopyTextSensitive")
public func fAClipboardDriverIOS_CopyTextSensitive(_ inText: UnsafePointer<UInt16>?, _ inLength: Int, _ inExpireTime: Int) {

	let oText = fAClipboardString(inText, inLength);
	fAClipboardOnMain {
		let oItem: [String: Any] = [UTType.utf8PlainText.identifier: oText];
		var oOptions: [UIPasteboard.OptionsKey: Any] = [.localOnly: true];
		if inExpireTime > 0 {
			oOptions[.expirationDate] = Date().addingTimeInterval(TimeInterval(inExpireTime));
		}
		UIPasteboard.general.setItems([oItem], options: oOptions);
		gAClipboardSensitiveChangeCount = UIPasteboard.general.changeCount;
	}
}


// ----------------------------------------
// Regular paste. hasStrings does not trigger the iOS paste prompt,
// so the prompt is shown only when there is text to read. URLs and
// rich text are returned as their string representation.

@_cdecl("fAClipboardDriverIOS_PastText")
public func fAClipboardDriverIOS_PastText(_ inOutLength: UnsafeMutablePointer<Int>?) -> UnsafeMutablePointer<UInt16>? {

	inOutLength?.pointee = 0;
	let oText: String? = fAClipboardOnMain {
		let oPasteboard = UIPasteboard.general;
		guard oPasteboard.hasStrings else { return nil; }
		return oPasteboard.string;
	}
	guard let oText else { return nil; }
	return fAClipboardBuffer(oText, inOutLength);
}


// ----------------------------------------
// Sensitive paste: plain text items only (a copied URL or rich text is
// not read), the pasteboard is cleared right after reading. The type
// check, like hasStrings, does not trigger the iOS paste prompt. When the
// user denies the paste, string is nil and the pasteboard is left as is.
// Reading may wait for the prompt: content that replaced the item
// meanwhile (changeCount moved) is not cleared.

@_cdecl("fAClipboardDriverIOS_PastTextSensitive")
public func fAClipboardDriverIOS_PastTextSensitive(_ inOutLength: UnsafeMutablePointer<Int>?) -> UnsafeMutablePointer<UInt16>? {

	inOutLength?.pointee = 0;
	let oText: String? = fAClipboardOnMain {
		let oPasteboard = UIPasteboard.general;
		guard oPasteboard.contains(pasteboardTypes: cAClipboardPlainTextTypes) else { return nil; }
		let oBefore = oPasteboard.changeCount;
		guard let oValue = oPasteboard.string else { return nil; }
		if oPasteboard.changeCount == oBefore {
			fAClipboardClearOnMain();
		}
		return oValue;
	}
	guard let oText else { return nil; }
	return fAClipboardBuffer(oText, inOutLength);
}


// ----------------------------------------
// Buffer release: zeroed with memset_s (not optimized away), then freed.
// (nullptr, 0) is accepted: the paste functions return it when there is
// nothing to read.

@_cdecl("fAClipboardDriverIOS_Free")
public func fAClipboardDriverIOS_Free(_ inBuffer: UnsafeMutablePointer<UInt16>?, _ inLength: Int) {

	guard let oBuffer = inBuffer else { return; }
	if inLength > 0 {
		let oSize = inLength * MemoryLayout<UInt16>.stride;
		_ = memset_s(oBuffer, oSize, 0, oSize);
	}
	oBuffer.deallocate();
}
