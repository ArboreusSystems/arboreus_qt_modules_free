// ----------------------------------------------------------
/*!
	\headerfile AClipboardDriverMacOS
	\title
	\brief Template file wizard/classes/cpp/file.h

	\list
	\li @notice Template file classes/file.h
	\li @copyright Arboreus (http://arboreus.systems)
	\li @author Alexandr Kirilov (http://alexandr.kirilov.me)
	\li @created 13/09/2026 at 09:16:31
	\endlist
*/
// ----------------------------------------------------------
#ifndef ACLIPBOARDDRIVERMACOS_H
#define ACLIPBOARDDRIVERMACOS_H

// Precompiled includes
#include <aclipboard_pch.h>

// System includes

// Application includes
#include <alogger.h>
#include <aclipboarddriver.h>

// Constants and definitions

// Global functions
extern "C" {

void fAClipboardDriverMacOS_Register(void);
void fAClipboardDriverMacOS_Clear(void);
void fAClipboardDriverMacOS_ClearSensitive(void);
void fAClipboardDriverMacOS_CopyText(const uint16_t* inText,intptr_t inLength);
bool fAClipboardDriverMacOS_CopyTextSensitive(const uint16_t* inText,intptr_t inLength,intptr_t inExpireTime);
uint16_t* fAClipboardDriverMacOS_PastText(intptr_t* outLength);
uint16_t* fAClipboardDriverMacOS_PastTextSensitive(intptr_t* outLength);
void fAClipboardDriverMacOS_Free(uint16_t* inBuffer,intptr_t inLength);

} // extern "C"

// Namesapces
namespace ARB {

// Class definitions
class AClipboardDriverMacOS : public AClipboardDriver {

	Q_OBJECT

	public:

		explicit AClipboardDriverMacOS(QObject* parent = nullptr);
		virtual ~AClipboardDriverMacOS(void);

		void mClear(void) override;
		void mClearSensitive(void) override;
		void mCopyText(const QString& inText) override;
		void mCopyTextSensitive(const QString& inText,int inExpireTime) override;
		QString mPastText(void) override;
		QString mPastTextSensitive(void) override;
};

} // namespace ARB

#endif // ACLIPBOARDDRIVERMACOS_H
