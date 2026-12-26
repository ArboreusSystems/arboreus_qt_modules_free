// ----------------------------------------------------------
/*!
	\class ADeviceDriverIOS
	\title
	\brief Template file files/cppheader/file.h

	\list
	\li @notice Template file classes/file.h
	\li @copyright Arboreus (http://arboreus.systems)
	\li @author Alexandr Kirilov (http://alexandr.kirilov.me)
	\li @created 22/06/2026 at 13:54:10
	\endlist
*/
// ----------------------------------------------------------

// Class header
#include "adevicedriverios.h"

// Namespace
using namespace ARB;


// -----------
/*!
	\fn

	Doc.
*/

ADeviceDriverIOS::ADeviceDriverIOS(QObject* parent) : ADeviceDriver(parent) {

	pSignature = QStringLiteral("ios");

	_A_DEBUG << "ADeviceDriverIOS created";
}


// -----------
/*!
	\fn

	Doc.
*/

ADeviceDriverIOS::~ADeviceDriverIOS(void) {

	_A_DEBUG << "ADeviceDriverIOS deleted";
}


// -----------
/*!
	\fn

	Doc.
*/

void ADeviceDriverIOS::mInit(void) {

	_A_DEBUG << "ADeviceDriverIOS initiated";
}


// -----------
/*!
	\fn

	Doc.
*/

_A_ENUM_DEVICE_TYPE ADeviceDriverIOS::mType(void) {

	return static_cast<_A_ENUM_DEVICE_TYPE>(fADeviceDriverIOS_Type());
}


// -----------
/*!
	\fn

	Doc.
*/

QString ADeviceDriverIOS::mVendor(void) {

	QString oOutput = QStringLiteral("Apple");
	return oOutput;
}


// -----------
/*!
	\fn

	Doc.
*/

QString ADeviceDriverIOS::mBrand(void) {

	return QString::fromCFString(fADeviceDriverIOS_Brand());
}


// -----------
/*!
	\fn

	Doc.
*/

QString ADeviceDriverIOS::mUniqueId(void) {

	return QString::fromCFString(fADeviceDriverIOS_UniqueId());
}


// -----------
/*!
	\fn

	Doc.
*/

double ADeviceDriverIOS::mKeyboardHeight(void) {

	QInputMethod* oInputMethod = QGuiApplication::inputMethod();
	QRectF oRectangle = oInputMethod->keyboardRectangle();

	return oRectangle.height();
}
