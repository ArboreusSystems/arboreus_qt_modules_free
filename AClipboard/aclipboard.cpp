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

// Drivers
#include <aclipboarddriver.h>
#if defined(Q_OS_IOS)
#include <aclipboarddriverios.h>
#elif defined(Q_OS_ANDROID)
#include <aclipboarddriverandroid.h>
#elif defined(Q_OS_MACOS)
#include <aclipboarddrivermacos.h>
#endif

// Namespace
using namespace ARB;


// -----------
/*!
	\fn

	Doc.
*/

static int fAClipboard_ExpireTime(int inSeconds) {

	if (inSeconds >= 0) return inSeconds;

	_A_WARNING << "AClipboard negative expire time" << inSeconds << "replaced with 0, no expiry";
	return 0;
}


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

	mQuitHook();

	_A_DEBUG << "AClipboard created with driver" << pDriver->pSignature;
}


// -----------
/*!
	\fn

	Doc.
*/

AClipboard::~AClipboard(void) {

#ifdef QT_DEBUG
	_A_DEBUG << "AClipboard deleted";
#endif
}


// -----------
/*!
	\fn

	Doc.
*/

AClipboard& AClipboard::mInstance(void) {

	static AClipboard* oInstance = new AClipboard();
	return *oInstance;
}


// -----------
/*!
	\fn

	Doc.
*/

void AClipboard::mQuitHook(void) {

	QCoreApplication* oApplication = QCoreApplication::instance();
	if (!oApplication) return;

	connect(
		oApplication,&QCoreApplication::aboutToQuit,
		this,&AClipboard::mOnAboutToQuit,
		static_cast<Qt::ConnectionType>(Qt::DirectConnection | Qt::UniqueConnection)
	);
}


// -----------
/*!
	\fn

	Doc.
*/

void AClipboard::mOnAboutToQuit(void) {

	pDriver->mClearSensitive();
}


// -----------
/*!
	\fn

	Doc.
*/

void AClipboard::mInit(QObject* inConfig) {

	mQuitHook();

	pConfig = qobject_cast<AClipboardConfig*>(inConfig);
	if (pConfig) {
		mSetExpireTime(pConfig->AClipboardConfig_DefaultExpireTime());
	} else if (inConfig) {
		_A_WARNING << "AClipboard config object doesn't implement AClipboardConfig, ignored";
	}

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

	mCopyTextSensitiveWithExpire(inText,pExpireTime);
}


// -----------
/*!
	\fn

	Doc.
*/

void AClipboard::mCopyTextSensitiveWithExpire(QString inText,int inExpireTime) {

	mQuitHook();
	pDriver->mCopyTextSensitive(inText,fAClipboard_ExpireTime(inExpireTime));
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

	pExpireTime = fAClipboard_ExpireTime(inSeconds);
}
