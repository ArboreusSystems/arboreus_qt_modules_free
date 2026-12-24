// ----------------------------------------------------------
/*!
	\headerfile AShareDriverMacOS
	\title
	\brief Template file wizard/classes/cpp/file.h

	\list
	\li @notice Template file classes/file.h
	\li @copyright Arboreus (http://arboreus.systems)
	\li @author Alexandr Kirilov (http://alexandr.kirilov.me)
	\li @created 22/12/2026 at 20:59:20
	\endlist
*/
// ----------------------------------------------------------
#ifndef ASHAREDRIVERMACOS_H
#define ASHAREDRIVERMACOS_H

// Precompiled includes
#include <ashare_pch.h>

// System includes

// Application includes
#include <alogger.h>
#include <asharedriver.h>
#include <asharemetatypes.h>

// Constants and definitions

// Namespace
namespace ARB {

// Class definitions
class AShareDriverMacOS : public AShareDriver {

	Q_OBJECT

	public:

		explicit AShareDriverMacOS(QObject* parent = nullptr);
		virtual ~AShareDriverMacOS(void);

		virtual void mShareText(const QString& inText) override;
		virtual void mShareTextSensitiveUtf8(QByteArray& inText, const AShareOptions& inOptions = AShareOptions()) override;
};

} // namespace ARB

#endif // ASHAREDRIVERMACOS_H
