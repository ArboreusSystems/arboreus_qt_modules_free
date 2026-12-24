// ----------------------------------------------------------
/*!
	\class AClipboardDriverAndroid
	\title
	\brief Template file files/cppheader/file.h

	\list
	\li @notice Template file classes/file.h
	\li @copyright Arboreus (http://arboreus.systems)
	\li @author Alexandr Kirilov (http://alexandr.kirilov.me)
	\li @created 13/09/2026 at 08:11:34
	\endlist
*/
// ----------------------------------------------------------

// Class header
#include "aclipboarddriverandroid.h"

// Namespace
using namespace ARB;


// -----------
/*!
	\fn

	Doc.
*/

static QJniObject fAClipboardDriverAndroid_Context(void) {

	QJniObject oContext = QNativeInterface::QAndroidApplication::context();
	if (!oContext.isValid()) _A_WARNING << "AClipboardDriverAndroid no Android context";

	return oContext;
}


// -----------
/*!
	\fn

	Doc.
*/

AClipboardDriverAndroid::AClipboardDriverAndroid(QObject* parent) : AClipboardDriver(parent) {

	pSignature = QStringLiteral("android");

	QJniObject oContext = fAClipboardDriverAndroid_Context();
	if (oContext.isValid()) {
		QJniObject::callStaticMethod<jboolean>(
			_A_ACLIPBOARD_ANDROID_JAVA_CLASS,
			"mRegister",
			"(Landroid/content/Context;)Z",
			oContext.object()
		);
	}

	_A_DEBUG << "AClipboardDriverAndroid created";
}


// -----------
/*!
	\fn

	Doc.
*/

AClipboardDriverAndroid::~AClipboardDriverAndroid(void) {

	_A_DEBUG << "AClipboardDriverAndroid deleted";
}


// -----------
/*!
	\fn

	Removes the clipboard content at once, a sensitive clip with a
	pending expiry included, and cancels that expiry.
*/

void AClipboardDriverAndroid::mClear(void) {

	QJniObject oContext = fAClipboardDriverAndroid_Context();
	if (!oContext.isValid()) return;

	jboolean oResult = QJniObject::callStaticMethod<jboolean>(
		_A_ACLIPBOARD_ANDROID_JAVA_CLASS,
		"mClear",
		"(Landroid/content/Context;)Z",
		oContext.object()
	);

	_A_DEBUG << "AClipboardDriverAndroid clipboard cleared:" << bool(oResult);
}


// -----------
/*!
	\fn

	Clears the clipboard, and cancels the pending expiry, only if it
	still holds the sensitive text this driver copied.
*/

void AClipboardDriverAndroid::mClearSensitive(void) {

	QJniObject oContext = fAClipboardDriverAndroid_Context();
	if (!oContext.isValid()) return;

	QJniObject::callStaticMethod<jboolean>(
		_A_ACLIPBOARD_ANDROID_JAVA_CLASS,
		"mClearSensitive",
		"(Landroid/content/Context;)Z",
		oContext.object()
	);
}


// -----------
/*!
	\fn

	Doc.
*/

void AClipboardDriverAndroid::mCopyText(const QString& inText) {

	QJniObject oContext = fAClipboardDriverAndroid_Context();
	if (!oContext.isValid()) return;

	QJniObject oText = QJniObject::fromString(inText);

	jboolean oResult = QJniObject::callStaticMethod<jboolean>(
		_A_ACLIPBOARD_ANDROID_JAVA_CLASS,
		"mCopyText",
		"(Landroid/content/Context;Ljava/lang/String;)Z",
		oContext.object(),
		oText.object<jstring>()
	);
	if (!oResult) _A_WARNING << "AClipboardDriverAndroid can't copy text";
}


// -----------
/*!
	\fn

	Doc.
*/

void AClipboardDriverAndroid::mCopyTextSensitive(const QString& inText,int inExpireTime) {

	QJniObject oContext = fAClipboardDriverAndroid_Context();
	if (!oContext.isValid()) return;

	QJniEnvironment oEnvironment;
	const jsize oLength = static_cast<jsize>(inText.size());

	jcharArray oArray = oEnvironment->NewCharArray(oLength);
	if (oEnvironment.checkAndClearExceptions() || !oArray) {
		_A_WARNING << "AClipboardDriverAndroid can't allocate Java buffer";
		return;
	}

	if (oLength > 0) {
		oEnvironment->SetCharArrayRegion(
			oArray,0,oLength,reinterpret_cast<const jchar*>(inText.utf16())
		);
		if (oEnvironment.checkAndClearExceptions()) {
			_A_WARNING << "AClipboardDriverAndroid can't fill Java buffer";
			oEnvironment->DeleteLocalRef(oArray);
			return;
		}
	}

	jboolean oResult = QJniObject::callStaticMethod<jboolean>(
		_A_ACLIPBOARD_ANDROID_JAVA_CLASS,
		"mCopyTextSensitive",
		"(Landroid/content/Context;[CI)Z",
		oContext.object(),
		oArray,
		static_cast<jint>(inExpireTime)
	);

	oEnvironment->DeleteLocalRef(oArray);

	if (!oResult) {
		_A_WARNING << "AClipboardDriverAndroid can't copy sensitive text";
		return;
	}

	_A_DEBUG << "AClipboardDriverAndroid sensitive text copied";
}


// -----------
/*!
	\fn

	Doc.
*/

QString AClipboardDriverAndroid::mPastText(void) {

	QJniObject oContext = fAClipboardDriverAndroid_Context();
	if (!oContext.isValid()) return QString();

	QJniObject oText = QJniObject::callStaticObjectMethod(
		_A_ACLIPBOARD_ANDROID_JAVA_CLASS,
		"mPastText",
		"(Landroid/content/Context;)Ljava/lang/String;",
		oContext.object()
	);

	return oText.isValid() ? oText.toString() : QString();
}


// -----------
/*!
	\fn

	Doc.
*/

QString AClipboardDriverAndroid::mPastTextSensitive(void) {

	QJniObject oContext = fAClipboardDriverAndroid_Context();
	if (!oContext.isValid()) return QString();

	QJniObject oResult = QJniObject::callStaticObjectMethod(
		_A_ACLIPBOARD_ANDROID_JAVA_CLASS,
		"mPastTextSensitive",
		"(Landroid/content/Context;)[C",
		oContext.object()
	);
	if (!oResult.isValid()) return QString();

	QJniEnvironment oEnvironment;
	jcharArray oArray = oResult.object<jcharArray>();
	const jsize oLength = oEnvironment->GetArrayLength(oArray);
	if (oEnvironment.checkAndClearExceptions() || oLength <= 0) return QString();

	jchar* oChars = oEnvironment->GetCharArrayElements(oArray,nullptr);
	if (!oChars) {
		oEnvironment.checkAndClearExceptions();
		return QString();
	}

	// Zeroes the Java array and releases it, also when QString throws
	// std::bad_alloc
	struct AElementsGuard {
		JNIEnv* pEnvironment;
		jcharArray pArray;
		jchar* pChars;
		jsize pLength;
		~AElementsGuard(void) {
			std::fill(pChars,pChars + pLength,jchar(0));
			pEnvironment->ReleaseCharArrayElements(pArray,pChars,0);
		}
	} oGuard{oEnvironment.jniEnv(),oArray,oChars,oLength};

	return QString(reinterpret_cast<const QChar*>(oChars),static_cast<qsizetype>(oLength));
}
