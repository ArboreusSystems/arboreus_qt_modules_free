// ----------------------------------------------------------
/*!
	\headerfile AShareDriverAndroid
	\title
	\brief Template file wizard/classes/cpp/file.h

	\list
	\li @notice Template file classes/file.h
	\li @copyright Arboreus (http://arboreus.systems)
	\li @author Alexandr Kirilov (http://alexandr.kirilov.me)
	\li @created 22/12/2026 at 20:55:07
	\endlist
*/
// ----------------------------------------------------------
#ifndef ASHAREDRIVERANDROID_H
#define ASHAREDRIVERANDROID_H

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
class AShareDriverAndroid : public AShareDriver {

	Q_OBJECT

	public:

		explicit AShareDriverAndroid(QObject* parent = nullptr);
		virtual ~AShareDriverAndroid(void);

		virtual void mShareText(const QString& inText) override;
		virtual void mShareTextSensitiveUtf8(QByteArray& inText, const AShareOptions& inOptions = AShareOptions()) override;
		virtual void mSetPrivacyScreenEnabled(bool inIsEnabled) override;
		virtual void mSetMaxIncomingTextBytes(int inBytes) override;

	public slots:

		virtual void slInit(void) override;

	private:

		bool pIsRegistered = false;

		bool mIsRegistered(void);
};

} // namespace ARB

#endif // ASHAREDRIVERANDROID_H
