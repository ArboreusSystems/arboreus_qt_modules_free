// ----------------------------------------------------------
/*!
	\class ADeviceDriverAndroid
	\title
	\brief Template file files/cppheader/file.h

	\list
	\li @notice Template file classes/file.h
	\li @copyright Arboreus (http://arboreus.systems)
	\li @author Alexandr Kirilov (http://alexandr.kirilov.me)
	\li @created 23/06/2026 at 13:48:06
	\endlist
*/
// ----------------------------------------------------------

// Class header
#include "adevicedriverandroid.h"

// Namespace
using namespace ARB;


// -----------
/*!
	\fn

	Doc.
*/

static QJniObject fADeviceDriverAndroid_Context(void) {

	QJniObject oContext = QNativeInterface::QAndroidApplication::context();
	if (!oContext.isValid()) _A_WARNING << "ADeviceDriverAndroid no Android context";

	return oContext;
}


// -----------
/*!
	\fn

	Doc.
*/

ADeviceDriverAndroid::ADeviceDriverAndroid(QObject* parent) : ADeviceDriver(parent) {

	pSignature = QStringLiteral("android");

	_A_DEBUG << "ADeviceDriverAndroid created";
}


// -----------
/*!
	\fn

	Doc.
*/

ADeviceDriverAndroid::~ADeviceDriverAndroid(void) {

	_A_DEBUG << "ADeviceDriverAndroid deleted";
}


// -----------
/*!
	\fn

	Doc.
*/

void ADeviceDriverAndroid::mInit(void) {

	_A_DEBUG << "ADeviceDriverAndroid initiated";
}


// -----------
/*!
	\fn

	Doc.
*/

_A_ENUM_DEVICE_TYPE ADeviceDriverAndroid::mType(void) {

	QJniObject oContext = fADeviceDriverAndroid_Context();
	if (!oContext.isValid()) return _A_ENUM_DEVICE_TYPE::Undefined;

	return static_cast<_A_ENUM_DEVICE_TYPE>(QJniObject::callStaticMethod<jint>(
		_A_ADEVICE_ANDROID_JAVA_CLASS,
		"mType",
		"(Landroid/content/Context;)I",
		oContext.object()
	));
}


// -----------
/*!
	\fn

	Doc.
*/

void ADeviceDriverAndroid::mStatusBarStyle(_A_ENUM_DEVICE_STATUS_BAR_STYLE inStyle) {

	QJniObject oContext = fADeviceDriverAndroid_Context();
	if (!oContext.isValid()) return;

	jboolean oAppearance = true;
	if (inStyle == _A_ENUM_DEVICE_STATUS_BAR_STYLE::Light) oAppearance = false;

	QJniObject::callStaticMethod<void>(
		_A_ADEVICE_ANDROID_JAVA_CLASS,
		"mStatusBarStyle",
		"(Landroid/content/Context;Z)V",
		oContext.object(),
		oAppearance
	);
}


// -----------
/*!
	\fn

	Doc.
*/

QString ADeviceDriverAndroid::mVendor(void) {

	QJniObject oVendor = QJniObject::callStaticObjectMethod(
		_A_ADEVICE_ANDROID_JAVA_CLASS,
		"mVendor",
		"()Ljava/lang/String;"
	);

	return oVendor.toString();
}


// -----------
/*!
	\fn

	Doc.
*/

QString ADeviceDriverAndroid::mBrand(void) {

	QJniObject oBrand = QJniObject::callStaticObjectMethod(
		_A_ADEVICE_ANDROID_JAVA_CLASS,
		"mBrand",
		"()Ljava/lang/String;"
	);

	return oBrand.toString();
}


// -----------
/*!
	\fn

	Doc.
*/

QString ADeviceDriverAndroid::mUniqueId(void) {

	QJniObject oContext = fADeviceDriverAndroid_Context();
	if (!oContext.isValid()) return QString();

	QJniObject oUniqueId = QJniObject::callStaticObjectMethod(
		_A_ADEVICE_ANDROID_JAVA_CLASS,
		"mUniqueId",
		"(Landroid/content/Context;)Ljava/lang/String;",
		oContext.object()
	);

	return oUniqueId.isValid() ? oUniqueId.toString() : QString();
}


// -----------
/*!
	\fn

	Doc.
*/

double ADeviceDriverAndroid::mKeyboardHeight(void) {

	QJniObject oContext = fADeviceDriverAndroid_Context();
	if (!oContext.isValid()) return 0.0;

	jint oPixelHeight = QJniObject::callStaticMethod<jint>(
		_A_ADEVICE_ANDROID_JAVA_CLASS,
		"mKeyboardHeight",
		"(Landroid/content/Context;)I",
		oContext.object()
	);

	return oPixelHeight / QGuiApplication::primaryScreen()->devicePixelRatio();
}
