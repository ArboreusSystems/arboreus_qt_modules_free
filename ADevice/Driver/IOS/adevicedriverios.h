// ----------------------------------------------------------
/*!
	\headerfile ADeviceDriverIOS
	\title
	\brief Template file wizard/classes/cpp/file.h

	\list
	\li @notice Template file classes/file.h
	\li @copyright Arboreus (http://arboreus.systems)
	\li @author Alexandr Kirilov (http://alexandr.kirilov.me)
	\li @created 22/06/2026 at 13:54:10
	\endlist
*/
// ----------------------------------------------------------
#ifndef ADEVICEDRIVERIOS_H
#define ADEVICEDRIVERIOS_H

// System includes
#include <adevice_pch.h>
#include <CoreFoundation/CoreFoundation.h>

// Application includes
#include <adevicedriver.h>
#include <alogger.h>

// Constants and definitions

// Global functions
extern "C" {

int fADeviceDriverIOS_Type(void);
CFStringRef fADeviceDriverIOS_Brand(void);
CFStringRef fADeviceDriverIOS_UniqueId(void);

} // extern "C"

// Namespace
namespace ARB {

// Class definitions
class ADeviceDriverIOS : public ADeviceDriver {

	Q_OBJECT

	public:

		explicit ADeviceDriverIOS(QObject* parent = nullptr);
		virtual ~ADeviceDriverIOS(void);

		void mInit(void) override;
		_A_ENUM_DEVICE_TYPE mType(void) override;
		QString mVendor(void) override;
		QString mBrand(void) override;
		QString mUniqueId(void) override;
		double mKeyboardHeight(void) override;
};

} // namespace ARB

#endif // ADEVICEDRIVERIOS_H
