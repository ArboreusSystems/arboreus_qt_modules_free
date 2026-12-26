// ----------------------------------------------------------
/*!
	\class ADevice
	\title
	\brief Template file classes/cpp/file.cpp

	\list
	\li @notice Template file classes/file.h
	\li @copyright Arboreus (http://arboreus.systems)
	\li @author Alexandr Kirilov (http://alexandr.kirilov.me)
	\li @created 07/05/2021 at 18:44:46
	\endlist
*/
// ----------------------------------------------------------

// Class header
#include "adevice.h"

// Private header
#include <adevice_private.h>

// Namespace
using namespace ARB;


// -----------
/*!
	\fn

	Doc.
*/

ADevice::ADevice(QObject* parent) : QObject(parent) {

	pConfig = qobject_cast<ADeviceConfig*>(gConfig);

	pScreen = QGuiApplication::primaryScreen();
	QObject::connect(
		pScreen,&QScreen::orientationChanged,
		this,&ADevice::slOrientationChanged
	);

#if defined(Q_OS_IOS)
	pPlatform = _A_ENUM_PLATFORM::IOS;
	pDriver = new ADeviceDriverIOS(this);
#elif defined(Q_OS_ANDROID)
	pPlatform = _A_ENUM_PLATFORM::Android;
	pDriver = new ADeviceDriverAndroid(this);
#elif defined(Q_OS_MACOS)
	pPlatform = _A_ENUM_PLATFORM::MacOS;
	pDriver = new ADeviceDriverMacOS(this);
#else
	pPlatform = _A_ENUM_PLATFORM::Undefined;
	pDriver = new ADeviceDriver(this);
#endif

	pKeyboard = new AKeyboard(pDriver,this);

	_A_DEBUG << "ADevice created with driver" << pDriver->pSignature;
}


// -----------
/*!
	\fn

	Doc.
*/

ADevice::~ADevice(void) {

	_A_DEBUG << "ADevice deleted";
}


// -----------
/*!
	\fn

	Doc.
*/

void ADevice::mInit(void) {

	pDriver->mInit();
	pDriver->mStatusBarStyle(pConfig->ADeviceConfig_StatusBarStyle());
	pType = pDriver->mType();

	_A_DEBUG << "ADevice initiated";

	emit sgInitiated();
}


// -----------
/*!
	\fn

	Doc.
*/

_A_ENUM_DEVICE_TYPE ADevice::mType(void) {

	return pType;
}


// -----------
/*!
	\fn

	Doc.
*/

_A_ENUM_PLATFORM ADevice::mPlatform(void) {

	return pPlatform;
}


// -----------
/*!
	\fn

	Doc.
*/

QString ADevice::mVendor(void) {

	return pDriver->mVendor();
}


// -----------
/*!
	\fn

	Doc.
*/

QString ADevice::mBrand(void) {

	return pDriver->mBrand();
}


// -----------
/*!
	\fn

	Doc.
*/

QString ADevice::mUniqueId(void) {

	return pDriver->mUniqueId();
}


// -----------
/*!
	\fn

	Doc.
*/

bool ADevice::mIsLandscape(void) {

	return pScreen->isLandscape(
		pScreen->orientation()
	);
}


// -----------
/*!
	\fn

	Doc.
*/

void ADevice::mStatusBarStyle(_A_ENUM_DEVICE_STATUS_BAR_STYLE inStyle) {

	pDriver->mStatusBarStyle(inStyle);
}


// -----------
/*!
	\fn

	Doc.
*/

void ADevice::slOrientationChanged(Qt::ScreenOrientation inOrientation) {

	switch (inOrientation) {
		case Qt::PortraitOrientation:
			_A_DEBUG << "Changed orientation 'Portrait':" << inOrientation;
			break;
		case Qt::LandscapeOrientation:
			_A_DEBUG << "Changed orientation 'Landscape':" << inOrientation;
			break;
		case Qt::InvertedLandscapeOrientation:
			_A_DEBUG << "Changed orientation 'Inverted Landscape':" << inOrientation;
			break;
		case Qt::InvertedPortraitOrientation:
			_A_DEBUG << "Changed orientation 'Inverted Portrait':" << inOrientation;
			break;
		default:
			_A_DEBUG << "Changed orientation 'Undefined':" << inOrientation;
			break;
	}

	emit sgOrientationChanged(inOrientation);
}



