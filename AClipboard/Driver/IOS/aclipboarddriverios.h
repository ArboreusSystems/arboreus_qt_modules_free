// ----------------------------------------------------------
/*!
	\headerfile AClipboardDriverIOS
	\title
	\brief Template file wizard/classes/cpp/file.h

	\list
	\li @notice Template file classes/file.h
	\li @copyright Arboreus (http://arboreus.systems)
	\li @author Alexandr Kirilov (http://alexandr.kirilov.me)
	\li @created 13/09/2026 at 08:12:03
	\endlist
*/
// ----------------------------------------------------------
#ifndef ACLIPBOARDDRIVERIOS_H
#define ACLIPBOARDDRIVERIOS_H

// Precompiled includes
#include <aclipboard_pch.h>

// System includes

// Application includes
#include <alogger.h>
#include <aclipboarddriver.h>

// Constants and definitions

// Global functions
extern "C" {

void fAClipboardDriverIOS_Register(void);
void fAClipboardDriverIOS_Clear(void);
void fAClipboardDriverIOS_ClearSensitive(void);
void fAClipboardDriverIOS_CopyText(const uint16_t* inText,intptr_t inLength);
void fAClipboardDriverIOS_CopyTextSensitive(const uint16_t* inText,intptr_t inLength,intptr_t inExpireTime);
uint16_t* fAClipboardDriverIOS_PastText(intptr_t* outLength);
uint16_t* fAClipboardDriverIOS_PastTextSensitive(intptr_t* outLength);
void fAClipboardDriverIOS_Free(uint16_t* inBuffer,intptr_t inLength);

} // extern "C"

// Namesapces
namespace ARB {

// Class definitions
class AClipboardDriverIOS : public AClipboardDriver {

	Q_OBJECT

	public:

		explicit AClipboardDriverIOS(QObject* parent = nullptr);
		virtual ~AClipboardDriverIOS(void);

		void mClear(void) override;
		void mClearSensitive(void) override;
		void mCopyText(const QString& inText) override;
		void mCopyTextSensitive(const QString& inText,int inExpireTime) override;
		QString mPastText(void) override;
		QString mPastTextSensitive(void) override;
};

} // namespace ARB

#endif // ACLIPBOARDDRIVERIOS_H
