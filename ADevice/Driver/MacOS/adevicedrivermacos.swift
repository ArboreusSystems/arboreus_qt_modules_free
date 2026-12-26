// ----------------------------------------------------------
//  ADeviceDriverMacOS native part (Swift)
//
//  @copyright Arboreus (http://arboreus.systems)
//  @author Alexandr Kirilov (http://alexandr.kirilov.me)
//  @created 26/12/2026
//
//  C callable functions used by adevicedrivermacos.cpp.
//  Strings are returned as NSString, CFStringRef in C++.
// ----------------------------------------------------------

import Foundation;
import Darwin;
import IOKit;
import IOKit.ps;


// ----------------------------------------
// Helpers

// Hardware model identifier (e.g. "Mac14,13"), nil when not available
private func fADeviceModel() -> String? {

	var oLength = 0;
	guard sysctlbyname("hw.model", nil, &oLength, nil, 0) == 0, oLength > 0 else { return nil; }

	var oBuffer = [UInt8](repeating: 0, count: oLength);
	guard sysctlbyname("hw.model", &oBuffer, &oLength, nil, 0) == 0 else { return nil; }

	let oModel = String(decoding: oBuffer.prefix(while: { $0 != 0 }), as: UTF8.self);
	return oModel.trimmingCharacters(in: .whitespacesAndNewlines);
}

private func fADeviceIsBattery() -> Bool {

	guard let oPowerInfo = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
		let oPowerSources = IOPSCopyPowerSourcesList(oPowerInfo)?.takeRetainedValue() else { return false; }
	return CFArrayGetCount(oPowerSources) > 0;
}

private func fADeviceUniqueId() -> String {

	let oService = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("IOPlatformExpertDevice"));
	guard oService != 0 else { return ""; }
	defer { IOObjectRelease(oService); }

	let oProperty = IORegistryEntryCreateCFProperty(
		oService, kIOPlatformUUIDKey as CFString, kCFAllocatorDefault, 0
	);
	return oProperty?.takeRetainedValue() as? String ?? "";
}

private func fADeviceBrand() -> String {

	guard let oModel = fADeviceModel() else { return "Undefined"; }

	if oModel.hasPrefix("MacBook") { return "MacBook"; }
	if oModel.hasPrefix("iMac") { return "iMac"; }
	if oModel.hasPrefix("MacMini") || oModel.hasPrefix("Macmini") { return "MacMini"; }
	if oModel.hasPrefix("MacPro") { return "MacPro"; }
	if oModel.hasPrefix("Mac") {
		// Современный MacBook на Apple Silicon
		if fADeviceIsBattery() { return "MacBook"; }
		if ["Mac13,1", "Mac13,2", "Mac14,13", "Mac14,14"].contains(where: { oModel.hasPrefix($0) }) {
			return "MacStudio";
		}
		return "MacAppleSilicon";
	}
	return "Undefined";
}


// ----------------------------------------
// Device type, value of AEnumDeviceType::ADeviceType: 3 desktop

@_cdecl("fADeviceDriverMacOS_Type")
public func fADeviceDriverMacOS_Type() -> Int32 {

	return 3;
}


// ----------------------------------------
// Brand: MacBook, iMac, MacMini, MacPro, MacStudio, MacAppleSilicon or
// Undefined

@_cdecl("fADeviceDriverMacOS_Brand")
public func fADeviceDriverMacOS_Brand() -> NSString {

	return fADeviceBrand() as NSString;
}


// ----------------------------------------
// Unique id: hardware UUID of the Mac (IOPlatformUUID), the same for every
// application and user. Empty when not available.

@_cdecl("fADeviceDriverMacOS_UniqueId")
public func fADeviceDriverMacOS_UniqueId() -> NSString {

	return fADeviceUniqueId() as NSString;
}
