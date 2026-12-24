// ----------------------------------------------------------
/*!
	\class AShareDriverAndroid
	\title
	\brief Template file files/cppheader/file.h

	\list
	\li @notice Template file classes/file.h
	\li @copyright Arboreus (http://arboreus.systems)
	\li @author Alexandr Kirilov (http://alexandr.kirilov.me)
	\li @created 22/12/2026 at 20:55:07
	\endlist
*/
// ----------------------------------------------------------

// Class header
#include "asharedriverandroid.h"

// Namespace
using namespace ARB;

// Constants and definitions
static const char* A_CLASS = "systems/arboreus/ashare/AShareAndroid";

// Receiver of the Java callbacks, they come on the Android main thread, not
// the Qt one: signals are emitted by queued calls
static QMutex pMutex;
static AShareDriverAndroid* pDriverAndroid = nullptr;


// -----------
/*!
	\fn

	Doc.
*/

static void JNICALL fTextReceived(JNIEnv*, jclass, jstring inText) {

	const QString oText = QJniObject(inText).toString();

	QMutexLocker oLocker(&pMutex);
	if (pDriverAndroid) {
		AShareDriverAndroid* oDriver = pDriverAndroid;
		QMetaObject::invokeMethod(oDriver, [oDriver, oText]() {
			emit oDriver->sgTextReceived(oText);
		}, Qt::QueuedConnection);
	}
}


// -----------
/*!
	\fn

	Doc.
*/

static void JNICALL fFinished(JNIEnv*, jclass, jboolean inCompleted, jstring inActivityType) {

	const bool oCompleted = (inCompleted == JNI_TRUE);
	const QString oActivityType = QJniObject(inActivityType).toString();

	QMutexLocker oLocker(&pMutex);
	if (pDriverAndroid) {
		AShareDriverAndroid* oDriver = pDriverAndroid;
		QMetaObject::invokeMethod(oDriver, [oDriver, oCompleted, oActivityType]() {
			emit oDriver->sgFinished(oCompleted, oActivityType);
		}, Qt::QueuedConnection);
	}
}


// -----------
/*!
	\fn

	Doc.
*/

static void JNICALL fError(JNIEnv*, jclass, jint inCode, jstring inMessage) {

	const _A_ENUM_SHARE_ERROR oCode = static_cast<_A_ENUM_SHARE_ERROR>(inCode);
	const QString oMessage = QJniObject(inMessage).toString();

	QMutexLocker oLocker(&pMutex);
	if (pDriverAndroid) {
		AShareDriverAndroid* oDriver = pDriverAndroid;
		QMetaObject::invokeMethod(oDriver, [oDriver, oCode, oMessage]() {
			emit oDriver->sgError(oCode, oMessage);
		}, Qt::QueuedConnection);
	}
}


// -----------
/*!
	\fn

	Copies the text to a new Java byte array. Returns an invalid object when
	there is not enough memory.
*/

static QJniObject fNewBytes(const QByteArray& inText) {

	if (inText.size() < 0 || inText.size() > std::numeric_limits<jsize>::max()) {
		return QJniObject();
	}

	QJniEnvironment oEnvironment;
	const jsize oSize = static_cast<jsize>(inText.size());

	jbyteArray oBytes = oEnvironment->NewByteArray(oSize);
	if (!oBytes) {
		oEnvironment.checkAndClearExceptions();
		return QJniObject();
	}
	oEnvironment->SetByteArrayRegion(oBytes, 0, oSize, reinterpret_cast<const jbyte*>(inText.constData()));

	return QJniObject::fromLocalRef(oBytes);
}


// -----------
/*!
	\fn

	Doc.
*/

AShareDriverAndroid::AShareDriverAndroid(QObject* parent) : AShareDriver(parent) {

	{
		QMutexLocker oLocker(&pMutex);
		pDriverAndroid = this;
	}

	const JNINativeMethod oMethods[] = {
		{"nativeTextReceived", "(Ljava/lang/String;)V", reinterpret_cast<void*>(fTextReceived)},
		{"nativeFinished", "(ZLjava/lang/String;)V", reinterpret_cast<void*>(fFinished)},
		{"nativeError", "(ILjava/lang/String;)V", reinterpret_cast<void*>(fError)}
	};
	QJniEnvironment oEnvironment;
	pIsRegistered = oEnvironment.registerNativeMethods(A_CLASS, oMethods, 3);

	_A_DEBUG << "AShareDriverAndroid created";
}


// -----------
/*!
	\fn

	Doc.
*/

