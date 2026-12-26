// ----------------------------------------------------------
/*!
	\class ADeviceDriver
	\title
	\brief Template file files/cppheader/file.h

	\list
	\li @notice Template file classes/file.h
	\li @copyright Arboreus (http://arboreus.systems)
	\li @author Alexandr Kirilov (http://alexandr.kirilov.me)
	\li @created 22/06/2026 at 13:53:42
	\endlist
*/
// ----------------------------------------------------------

// Class header
#include "adevicedriver.h"

// Namespace
using namespace ARB;


// -----------
/*!
	\fn

	Doc.
*/

ADeviceDriver::ADeviceDriver(QObject* parent) : QObject{parent} {}


// -----------
/*!
	\fn

	Doc.
*/

ADeviceDriver::~ADeviceDriver(void) {}


// -----------
/*!
	\fn

	Doc.
*/

void ADeviceDriver::mInit(void) {}


// -----------
/*!
	\fn

	Doc.
*/

_A_ENUM_DEVICE_TYPE ADeviceDriver::mType(void) {

	return _A_ENUM_DEVICE_TYPE::Undefined;
}


// -----------
/*!
	\fn

	Doc.
*/

void ADeviceDriver::mStatusBarStyle(_A_ENUM_DEVICE_STATUS_BAR_STYLE inStyle) {

	Q_UNUSED(inStyle);
}


// -----------
/*!
	\fn

	Doc.
*/

QString ADeviceDriver::mVendor(void) {

	QString oOutput = QStringLiteral("Undefined");
	return oOutput;
}


// -----------
/*!
	\fn

	Doc.
*/

QString ADeviceDriver::mBrand(void) {

	QString oOutput = QStringLiteral("Undefined");
	return oOutput;
}


// -----------
/*!
	\fn

	Doc.
*/

QString ADeviceDriver::mUniqueId(void) {

	return QString();
}


// -----------
/*!
	\fn

	Doc.
*/

double ADeviceDriver::mKeyboardHeight(void) {

	return 0.0;
}
