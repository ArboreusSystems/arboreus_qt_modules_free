// ----------------------------------------------------------
/*!
	\headerfile ADeviceDriverMacOS
	\title
	\brief Template file wizard/classes/cpp/file.h

	\list
	\li @notice Template file classes/file.h
	\li @copyright Arboreus (http://arboreus.systems)
	\li @author Alexandr Kirilov (http://alexandr.kirilov.me)
	\li @created 14/10/2026 at 18:11:48
	\endlist
*/
// ----------------------------------------------------------
#ifndef ADEVICEDRIVERMACOS_H
#define ADEVICEDRIVERMACOS_H

// Precompiled includes
#include <adevice_pch.h>

// System includes
#include <CoreFoundation/CoreFoundation.h>

// Application includes
#include <alogger.h>
#include <adevicedriver.h>

// Constants and definitions

// Global functions
extern "C" {

int fADeviceDriverMacOS_Type(void);
CFStringRef fADeviceDriverMacOS_Brand(void);
CFStringRef fADeviceDriverMacOS_UniqueId(void);

} // extern "C"

// Namespace
namespace ARB {

// Class definitions
class ADeviceDriverMacOS : public ADeviceDriver {

	Q_OBJECT

	public:

		explicit ADeviceDriverMacOS(QObject* parent = nullptr);
		virtual ~ADeviceDriverMacOS(void);

		void mInit(void) override;

		_A_ENUM_DEVICE_TYPE mType(void) override;
		QString mVendor(void) override;
		QString mBrand(void) override;
		QString mUniqueId(void) override;
};

} // namespace ARB

#endif // ADEVICEDRIVERMACOS_H
