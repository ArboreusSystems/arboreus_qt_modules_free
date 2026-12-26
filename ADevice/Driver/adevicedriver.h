// ----------------------------------------------------------
/*!
	\headerfile ADeviceDriver
	\title
	\brief Template file wizard/classes/cpp/file.h

	\list
	\li @notice Template file classes/file.h
	\li @copyright Arboreus (http://arboreus.systems)
	\li @author Alexandr Kirilov (http://alexandr.kirilov.me)
	\li @created 22/06/2026 at 13:53:42
	\endlist
*/
// ----------------------------------------------------------
#ifndef ADEVICEDRIVER_H
#define ADEVICEDRIVER_H

// Precompiled includes
#include <adevice_pch.h>

// System includes

// Application includes
#include <alogger.h>
#include <aenumdevicetype.h>
#include <adevicemetatypes.h>

// Constants and definitions


// Namespace
namespace ARB {

// Class definitions
class ADeviceDriver : public QObject {

	Q_OBJECT

	public:

		QString pSignature = QStringLiteral("default");

		explicit ADeviceDriver(QObject* parent = nullptr);
		virtual ~ADeviceDriver(void);

		virtual void mInit(void);

		virtual _A_ENUM_DEVICE_TYPE mType(void);
		virtual void mStatusBarStyle(_A_ENUM_DEVICE_STATUS_BAR_STYLE inStyle);
		virtual QString mVendor(void);
		virtual QString mBrand(void);
		virtual QString mUniqueId(void);
		virtual double mKeyboardHeight(void);
};

} // namespace ARB

#endif // ADEVICEDRIVER_H
