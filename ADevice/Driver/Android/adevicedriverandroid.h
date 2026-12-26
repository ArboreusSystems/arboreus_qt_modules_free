// ----------------------------------------------------------
/*!
	\headerfile ADeviceDriverAndroid
	\title
	\brief Template file wizard/classes/cpp/file.h

	\list
	\li @notice Template file classes/file.h
	\li @copyright Arboreus (http://arboreus.systems)
	\li @author Alexandr Kirilov (http://alexandr.kirilov.me)
	\li @created 23/06/2026 at 13:48:06
	\endlist
*/
// ----------------------------------------------------------
#ifndef ADEVICEDRIVERANDROID_H
#define ADEVICEDRIVERANDROID_H

// System includes
#include <adevice_pch.h>

// Application includes
#include <adevicedriver.h>
#include <alogger.h>

// Constants and definitions
#define _A_ADEVICE_ANDROID_JAVA_CLASS "systems/arboreus/adevice/ADeviceDriverAndroidNative"

// Namespace
namespace ARB {

// Class definitions
class ADeviceDriverAndroid : public ADeviceDriver {

	Q_OBJECT

	public:

		explicit ADeviceDriverAndroid(QObject* parent = nullptr);
		virtual ~ADeviceDriverAndroid(void);

		void mInit(void) override;

		_A_ENUM_DEVICE_TYPE mType(void) override;
		void mStatusBarStyle(_A_ENUM_DEVICE_STATUS_BAR_STYLE inStyle) override;
		QString mVendor(void) override;
		QString mBrand(void) override;
		QString mUniqueId(void) override;
		double mKeyboardHeight(void) override;
};

} // namespace ARB

#endif // ADEVICEDRIVERANDROID_H
