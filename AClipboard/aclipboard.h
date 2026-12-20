// ----------------------------------------------------------
/*!
	\headerfile AClipboard
	\title
	\brief Template file wizard/classes/cpp/file.h

	\list
	\li @notice Template file classes/file.h
	\li @copyright Arboreus (http://arboreus.systems)
	\li @author Alexandr Kirilov (http://alexandr.kirilov.me)
	\li @created 28/06/2026 at 11:19:05
	\endlist
*/
// ----------------------------------------------------------

#ifndef ACLIPBOARD_H
#define ACLIPBOARD_H

// Precompiled includes
#include <aclipboard_pch.h>

// System includes

// Application includes
#include <alogger.h>
#include <aclipboarddriver.h>
#include <aclipboardconfig.h>

// IOS includes
#if defined(Q_OS_IOS)
#include <aclipboarddriverios.h>
#endif

// Android includes
#if defined(Q_OS_ANDROID)
#include <aclipboarddriverandroid.h>
#endif

// MacOS includes
#if defined(Q_OS_MACOS)
#include <aclipboarddrivermacos.h>
#endif

// Constants and definitions
#define A_CLIPBOARD_EXPIRE_TIME_DEFAULT 60

// Namesapces
namespace ARB {

// Class definitions
class AClipboard : public QObject {

	Q_OBJECT

	public:

		static AClipboard& mInstance(void);
		void mInit(QObject* inConfig);

	public slots:

		void mClear(void);
		void mCopyText(QString inText);
		void mCopyTextSensitive(QString inText);
		void mCopyTextSensitiveWithExpire(QString inText,int inExpireTime);
		QString mPastText(void);
		QString mPastTextSensitive(void);
		int mGetExpireTime(void);
		void mSetExpireTime(int inSeconds);

	signals:

		void sgInitiated(void);

	private:

		AClipboardDriver* pDriver = nullptr;
		AClipboardConfig* pConfig = nullptr;

		int pExpireTime = A_CLIPBOARD_EXPIRE_TIME_DEFAULT;

		explicit AClipboard(QObject* parent = nullptr);
		virtual ~AClipboard(void);
		Q_DISABLE_COPY(AClipboard)
};

} // namespace ARB

#endif // ACLIPBOARD_H
