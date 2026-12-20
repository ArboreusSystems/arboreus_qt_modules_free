/* -------------------------------------------------------------------
 *  @doc
 *  @notice Template file tablemodel.h
 *
 *  @copyright Arboreus (http://arboreus.systems)
 *  @author Alexandr Kirilov (http://alexandr.kirilov.me)
 *  @created 28/06/2026 at 11:19:05
 * */// --------------------------------------------------------------

// Class header
#include "aclipboard.h"

// Namespace
using namespace ARB;


// -----------
/*!
	\fn

	Doc.
*/

AClipboard::AClipboard(QObject* parent) : QObject(parent) {

#if defined(Q_OS_IOS)
	pDriver = new AClipboardDriverIOS(this);
#elif defined(Q_OS_ANDROID)
	pDriver = new AClipboardDriverAndroid(this);
#elif defined(Q_OS_MACOS)
	pDriver = new AClipboardDriverMacOS(this);
#else
	pDriver = new AClipboardDriver(this);
#endif

	_A_DEBUG << "AClipboard created with driver" << pDriver->pSignature;
}


// -----------
/*!
	\fn

	Doc.
*/

AClipboard::~AClipboard(void) {

	mClear();

#if DEBUG
	_A_DEBUG << "AClipboard deleted";
#endif
}


// -----------
/*!
	\fn

	Doc.
*/

AClipboard& AClipboard::mInstance(void) {

	static AClipboard oInstance;
	return oInstance;
}


// -----------
/*!
	\fn

	Doc.
*/

void AClipboard::mInit(QObject* inConfig) {

	pConfig = qobject_cast<AClipboardConfig*>(inConfig);

	_A_DEBUG << "AClipboard initiated";

	emit this->sgInitiated();
}


// -----------
/*!
	\fn

	Doc.
*/

void AClipboard::mClear(void) {

	pDriver->mClear();
}


// -----------
/*!
	\fn

	Doc.
*/

void AClipboard::mCopyText(QString inText) {

	pDriver->mCopyText(inText);
}


// -----------
/*!
	\fn

	Doc.
*/

void AClipboard::mCopyTextSensitive(QString inText) {

	pDriver->mCopyTextSensitive(inText,pExpireTime);
}


// -----------
/*!
	\fn

	Doc.
*/

void AClipboard::mCopyTextSensitiveWithExpire(QString inText,int inExpireTime) {

	pDriver->mCopyTextSensitive(inText,inExpireTime);
}


// -----------
/*!
	\fn

	Doc.
*/

QString AClipboard::mPastText(void) {

	return pDriver->mPastText();
}


// -----------
/*!
	\fn

	Doc.
*/

QString AClipboard::mPastTextSensitive(void) {

	return pDriver->mPastTextSensitive();
}


// -----------
/*!
	\fn

	Doc.
*/

int AClipboard::mGetExpireTime(void) {

	return pExpireTime;
}


// -----------
/*!
	\fn

	Doc.
*/

void AClipboard::mSetExpireTime(int inSeconds) {

	pExpireTime = inSeconds;
}
