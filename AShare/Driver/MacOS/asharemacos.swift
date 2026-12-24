/* -------------------------------------------------------------------
 *  @doc
 *  @notice macOS part of AShare, stub: sharing is not supported
 *
 *  @copyright Arboreus (http://arboreus.systems)
 *  @author Alexandr Kirilov (http://alexandr.kirilov.me)
 *  @created 22/12/2026
 * */// --------------------------------------------------------------

import Foundation;


// -----------
/*
	Shares text, called from asharedrivermacos.cpp. The names and the types must
	be the same in both files.

	Sharing is not supported on macOS yet: the function doesn't read the text
	and returns false. C++ reports it to the application as an error.
*/

@_cdecl("AShareMacOS_ShareText")
func AShareMacOS_ShareText(_ inText: UnsafePointer<CChar>?, _ inLength: Int) -> Bool {

	return false;
}


// -----------
/*
	Shares sensitive text, called from asharedrivermacos.cpp.

	Not supported as well: the function doesn't read or copy the text and
	returns false.
*/

@_cdecl("AShareMacOS_ShareTextSensitive")
func AShareMacOS_ShareTextSensitive(_ inText: UnsafePointer<CChar>?, _ inLength: Int) -> Bool {

	return false;
}
