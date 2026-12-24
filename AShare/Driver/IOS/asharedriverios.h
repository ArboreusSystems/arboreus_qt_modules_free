// ----------------------------------------------------------
/*!
	\headerfile AShareDriverIOS
	\title
	\brief Template file wizard/classes/cpp/file.h

	\list
	\li @notice Template file classes/file.h
	\li @copyright Arboreus (http://arboreus.systems)
	\li @author Alexandr Kirilov (http://alexandr.kirilov.me)
	\li @created 22/12/2026 at 20:49:51
	\endlist
*/
// ----------------------------------------------------------
#ifndef ASHAREDRIVERIOS_H
#define ASHAREDRIVERIOS_H

// Precompiled includes
#include <ashare_pch.h>

// System includes

// Application includes
#include <alogger.h>
#include <asharedriver.h>

// Constants and definitions

// Namespace
namespace ARB {

// Class definitions
class AShareDriverIOS : public AShareDriver {

	Q_OBJECT

	public:

		explicit AShareDriverIOS(QObject* parent = nullptr);
		virtual ~AShareDriverIOS(void);

		virtual void mShareText(const QString& inText) override;
		virtual void mShareTextSensitiveUtf8(QByteArray& inText,const AShareOptions& inOptions = AShareOptions()) override;
		virtual void mSetPrivacyScreenEnabled(bool inIsEnabled) override;
		int mMaxIncomingTextBytes(void) const;

	public slots:

		virtual void slInit(void) override;
};

} // namespace ARB

#endif // ASHAREDRIVERIOS_H
