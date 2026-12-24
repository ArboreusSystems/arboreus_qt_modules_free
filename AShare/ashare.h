// ----------------------------------------------------------
/*!
	\headerfile AShare
	\title
	\brief Template file wizard/classes/cpp/file.h

	\list
	\li @notice Template file classes/file.h
	\li @copyright Arboreus (http://arboreus.systems)
	\li @author Alexandr Kirilov (http://alexandr.kirilov.me)
	\li @created 30/11/2026 at 18:29:30
	\endlist
*/
// ----------------------------------------------------------

#ifndef ASHARE_H
#define ASHARE_H

// Precompiled includes
#include <ashare_pch.h>

// System includes

// Application includes
#include <alogger.h>
#include <asharedatamodels.h>
#include <asharemetatypes.h>
#include <ashareconfig.h>

// Constants and definitions

// Namespace
namespace ARB {

// Forward declarations
class AShareDriver;

// Class definitions
class AShare : public QObject {

	Q_OBJECT

	public:

		static AShare& mInstance(void);
		void mInit(QObject* inConfig);

		void mShareTextSensitiveUtf8(QByteArray& inText);
		void mShareTextSensitiveUtf8(QByteArray& inText,const AShareOptions& inOptions);
		void mShareTextSensitiveWithOptions(const QString& inText,const AShareOptions& inOptions);

	public slots:

		void slInitiated(void);

		void mShareText(const QString& inText);
		void mShareTextSensitive(const QString& inText);

		void mSetAllowedActivityTypes(const QStringList& inTypes);
		void mSetPreviewTitle(const QString& inTitle);
		void mSetPrivacyScreenEnabled(bool inIsEnabled);
		void mSetMaxIncomingTextBytes(int inBytes);

	signals:

		void sgInit(void);
		void sgInitiated(void);

		void sgTextReceived(const QString& inText);
		void sgFinished(bool inCompleted,const QString& inActivityType);
		void sgError(ARB::AEnumShareError::AShareError inCode,const QString& inMessage);

	private:

		AShareDriver* pDriver = nullptr;
		AShareConfig* pConfig = nullptr;

		explicit AShare(QObject* parent = nullptr);
		virtual ~AShare(void);
		Q_DISABLE_COPY(AShare)
};

} // namespace ARB

#endif // ASHARE_H
