// ----------------------------------------------------------
/*!
	\headerfile AClipboardDriver
	\title
	\brief Template file wizard/classes/cpp/file.h

	\list
	\li @notice Template file classes/file.h
	\li @copyright Arboreus (http://arboreus.systems)
	\li @author Alexandr Kirilov (http://alexandr.kirilov.me)
	\li @created 13/09/2026 at 08:10:29
	\endlist
*/
// ----------------------------------------------------------
#ifndef ACLIPBOARDDRIVER_H
#define ACLIPBOARDDRIVER_H

// Precompiled includes
#include <aclipboard_pch.h>

// System includes

// Application includes
#include <alogger.h>

// Constants and definitions
#define _A_ACLIPBOARD_MIME_TOKEN QStringLiteral("application/x-arboreus-aclipboard-token")


// Namesapces
namespace ARB {

// Class definitions
class AClipboardDriver : public QObject {

	Q_OBJECT

	public:

		QString pSignature = QStringLiteral("default");

		explicit AClipboardDriver(QObject* parent = nullptr);
		virtual ~AClipboardDriver(void);

		virtual void mClear(void);
		virtual void mClearSensitive(void);
		virtual void mCopyText(const QString& inText);
		virtual void mCopyTextSensitive(const QString& inText,int inExpireTime);
		virtual QString mPastText(void);
		virtual QString mPastTextSensitive(void);

	private:

		QByteArray pSensitiveToken;
};

} // namespace ARB

#endif // ACLIPBOARDDRIVER_H
