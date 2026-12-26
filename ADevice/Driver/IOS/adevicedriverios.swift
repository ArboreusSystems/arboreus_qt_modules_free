// ----------------------------------------------------------
//  ADeviceDriverIOS native part (Swift)
//
//  @copyright Arboreus (http://arboreus.systems)
//  @author Alexandr Kirilov (http://alexandr.kirilov.me)
//  @created 26/12/2026
//
//  C callable functions used by adevicedriverios.cpp.
//  Strings are returned as NSString, CFStringRef in C++.
// ----------------------------------------------------------

import UIKit;


// ----------------------------------------
// Helpers

// Runs inBody on the main thread and returns its result: directly when
// already there, else synchronously through the main queue.
private func fADeviceOnMain<T: Sendable>(_ inBody: @MainActor () -> T) -> T {

	if Thread.isMainThread {
		return MainActor.assumeIsolated(inBody);
	}
	return DispatchQueue.main.sync {
		return MainActor.assumeIsolated(inBody);
	}
}


// ----------------------------------------
// Device type, values of AEnumDeviceType::ADeviceType: 0 undefined,
// 1 phone, 2 tablet, 3 desktop (Mac Catalyst)

@_cdecl("fADeviceDriverIOS_Type")
public func fADeviceDriverIOS_Type() -> Int32 {

	return fADeviceOnMain { () -> Int32 in
		switch UIDevice.current.userInterfaceIdiom {
			case .phone:
				return 1;
			case .pad:
				return 2;
			case .mac:
				return 3;
			default:
				return 0;
		}
	};
}


// ----------------------------------------
// Brand: iPhone, iPad or OtheriOS. UIDevice is a UIKit API, main thread
// only.

@_cdecl("fADeviceDriverIOS_Brand")
public func fADeviceDriverIOS_Brand() -> NSString {

	return fADeviceOnMain { () -> String in
		switch UIDevice.current.userInterfaceIdiom {
			case .phone:
				return "iPhone";
			case .pad:
				return "iPad";
			default:
				return "OtheriOS";
		}
	} as NSString;
}


// ----------------------------------------
// Unique id: identifierForVendor, the same for every application of the
// vendor on the device, changed after all of them were removed. Empty when
// not available (device not unlocked yet after a restart).

@_cdecl("fADeviceDriverIOS_UniqueId")
public func fADeviceDriverIOS_UniqueId() -> NSString {

	return fADeviceOnMain { () -> String in
		return UIDevice.current.identifierForVendor?.uuidString ?? "";
	} as NSString;
}
