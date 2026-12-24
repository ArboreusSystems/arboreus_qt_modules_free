// ----------------------------------------------------------
/*!
	\headerfile AShareDriver
	\title
	\brief Template file wizard/classes/cpp/file.h

	\list
	\li @notice Template file classes/file.h
	\li @copyright Arboreus (http://arboreus.systems)
	\li @author Alexandr Kirilov (http://alexandr.kirilov.me)
	\li @created 22/12/2026 at 20:48:45
	\endlist
*/
// ----------------------------------------------------------
#ifndef ASHAREDRIVER_H
#define ASHAREDRIVER_H

// Precompiled includes
#include <ashare_pch.h>

// System includes

// Application includes

// Application includes
#include <alogger.h>
#include <asharedatamodels.h>
#include <asharemetatypes.h>

// Constants and definitions

// Namespace
namespace ARB {

// Class definitions
class AShareDriver : public QObject {

	Q_OBJECT

	public:

		explicit AShareDriver(QObject* parent = nullptr);
		virtual ~AShareDriver(void);

		virtual void mShareText(const QString& inText);
		void mShareTextSensitive(const QString& inText,const AShareOptions& inOptions = AShareOptions());
		virtual void mShareTextSensitiveUtf8(QByteArray& inText,const AShareOptions& inOptions = AShareOptions());

		void mSetAllowedActivityTypes(const QStringList& inTypes);
		void mSetPreviewTitle(const QString& inTitle);
		virtual void mSetPrivacyScreenEnabled(bool inIsEnabled);
		virtual void mSetMaxIncomingTextBytes(int inBytes);

	public slots:

		virtual void slInit(void);

	signals:

		void sgInitiated(void);

		void sgTextReceived(const QString& inText);
		void sgFinished(bool inCompleted,const QString& inActivityType);
		void sgError(_A_ENUM_SHARE_ERROR inCode,const QString& inMessage);

	protected:

		static void mWipe(QByteArray& inText);
		const QStringList& mEffectiveAllowedActivityTypes(const AShareOptions& inOptions) const;
		const QString& mEffectivePreviewTitle(const AShareOptions& inOptions) const;

		QStringList pAllowedActivityTypes;
		QString pPreviewTitle = QStringLiteral("Shared text");
		int pMaxIncomingTextBytes = 256 * 1024;
};

} // namespace ARB

#endif // ASHAREDRIVER_H