AShareDriverAndroid::~AShareDriverAndroid(void) {

	{
		// Another driver may have been created since
		QMutexLocker oLocker(&pMutex);
		if (pDriverAndroid == this) {
			pDriverAndroid = nullptr;
		}
	}

	_A_DEBUG << "AShareDriverAndroid deleted";
}


// -----------
/*!
	\fn

	Doc.
*/

bool AShareDriverAndroid::mIsRegistered(void) {

	if (!pIsRegistered) {
		emit this->sgError(
			_A_ENUM_SHARE_ERROR::JavaClassesMissing,
			QStringLiteral("AShare Java classes are not in the application package")
		);
	}
	return pIsRegistered;
}


// -----------
/*!
	\fn

	Doc.
*/

void AShareDriverAndroid::slInit(void) {

	AShareDriver::slInit();

	if (this->mIsRegistered()) {
		QJniEnvironment oEnvironment;
		QJniObject::callStaticMethod<void>(A_CLASS, "mInit", "()V");
		oEnvironment.checkAndClearExceptions();
	}
}


// -----------
/*!
	\fn

	Doc.
*/

void AShareDriverAndroid::mShareText(const QString& inText) {

	if (!this->mIsRegistered()) {
		return;
	}

	const QJniObject oBytes = fNewBytes(inText.toUtf8());
	if (!oBytes.isValid()) {
		emit this->sgError(_A_ENUM_SHARE_ERROR::OutOfMemory, QStringLiteral("Not enough memory to share the text"));
		return;
	}

	QJniEnvironment oEnvironment;
	const QJniObject oContext = QNativeInterface::QAndroidApplication::context();
	QJniObject::callStaticMethod<void>(
		A_CLASS, "mShareText", "(Landroid/content/Context;[B)V",
		oContext.object(), oBytes.object()
	);
	oEnvironment.checkAndClearExceptions();
}


// -----------
/*!
	\fn

	Shares sensitive text by the secure picker. The text, the title and the
	allowed applications go in one call: Java keeps none of them between calls.

	The text is wiped in any case. Java has its own copy and wipes it itself.
*/

void AShareDriverAndroid::mShareTextSensitiveUtf8(QByteArray& inText, const AShareOptions& inOptions) {

	if (!this->mIsRegistered()) {
		mWipe(inText);
		return;
	}

	const QJniObject oBytes = fNewBytes(inText);
	mWipe(inText);
	if (!oBytes.isValid()) {
		emit this->sgError(_A_ENUM_SHARE_ERROR::OutOfMemory, QStringLiteral("Not enough memory to share the text"));
		return;
	}

	QJniEnvironment oEnvironment;
	const QJniObject oContext = QNativeInterface::QAndroidApplication::context();
	const QJniObject oTitle = QJniObject::fromString(this->mEffectivePreviewTitle(inOptions));
	const QJniObject oAllowed = QJniObject::fromString(
		this->mEffectiveAllowedActivityTypes(inOptions).join(QLatin1Char('\n'))
	);
	QJniObject::callStaticMethod<void>(
		A_CLASS, "mShareTextSensitive",
		"(Landroid/content/Context;[BLjava/lang/String;Ljava/lang/String;)V",
		oContext.object(), oBytes.object(), oTitle.object<jstring>(), oAllowed.object<jstring>()
	);
	oEnvironment.checkAndClearExceptions();
}


// -----------
/*!
	\fn

	Doc.
*/

void AShareDriverAndroid::mSetPrivacyScreenEnabled(bool inIsEnabled) {

	if (!this->mIsRegistered()) {
		return;
	}

	QJniEnvironment oEnvironment;
	const QJniObject oContext = QNativeInterface::QAndroidApplication::context();
	QJniObject::callStaticMethod<void>(
		A_CLASS, "mSetPrivacyScreenEnabled", "(Landroid/content/Context;Z)V",
		oContext.object(), jboolean(inIsEnabled)
	);
	oEnvironment.checkAndClearExceptions();
}


// -----------
/*!
	\fn

	Sets the maximum accepted size in UTF-8 bytes for incoming shared text.
*/

void AShareDriverAndroid::mSetMaxIncomingTextBytes(int inBytes) {

	AShareDriver::mSetMaxIncomingTextBytes(inBytes);

	if (!this->mIsRegistered()) {
		return;
	}

	QJniEnvironment oEnvironment;
	QJniObject::callStaticMethod<void>(
		A_CLASS, "mSetMaxIncomingTextBytes", "(I)V", jint(pMaxIncomingTextBytes)
	);
	oEnvironment.checkAndClearExceptions();
}
