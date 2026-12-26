// ----------------------------------------------------------
/*!
	\class ADeviceDriverMacOS
	\title
	\brief Template file files/cppheader/file.h

	\list
	\li @notice Template file classes/file.h
	\li @copyright Arboreus (http://arboreus.systems)
	\li @author Alexandr Kirilov (http://alexandr.kirilov.me)
	\li @created 14/10/2026 at 18:11:48
	\endlist
*/
// ----------------------------------------------------------

// Class header
#include "adevicedrivermacos.h"

// Namespace
using namespace ARB;


// -----------
/*!
	\fn

	Doc.
*/

ADeviceDriverMacOS::ADeviceDriverMacOS(QObject* parent) : ADeviceDriver(parent) {

	pSignature = QStringLiteral("macos");

	_A_DEBUG << "ADeviceDriverMacOS created";
}


// -----------
/*!
	\fn

	Doc.
*/

ADeviceDriverMacOS::~ADeviceDriverMacOS(void) {

	_A_DEBUG << "ADeviceDriverMacOS deleted";
}


// -----------
/*!
	\fn

	Doc.
*/

void ADeviceDriverMacOS::mInit(void) {

	_A_DEBUG << "ADeviceDriverMacOS initiated";
}


// -----------
/*!
	\fn

	Doc.
*/

_A_ENUM_DEVICE_TYPE ADeviceDriverMacOS::mType(void) {

	return static_cast<_A_ENUM_DEVICE_TYPE>(fADeviceDriverMacOS_Type());
}


// -----------
/*!
	\fn

	Doc.
*/

QString ADeviceDriverMacOS::mVendor(void) {

	QString oOutput = QStringLiteral("Apple");
	return oOutput;
}


// -----------
/*!
	\fn

	Doc.
*/

QString ADeviceDriverMacOS::mBrand(void) {

	return QString::fromCFString(fADeviceDriverMacOS_Brand());
}


// -----------
/*!
	\fn

	Doc.
*/

QString ADeviceDriverMacOS::mUniqueId(void) {

	return QString::fromCFString(fADeviceDriverMacOS_UniqueId());
}
