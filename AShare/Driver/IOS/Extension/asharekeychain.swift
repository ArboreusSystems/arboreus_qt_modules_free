/* -------------------------------------------------------------------
 *  @doc
 *  @notice Text passed from the Share Extension to the application, used by both
 *
 *  @copyright Arboreus (http://arboreus.systems)
 *  @author Alexandr Kirilov (http://alexandr.kirilov.me)
 *  @created 22/12/2026
 * */// --------------------------------------------------------------

import Foundation;
import Security;


// -----------
/*
	Text passed from the extension to the application. The extension is another
	process and can't call the application: the text is a keychain item in the
	access group "<TEAMID>.<application bundle id>.ashare" of both targets
	(AShare.entitlements.in). This file is compiled into both of them.

	The item is readable only while the device is unlocked, never synced or
	restored on another device, deleted when the application reads it.
*/

enum AShareKeychain {

	// Maximum unread items kept in the keychain (matches Android's A_INBOX_LIMIT).
	// When full, the oldest unread item is evicted before storing a new one.
	static let pInboxLimit = 8;


	// -----------
	/*
		Name of the Darwin notification posted by the extension when the text is
		stored. The notification itself has no data.
	*/

	static func mNotification(_ inAppBundleId: String) -> CFString {

		return "\(inAppBundleId).ashare" as CFString;
	}


	// -----------
	/*
		Stores the text in an ordered FIFO queue of up to pInboxLimit unread
		items. When the queue is full, the oldest unread items are deleted first.
		Returns the status of the keychain.

		Every item gets a zero-padded microsecond timestamp + UUID account key so
		lexicographical order matches chronological FIFO order and mTake never
		deletes an item stored after the one it read.
	*/

	static func mStore(_ inText: String, _ inAppBundleId: String) -> OSStatus {

		guard let oMatch = mItem(inAppBundleId) else {
			return errSecMissingEntitlement;
		}

		// Evict oldest unread items when already at capacity
		let oAccounts = mSortedAccounts(oMatch);
		if oAccounts.pStatus != errSecSuccess && oAccounts.pStatus != errSecItemNotFound {
			return oAccounts.pStatus;
		}
		var oExisting = oAccounts.pAccounts;
		while oExisting.count >= pInboxLimit {
			let oOldest = oExisting.removeFirst();
			var oDelete = oMatch;
			oDelete[kSecAttrAccount] = oOldest;
			SecItemDelete(oDelete as CFDictionary);
		}

		var oText = inText;
		let oData = oText.withUTF8 { NSMutableData(bytes: $0.baseAddress, length: $0.count) };

		let oMicros = UInt64(max(0.0, Date().timeIntervalSince1970) * 1_000_000.0);
		let oAccount = String(format: "%020llu-%@", oMicros, UUID().uuidString);

		var oAdd = oMatch;
		oAdd[kSecAttrAccount] = oAccount;
		oAdd[kSecValueData] = oData;
		oAdd[kSecAttrAccessible] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly;
		let oStatus = SecItemAdd(oAdd as CFDictionary, nil);

		mWipe(oData);
		return oStatus;
	}


	// -----------
	/*
		Fills the buffer with zeros.

		memset_s: the compiler can't remove it as a dead store before the
		deallocation.
	*/

	static func mWipe(_ inData: NSMutableData) {

		_ = memset_s(inData.mutableBytes, inData.length, 0, inData.length);
	}


	// -----------
	/*
		Reads one text and deletes its item. Returns the status and a buffer,
		which the caller has to wipe by mWipe.

		Can be called twice for the same text, by the notification and by the
		activation of the application. Only the call which has deleted the item
		gets the text, the other one gets errSecItemNotFound.

		When the item can't be deleted, for example the device was locked after
		the read, the text is not returned: it would be delivered again later. The
		item stays and is taken by the next call.
	*/

	static func mTake(_ inAppBundleId: String) -> (pStatus: OSStatus, pData: NSMutableData?) {

		guard let oMatch = mItem(inAppBundleId) else {
			return (errSecMissingEntitlement, nil);
		}

		let oListed = mSortedAccounts(oMatch);
		guard oListed.pStatus == errSecSuccess else {
			return (oListed.pStatus, nil);
		}

		for oAccount in oListed.pAccounts {
			var oQuery = oMatch;
			oQuery[kSecAttrAccount] = oAccount;
			oQuery[kSecReturnData] = true;
			oQuery[kSecMatchLimit] = kSecMatchLimitOne;

			var oResult: CFTypeRef?;
			let oStatus = SecItemCopyMatching(oQuery as CFDictionary, &oResult);
			if oStatus == errSecItemNotFound {
				continue;
			}
			guard oStatus == errSecSuccess else {
				return (oStatus, nil);
			}
			guard let oValue = oResult as? NSData else {
				return (errSecDecode, nil);
			}

			// Delete only the exact item read
			var oDelete = oMatch;
			oDelete[kSecAttrAccount] = oAccount;
			let oDeleteStatus = SecItemDelete(oDelete as CFDictionary);
			if oDeleteStatus == errSecItemNotFound {
				// Already taken by a concurrent call: move to the next queued item
				continue;
			}
			guard oDeleteStatus == errSecSuccess else {
				return (oDeleteStatus, nil);
			}
			// Bytes and length: always a copy made now, not at the first write.
			// The immutable data returned by the system can only be released
			return (oStatus, NSMutableData(bytes: oValue.bytes, length: oValue.length));
		}

		return (errSecItemNotFound, nil);
	}


	// -----------
	/*
		Returns all queued item account keys sorted oldest-first (FIFO), without
		reading item payloads into memory.
	*/

	private static func mSortedAccounts(_ inMatch: [CFString: Any]) -> (pStatus: OSStatus, pAccounts: [String]) {

		var oQuery = inMatch;
		oQuery[kSecReturnAttributes] = true;
		oQuery[kSecMatchLimit] = kSecMatchLimitAll;

		var oResult: CFTypeRef?;
		let oStatus = SecItemCopyMatching(oQuery as CFDictionary, &oResult);
		guard oStatus == errSecSuccess else {
			return (oStatus, []);
		}
		guard let oItems = oResult as? [[String: Any]] else {
			return (errSecDecode, []);
		}
		let oAccounts = oItems
			.compactMap { $0[kSecAttrAccount as String] as? String }
			.sorted();
		return (errSecSuccess, oAccounts);
	}


	// -----------
	/*
		Query of every item with a text, the account is not set. Returns nil
		without the team prefix or the bundle id.
	*/

	private static func mItem(_ inAppBundleId: String) -> [CFString: Any]? {

		guard let oPrefix = mAppIdentifierPrefix(), !inAppBundleId.isEmpty else {
			return nil;
		}
		return [
			kSecClass: kSecClassGenericPassword,
			kSecAttrService: "AShare.incoming",
			kSecAttrAccessGroup: "\(oPrefix)\(inAppBundleId).ashare"
		];
	}


	// -----------
	/*
		Returns the team prefix "<TEAMID>.", with the dot. Xcode replaces
		$(AppIdentifierPrefix) in Info.plist of the application and of the
		extension (CMakeLists.txt), as it does in the entitlements.

		Returns nil when the key is missing or the variable was not replaced. An
		empty value is accepted: in a build without a team (simulator) the group
		in the entitlements has no prefix either.
	*/

	private static func mAppIdentifierPrefix() -> String? {

		guard let oPrefix = Bundle.main.infoDictionary?["AShareAppIdentifierPrefix"] as? String,
			!oPrefix.contains("$")
		else {
			return nil;
		}
		return oPrefix;
	}
}
