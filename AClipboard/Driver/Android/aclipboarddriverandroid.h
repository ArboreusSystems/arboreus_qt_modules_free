// ----------------------------------------------------------
/*!
	\headerfile AClipboardDriverAndroid
	\title
	\brief Template file wizard/classes/cpp/file.h

	\list
	\li @notice Template file classes/file.h
	\li @copyright Arboreus (http://arboreus.systems)
	\li @author Alexandr Kirilov (http://alexandr.kirilov.me)
	\li @created 13/09/2026 at 08:11:34
	\endlist
*/
// ----------------------------------------------------------
#ifndef ACLIPBOARDDRIVERANDROID_H
#define ACLIPBOARDDRIVERANDROID_H

// Precompiled includes
#include <aclipboard_pch.h>

// System includes

// Application includes
#include <alogger.h>
#include <aclipboarddriver.h>

// Constants and definitions
#define _A_ACLIPBOARD_ANDROID_JAVA_CLASS "systems/arboreus/aclipboard/AClipboardDriverAndroidNative"

// Namesapces
namespace ARB {

// Class definitions
class AClipboardDriverAndroid : public AClipboardDriver {

	Q_OBJECT

	public:

		explicit AClipboardDriverAndroid(QObject* parent = nullptr);
		virtual ~AClipboardDriverAndroid(void);

		void mClear(void) override;
		void mClearSensitive(void) override;
		void mCopyText(const QString& inText) override;
		void mCopyTextSensitive(const QString& inText,int inExpireTime) override;
		QString mPastText(void) override;
		QString mPastTextSensitive(void) override;
};

} // namespace ARB

#endif // ACLIPBOARDDRIVERANDROID_H
