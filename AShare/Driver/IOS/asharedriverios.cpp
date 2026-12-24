// ----------------------------------------------------------
/*!
	\class AShareDriverIOS
	\title
	\brief Template file files/cppheader/file.h

	\list
	\li @notice Template file classes/file.h
	\li @copyright Arboreus (http://arboreus.systems)
	\li @author Alexandr Kirilov (http://alexandr.kirilov.me)
	\li @created 22/12/2026 at 20:49:51
	\endlist
*/
// ----------------------------------------------------------

// Before any include: <string.h> declares memset_s only with it
#ifndef __STDC_WANT_LIB_EXT1__
#define __STDC_WANT_LIB_EXT1__ 1
#endif
#include <string.h>

// Class header
#include "asharedriverios.h"

// Namespace
using namespace ARB;

// Implemented in ashareios.swift
extern "C" {

	typedef void (*AShareCallbackText)(const char* inText,ptrdiff_t inLength);
	typedef void (*AShareCallbackFinished)(bool inCompleted,const char* inActivityType);
	typedef void (*AShareCallbackError)(int inCode,const char* inMessage);

	void AShareIOS_SetCallbacks(
		AShareCallbackText inOnText,
		AShareCallbackFinished inOnFinished,
		AShareCallbackError inOnError
	);
	void AShareIOS_ClearCallbacks(void);
	void AShareIOS_Init(void);
	void AShareIOS_ShareText(const char* inText,ptrdiff_t inLength);
	void AShareIOS_ShareTextSensitive(
		const char* inText,
		ptrdiff_t inLength,
		const char* inTitle,
		const char* inAllowed
	);
	void AShareIOS_SetPrivacyScreenEnabled(bool inIsEnabled);
}

// Receiver of the Swift callbacks, all of them come on the main thread
static AShareDriverIOS* pDriverIOS = nullptr;


// -----------
/*!
	\fn

	Doc.
*/

static void fTextReceived(const char* inText,ptrdiff_t inLength) {

	if (pDriverIOS && inText && inLength > 0 && inLength <= pDriverIOS->mMaxIncomingTextBytes()) {
		emit pDriverIOS->sgTextReceived(QString::fromUtf8(inText, inLength));
	}
}


// -----------
/*!
	\fn

	Doc.
*/

static void fFinished(bool inCompleted,const char* inActivityType) {

	if (pDriverIOS) {
		emit pDriverIOS->sgFinished(
			inCompleted,
			QString::fromUtf8(inActivityType)
		);
	}
}


// -----------
/*!
	\fn

	Doc.
*/

static void fError(int inCode,const char* inMessage) {

	if (pDriverIOS) {
		emit pDriverIOS->sgError(
			static_cast<_A_ENUM_SHARE_ERROR>(inCode),
			QString::fromUtf8(inMessage)
		);
	}
}


// -----------
/*!
	\fn

	Doc.
*/

AShareDriverIOS::AShareDriverIOS(QObject* parent) : AShareDriver(parent) {

	pDriverIOS = this;
	AShareIOS_SetCallbacks(&fTextReceived,&fFinished,&fError);

	_A_DEBUG << "AShareDriverIOS created";
}


// -----------
/*!
	\fn

	Doc.
*/

AShareDriverIOS::~AShareDriverIOS(void) {

	if (pDriverIOS == this) {
		pDriverIOS = nullptr;
		AShareIOS_ClearCallbacks();
	}

	_A_DEBUG << "AShareDriverIOS deleted";
}


// -----------
/*!
	\fn

	Doc.
*/

void AShareDriverIOS::slInit(void) {

	AShareDriver::slInit();
	AShareIOS_Init();
}


// -----------
/*!
	\fn

	Doc.
*/

void AShareDriverIOS::mShareText(const QString& inText) {

	const QByteArray oText = inText.toUtf8();
	AShareIOS_ShareText(oText.constData(),oText.size());
}


// -----------
/*!
	\fn

	Doc.
*/

void AShareDriverIOS::mShareTextSensitiveUtf8(QByteArray& inText,const AShareOptions& inOptions) {

	char* const oBytes = inText.data();
	const qsizetype oSize = inText.size();
	const QByteArray oTitle = this->mEffectivePreviewTitle(inOptions).toUtf8();
	const QByteArray oAllowed = this->mEffectiveAllowedActivityTypes(inOptions).join(QLatin1Char('\n')).toUtf8();

	AShareIOS_ShareTextSensitive(oBytes,oSize,oTitle.constData(),oAllowed.constData());

	memset_s(oBytes,oSize,0,oSize);
}


// -----------
/*!
	\fn

	Doc.
*/

void AShareDriverIOS::mSetPrivacyScreenEnabled(bool inIsEnabled) {

	AShareIOS_SetPrivacyScreenEnabled(inIsEnabled);
}


// -----------
/*!
	\fn

	Doc.
*/

int AShareDriverIOS::mMaxIncomingTextBytes(void) const {

	return pMaxIncomingTextBytes;
}
