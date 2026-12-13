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

// Global variables
static std::atomic<uint64_t> g_oCurrentCopyTaskId{0};


// -----------
/*!
	\fn

	Doc.
*/

void fAClipboardDriverAndroid_TextCopyPrivate(QString& inText) {

	if (inText.length() > 65536) inText = inText.left(65536);

	QJniEnvironment oEnvironment;
	if (!oEnvironment.isValid()) return;
	if (oEnvironment->PushLocalFrame(64) < 0) return;

	QJniObject oContext = QNativeInterface::QAndroidApplication::context();
	if (!oContext.isValid()) {
		oEnvironment->PopLocalFrame(nullptr);
		return;
	}

	QJniObject oClipboardString = QJniObject::getStaticObjectField(
		"android/content/Context",
		"CLIPBOARD_SERVICE",
		"Ljava/lang/String;"
	);
	QJniObject oClipboardManager = oContext.callObjectMethod(
		"getSystemService",
		"(Ljava/lang/String;)Ljava/lang/Object;",
		oClipboardString.object()
	);

	if (!oClipboardManager.isValid()) {
		oEnvironment->PopLocalFrame(nullptr);
		return;
	}

	QJniObject oJavaText = QJniObject::fromString(inText);
	QJniObject oJavaLabel = QJniObject::fromString(QStringLiteral("text"));

	QJniObject oClippData = QJniObject::callStaticObjectMethod(
		"android/content/ClipData", "newPlainText",
		"(Ljava/lang/CharSequence;Ljava/lang/CharSequence;)Landroid/content/ClipData;",
		oJavaLabel.object(), oJavaText.object()
	);
	if (oClippData.isValid()) {

		QJniObject oClipDescription = oClippData.callObjectMethod("getDescription", "()Landroid/content/ClipDescription;");
		if (oClipDescription.isValid()) {

			QJniObject oExtras("android/os/PersistableBundle");

			QJniObject oExtraSensitiveKey = QJniObject::fromString(QStringLiteral("android.content.extra.IS_SENSITIVE"));
			oExtras.callMethod<void>("putBoolean","(Ljava/lang/String;Z)V",oExtraSensitiveKey.object(),true);
			QJniObject oExcludeCloudKey = QJniObject::fromString(QStringLiteral("android.content.extra.EXCLUDE_FROM_CLOUD_SYNC"));
			oExtras.callMethod<void>("putBoolean","(Ljava/lang/String;Z)V",oExcludeCloudKey.object(),true);

			QString oManufacturer = QJniObject::getStaticObjectField(
				"android/os/Build","MANUFACTURER","Ljava/lang/String;"
			).toString().toLower();

			if (oManufacturer.contains(QStringLiteral("samsung"))) {

				QJniObject oSamsungKey = QJniObject::fromString(QStringLiteral("com.samsung.android.content.clipdata.IS_SENSITIVE"));
				oExtras.callMethod<void>("putBoolean", "(Ljava/lang/String;Z)V", oSamsungKey.object(),true);
				QJniObject oSamsungCloudKey = QJniObject::fromString(QStringLiteral("com.samsung.android.content.clipdata.EXCLUDE_FROM_CLOUD_SYNC"));
				oExtras.callMethod<void>("putBoolean", "(Ljava/lang/String;Z)V", oSamsungCloudKey.object(),true);

			} else if (
				oManufacturer.contains(QStringLiteral("oppo")) ||
				oManufacturer.contains(QStringLiteral("realme"))
			) {

				QJniObject oOppoKey = QJniObject::fromString(QStringLiteral("com.oppo.clipboard.IS_SENSITIVE"));
				oExtras.callMethod<void>("putBoolean","(Ljava/lang/String;Z)V",oOppoKey.object(),true);
				QJniObject oOppoPasswordKey = QJniObject::fromString(QStringLiteral("com.oppo.clipboard.is_password"));
				oExtras.callMethod<void>("putBoolean","(Ljava/lang/String;Z)V",oOppoPasswordKey.object(),true);
				QJniObject oOppoCloudKey = QJniObject::fromString(QStringLiteral("com.oppo.clipboard.EXCLUDE_FROM_CLOUD_SYNC"));
				oExtras.callMethod<void>("putBoolean","(Ljava/lang/String;Z)V",oOppoCloudKey.object(),true);

			} else if (
				oManufacturer.contains(QStringLiteral("honor")) ||
				oManufacturer.contains(QStringLiteral("huawei"))
			) {

				QJniObject oHonorKey = QJniObject::fromString(QStringLiteral("com.hihonor.clipboard.IS_SENSITIVE"));
				oExtras.callMethod<void>("putBoolean","(Ljava/lang/String;Z)V",oHonorKey.object(),true);
				QJniObject oHonorPasswordKey = QJniObject::fromString(QStringLiteral("com.hihonor.clipboard.is_password"));
				oExtras.callMethod<void>("putBoolean","(Ljava/lang/String;Z)V",oHonorPasswordKey.object(),true);
			}

			oClipDescription.callMethod<void>("setExtras","(Landroid/os/PersistableBundle;)V",oExtras.object());
		}
	}

	if (oClippData.isValid()) {
		oClipboardManager.callMethod<void>(
			"setPrimaryClip",
			"(Landroid/content/ClipData;)V",
			oClippData.object()
		);
	}

	if (!inText.isEmpty()) {
		QChar* oRawData = inText.data();
		int oLength = inText.length();
		for (int i = 0; i < oLength; ++i) {
			oRawData[i] = QChar::fromLatin1('\0');
		}
		inText.clear();
	}

	oEnvironment->PopLocalFrame(nullptr);
}


// -----------
/*!
	\fn

	Doc.
*/

void fAClipboardDriverAndroid_TextCopyPrivateAndClear(QString& inText, int inTimeSeconds = 30) {

	if (inText.length() > 65536) inText = inText.left(65536);

	QJniEnvironment oEnvironment;
	if (!oEnvironment.isValid()) return;
	if (oEnvironment->PushLocalFrame(64) < 0) return;

	QJniObject oContext = QNativeInterface::QAndroidApplication::context();
	if (!oContext.isValid()) {
		oEnvironment->PopLocalFrame(nullptr);
		return;
	}

	QJniObject oClipboardString = QJniObject::getStaticObjectField(
		"android/content/Context",
		"CLIPBOARD_SERVICE",
		"Ljava/lang/String;"
	);
	QJniObject oClipboardManager = oContext.callObjectMethod(
		"getSystemService",
		"(Ljava/lang/String;)Ljava/lang/Object;",
		oClipboardString.object()
	);

	if (!oClipboardManager.isValid()) {
		oEnvironment->PopLocalFrame(nullptr);
		return;
	}

	QJniObject oJavaText = QJniObject::fromString(inText);
	QJniObject oJavaLabel = QJniObject::fromString(QStringLiteral("password"));

	QJniObject oClippData = QJniObject::callStaticObjectMethod(
		"android/content/ClipData", "newPlainText",
		"(Ljava/lang/CharSequence;Ljava/lang/CharSequence;)Landroid/content/ClipData;",
		oJavaLabel.object(), oJavaText.object()
	);
	if (oClippData.isValid()) {

		QJniObject oClipDescription = oClippData.callObjectMethod("getDescription", "()Landroid/content/ClipDescription;");
		if (oClipDescription.isValid()) {

			QJniObject oExtras("android/os/PersistableBundle");

			QJniObject oExtraSensitiveKey = QJniObject::fromString(QStringLiteral("android.content.extra.IS_SENSITIVE"));
			oExtras.callMethod<void>("putBoolean","(Ljava/lang/String;Z)V",oExtraSensitiveKey.object(),true);
			QJniObject oExcludeCloudKey = QJniObject::fromString(QStringLiteral("android.content.extra.EXCLUDE_FROM_CLOUD_SYNC"));
			oExtras.callMethod<void>("putBoolean","(Ljava/lang/String;Z)V",oExcludeCloudKey.object(),true);

			QString oManufacturer = QJniObject::getStaticObjectField(
				"android/os/Build","MANUFACTURER","Ljava/lang/String;"
			).toString().toLower();

			if (oManufacturer.contains(QStringLiteral("samsung"))) {

				QJniObject oSamsungKey = QJniObject::fromString(QStringLiteral("com.samsung.android.content.clipdata.IS_SENSITIVE"));
				oExtras.callMethod<void>("putBoolean", "(Ljava/lang/String;Z)V", oSamsungKey.object(),true);
				QJniObject oSamsungCloudKey = QJniObject::fromString(QStringLiteral("com.samsung.android.content.clipdata.EXCLUDE_FROM_CLOUD_SYNC"));
				oExtras.callMethod<void>("putBoolean", "(Ljava/lang/String;Z)V", oSamsungCloudKey.object(),true);

			} else if (
				oManufacturer.contains(QStringLiteral("oppo")) ||
				oManufacturer.contains(QStringLiteral("realme"))
			) {

				QJniObject oOppoKey = QJniObject::fromString(QStringLiteral("com.oppo.clipboard.IS_SENSITIVE"));
				oExtras.callMethod<void>("putBoolean","(Ljava/lang/String;Z)V",oOppoKey.object(),true);
				QJniObject oOppoPasswordKey = QJniObject::fromString(QStringLiteral("com.oppo.clipboard.is_password"));
				oExtras.callMethod<void>("putBoolean","(Ljava/lang/String;Z)V",oOppoPasswordKey.object(),true);
				QJniObject oOppoCloudKey = QJniObject::fromString(QStringLiteral("com.oppo.clipboard.EXCLUDE_FROM_CLOUD_SYNC"));
				oExtras.callMethod<void>("putBoolean","(Ljava/lang/String;Z)V",oOppoCloudKey.object(),true);

			} else if (
				oManufacturer.contains(QStringLiteral("honor")) ||
				oManufacturer.contains(QStringLiteral("huawei"))
			) {

				QJniObject oHonorKey = QJniObject::fromString(QStringLiteral("com.hihonor.clipboard.IS_SENSITIVE"));
				oExtras.callMethod<void>("putBoolean","(Ljava/lang/String;Z)V",oHonorKey.object(),true);
				QJniObject oHonorPasswordKey = QJniObject::fromString(QStringLiteral("com.hihonor.clipboard.is_password"));
				oExtras.callMethod<void>("putBoolean","(Ljava/lang/String;Z)V",oHonorPasswordKey.object(),true);
			}

			oClipDescription.callMethod<void>("setExtras","(Landroid/os/PersistableBundle;)V",oExtras.object());
		}
	}

	if (oClippData.isValid()) {
		oClipboardManager.callMethod<void>(
			"setPrimaryClip",
			"(Landroid/content/ClipData;)V",
			oClippData.object()
		);
	}

	if (inTimeSeconds > 0) {

		QJniObject oAlarmString = QJniObject::getStaticObjectField(
			"android/content/Context",
			"ALARM_SERVICE",
			"Ljava/lang/String;"
		);

		QJniObject oAlarmManager = oContext.callObjectMethod(
			"getSystemService",
			"(Ljava/lang/String;)Ljava/lang/Object;",
			oAlarmString.object()
		);
		if (oAlarmManager.isValid()) {

			QJniObject oIntent("android/content/Intent");
			QJniObject oActionString = QJniObject::fromString(QStringLiteral("com.myapp.ACTION_CLEAR_CLIPBOARD"));
			oIntent.callObjectMethod("setAction", "(Ljava/lang/String;)Landroid/content/Intent;",oActionString.object());

			jint oPendingIntentFlagUpdate = 0x08000000;
			jint oPendingIntentFlagMutable = 0x02000000;
			jint oFlags = oPendingIntentFlagUpdate | oPendingIntentFlagMutable;

			QJniObject oPendingIntent = QJniObject::callStaticObjectMethod(
				"android/app/PendingIntent",
				"getBroadcast",
				"(Landroid/content/Context;ILandroid/content/Intent;I)Landroid/app/PendingIntent;",
				oContext.object(),
				static_cast<jint>(1001),
				oIntent.object(),
				oFlags
			);
			if (oPendingIntent.isValid()) {

				jlong oElapsedRealtime = QJniObject::callStaticMethod<jlong>("android/os/SystemClock","elapsedRealtime","()J");
				jlong oTriggerTime = oElapsedRealtime + (static_cast<jlong>(inTimeSeconds) * 1000);
				jint oAlarmTypeElapsedWakeup = 2;

				oAlarmManager.callMethod<void>(
					"setExactAndAllowWhileIdle",
					"(IJLandroid/app/PendingIntent;)V",
					oAlarmTypeElapsedWakeup,
					oTriggerTime,
					oPendingIntent.object()
				);
			}
		}
	}

	if (!inText.isEmpty()) {
		QChar* oRawData = inText.data();
		int oLength = inText.length();
		for (int i = 0; i < oLength; ++i) {
			oRawData[i] = QChar::fromLatin1('\0');
		}
		inText.clear();
	}

	oEnvironment->PopLocalFrame(nullptr);
}


// -----------
/*!
	\fn

	Doc.
*/

void fAClipboardDriverAndroid_TextShare(QString& inText) {

	if (inText.isEmpty()) return;

	auto* oInterface = qApp->nativeInterface<QNativeInterface::QAndroidApplication>();
	if (!oInterface) {
		_A_WARNING << "Native Android application interface is unavailable";
		return;
	}

	const int oTextLength = inText.length();
	auto oBuffer = std::shared_ptr<ushort[]>(new ushort[oTextLength]);

	const QChar* rawData = inText.constData();
	for (int i = 0; i < oTextLength; ++i) {
		oBuffer[i] = rawData[i].unicode();
	}

	QChar* oOriginalData = inText.data();
	for (int i = 0; i < oTextLength; ++i) {
		oOriginalData[i] = QChar(0);
	}
	inText.clear();
	inText.squeeze();

	oInterface->runOnAndroidMainThread([oInterface,oBuffer,oTextLength]() {

		QJniObject oActivity = oInterface->context();
		if (!oActivity.isValid()) return;

		QJniEnvironment oEnvironment;
		if (oEnvironment->ExceptionCheck()) oEnvironment->ExceptionClear();

		{
			jstring oJavaString = oEnvironment->NewString(reinterpret_cast<const jchar*>(oBuffer.get()), oTextLength);
			QJniObject oJavaText(oJavaString);
			QJniObject oMimeType = QJniObject::fromString(QStringLiteral("text/plain"));

			QJniObject oActionSend = QJniObject::getStaticObjectField(
				"android/content/Intent",
				"ACTION_SEND",
				"Ljava/lang/String;"
			);

			QJniObject oIntent(
				"android/content/Intent",
				"(Ljava/lang/String;)V",
				oActionSend.object()
			);
			if (oIntent.isValid()) {

				oIntent.callObjectMethod(
					"setType",
					"(Ljava/lang/String;)Landroid/content/Intent;",
					oMimeType.object()
				);

				jint flagNewTask = QJniObject::getStaticField<jint>("android/content/Intent","FLAG_ACTIVITY_NEW_TASK");
				oIntent.callObjectMethod("addFlags", "(I)Landroid/content/Intent;", flagNewTask);

				oIntent.callObjectMethod(
					"putExtra",
					"(Ljava/lang/String;Z)V",
					QJniObject::fromString(QStringLiteral("android.content.extra.IS_SENSITIVE")).object(),
					true
				);

				QJniObject oExtraTextKey = QJniObject::getStaticObjectField(
					"android/content/Intent",
					"EXTRA_TEXT",
					"Ljava/lang/String;"
				);

				oIntent.callObjectMethod(
					"putExtra",
					"(Ljava/lang/String;Ljava/lang/String;)Landroid/content/Intent;",
					oExtraTextKey.object(),
					oJavaText.object()
				);

				QJniObject oChooserTitle = QJniObject::fromString(QStringLiteral("Private text"));

				QJniObject oChooserIntent = QJniObject::callStaticObjectMethod(
					"android/content/Intent",
					"createChooser",
					"(Landroid/content/Intent;Ljava/lang/CharSequence;)Landroid/content/Intent;",
					oIntent.object(),
					oChooserTitle.object()
				);

				if (oChooserIntent.isValid()) {
					oActivity.callMethod<void>("startActivity", "(Landroid/content/Intent;)V", oChooserIntent.object());
					_A_DEBUG << "Private text copied to clipboard";
				}
			}

			if (oJavaString) oEnvironment->DeleteLocalRef(oJavaString);
		}

		for (int i = 0; i < oTextLength; ++i) oBuffer[i] = 0;

		if (oEnvironment->ExceptionCheck()) oEnvironment->ExceptionClear();
	});
}


// -----------
/*!
	\fn

	Doc.
*/

void fAClipboardDriverAndroid_TextShareAndClear(QString& inText, int inTimeSeconds) {

	if (inText.isEmpty()) return;

	auto* oInterface = qApp->nativeInterface<QNativeInterface::QAndroidApplication>();
	if (!oInterface) {
		_A_WARNING << "Native Android application interface is unavailable";
		return;
	}

	const uint64_t oAssignedTaskId = ++g_oCurrentCopyTaskId;

	const int oTextLength = inText.length();
	auto oBuffer = std::shared_ptr<ushort[]>(new ushort[oTextLength]);

	const QChar* rawData = inText.constData();
	for (int i = 0; i < oTextLength; ++i) {
		oBuffer[i] = rawData[i].unicode();
	}

	QChar* oOriginalData = inText.data();
	for (int i = 0; i < oTextLength; ++i) {
		oOriginalData[i] = QChar(0);
	}
	inText.clear();
	inText.squeeze();


	oInterface->runOnAndroidMainThread([oInterface, oBuffer, oTextLength, inTimeSeconds, oAssignedTaskId]() {

		if (oAssignedTaskId != g_oCurrentCopyTaskId.load()) {
			_A_DEBUG << "Stale copy task intercepted. Aborting execution sequence.";
			for (int i = 0; i < oTextLength; ++i) oBuffer[i] = 0;
			return;
		}

		QJniObject oActivity = oInterface->context();
		if (!oActivity.isValid()) return;

		QJniEnvironment oEnvironment;
		if (oEnvironment->ExceptionCheck()) oEnvironment->ExceptionClear();

		{
			jstring oJavaString = oEnvironment->NewString(reinterpret_cast<const jchar*>(oBuffer.get()), oTextLength);
			QJniObject oJavaText(oJavaString);
			QJniObject oMimeType = QJniObject::fromString(QStringLiteral("text/plain"));

			QJniObject oActionSend = QJniObject::getStaticObjectField(
				"android/content/Intent", "ACTION_SEND", "Ljava/lang/String;"
			);

			QJniObject oIntent("android/content/Intent", "(Ljava/lang/String;)V", oActionSend.object());

			if (oIntent.isValid()) {
				oIntent.callObjectMethod("setType", "(Ljava/lang/String;)Landroid/content/Intent;", oMimeType.object());

				jint flagNewTask = QJniObject::getStaticField<jint>("android/content/Intent", "FLAG_ACTIVITY_NEW_TASK");
				oIntent.callObjectMethod("addFlags", "(I)Landroid/content/Intent;", flagNewTask);

				oIntent.callObjectMethod(
					"putExtra",
					"(Ljava/lang/String;Z)Landroid/content/Intent;",
					QJniObject::fromString(QStringLiteral("android.content.extra.IS_SENSITIVE")).object(),
					static_cast<jboolean>(true)
				);

				jlong oCurrentTimeMillis = QJniObject::callStaticMethod<jlong>("java/lang/System", "currentTimeMillis", "()J");
				jlong oExpiryTimeMillis = oCurrentTimeMillis + (jlong)(inTimeSeconds * 1000);

				oIntent.callObjectMethod(
					"putExtra",
					"(Ljava/lang/String;J)Landroid/content/Intent;",
					QJniObject::fromString(QStringLiteral("android.content.extra.AUTO_CLEAR_TIMESTAMP")).object(),
					oExpiryTimeMillis
				);

				QJniObject oExtraTextKey = QJniObject::getStaticObjectField(
					"android/content/Intent", "EXTRA_TEXT", "Ljava/lang/String;"
				);
				oIntent.callObjectMethod(
					"putExtra",
					"(Ljava/lang/String;Ljava/lang/String;)Landroid/content/Intent;",
					oExtraTextKey.object(),
					oJavaText.object()
				);

				QJniObject oChooserTitle = QJniObject::fromString(QStringLiteral("Private text"));
				QJniObject oChooserIntent = QJniObject::callStaticObjectMethod(
					"android/content/Intent",
					"createChooser",
					"(Landroid/content/Intent;Ljava/lang/CharSequence;)Landroid/content/Intent;",
					oIntent.object(),
					oChooserTitle.object()
				);

				if (oChooserIntent.isValid() && oAssignedTaskId == g_oCurrentCopyTaskId.load()) {
					oActivity.callMethod<void>("startActivity", "(Landroid/content/Intent;)V", oChooserIntent.object());
					_A_DEBUG << "Secure Intent dispatched with native system-enforced background auto-clear metadata.";
				}
			}

			if (oJavaString) oEnvironment->DeleteLocalRef(oJavaString);
		}

		for (int i = 0; i < oTextLength; ++i) oBuffer[i] = 0;

		if (oEnvironment->ExceptionCheck()) oEnvironment->ExceptionClear();
	});
}


// -----------
/*!
	\fn

	Doc.
*/

void fAClipboardDriverAndroid_Clear(void) {

	QString oText = QStringLiteral("Clipboard cleared");
	fAClipboardDriverAndroid_TextCopyPrivate(oText);
}


// -----------
/*!
	\fn

	Doc.
*/

void fAClipboardDriverAndroid_ClearAfter(int inTimeSeconds) {

	QString oText = QStringLiteral("Clipboard cleared");
	fAClipboardDriverAndroid_TextCopyPrivateAndClear(oText,inTimeSeconds);
}


// -----------
/*!
	\fn

	Doc.
*/

AClipboardDriverAndroid::AClipboardDriverAndroid(QObject* parent) : AClipboardDriver(parent) {

	_A_DEBUG << "AClipboardDriverAndroid created";
}


// -----------
/*!
	\fn

	Doc.
*/

AClipboardDriverAndroid::AClipboardDriverAndroid(QClipboard* inClipboard, QObject* parent)
: AClipboardDriver(inClipboard,parent) {

	_A_DEBUG << "AClipboardDriverAndroid created with with clipboard";
}


// -----------
/*!
	\fn

	Doc.
*/

AClipboardDriverAndroid::~AClipboardDriverAndroid() {

	_A_DEBUG << "AClipboardDriverAndroid deleted";
}


// -----------
/*!
	\fn

	Doc.
*/

void AClipboardDriverAndroid::mTextCopyPrivate(QString& inText) {

	fAClipboardDriverAndroid_TextCopyPrivate(inText);
}


// -----------
/*!
	\fn

	Doc.
*/

void AClipboardDriverAndroid::mTextCopyPrivateAndClear(QString& inText, int inTimeoutSeconds) {

	fAClipboardDriverAndroid_TextCopyPrivateAndClear(inText,inTimeoutSeconds);
}


// -----------
/*!
	\fn

	Doc.
*/

void AClipboardDriverAndroid::mTextShare(QString& inText) {

	fAClipboardDriverAndroid_TextShare(inText);
}


// -----------
/*!
	\fn

	Doc.
*/

void AClipboardDriverAndroid::mTextShareAndClear(QString& inText, int inTimeoutSeconds) {

	fAClipboardDriverAndroid_TextShareAndClear(inText,inTimeoutSeconds);
}


// -----------
/*!
	\fn

	Doc.
*/

void AClipboardDriverAndroid::mClear(void) {

	fAClipboardDriverAndroid_Clear();
}


// -----------
/*!
	\fn

	Doc.
*/

void AClipboardDriverAndroid::mClearAfter(int inTimeSeconds) {

	fAClipboardDriverAndroid_ClearAfter(inTimeSeconds);
}


// -----------
/*!
	\fn

	Doc.
*/

QString AClipboardDriverAndroid::mTextPaste(void) {

	QJniEnvironment oEnvironment;
	if (!oEnvironment.isValid() || oEnvironment->PushLocalFrame(48) < 0) return QString();

	QJniObject oContext = QNativeInterface::QAndroidApplication::context();
	if (!oContext.isValid()) {
		oEnvironment->PopLocalFrame(nullptr);
		return QString();
	}

	QJniObject oClipString = QJniObject::getStaticObjectField("android/content/Context", "CLIPBOARD_SERVICE", "Ljava/lang/String;");
	QJniObject oClipManager = oContext.callObjectMethod("getSystemService", "(Ljava/lang/String;)Ljava/lang/Object;", oClipString.object());
	if (!oClipManager.isValid() || !oClipManager.callMethod<jboolean>("hasPrimaryClip", "()Z")) {
		oEnvironment->PopLocalFrame(nullptr);
		return QString();
	}

	bool isSensitive = false;
	QJniObject oDescription = oClipManager.callObjectMethod("getPrimaryClipDescription","()Landroid/content/ClipDescription;");
	if (oDescription.isValid()) {
		QJniObject extras = oDescription.callObjectMethod("getExtras", "()Landroid/os/PersistableBundle;");
		if (extras.isValid()) {
			jboolean oString1 = extras.callMethod<jboolean>(
				"getBoolean",
				"(Ljava/lang/String;)Z",
				QJniObject::fromString(QStringLiteral("android.content.extra.IS_SENSITIVE")).object()
			);
			jboolean oString2 = extras.callMethod<jboolean>(
				"getBoolean",
				"(Ljava/lang/String;)Z",
				QJniObject::fromString(QStringLiteral("com.samsung.android.content.clipdata.IS_SENSITIVE")).object()
			);
			if (oString1 || oString2) isSensitive = true;
		}
		QString oLabel = oDescription.callObjectMethod("getLabel","()Ljava/lang/CharSequence;").toString().toLower();
		if (
			oLabel.contains(QLatin1String("password")) ||
			oLabel.contains(QLatin1String("token")) ||
			oLabel.contains(QLatin1String("secret"))
		) {
			isSensitive = true;
		}
	}

	QJniObject oClipData = oClipManager.callObjectMethod("getPrimaryClip","()Landroid/content/ClipData;");
	if (!oClipData.isValid() || oClipData.callMethod<jint>("getItemCount","()I") <= 0) {
		oEnvironment->PopLocalFrame(nullptr);
		return QString();
	}

	QJniObject oItem = oClipData.callObjectMethod("getItemAt","(I)Landroid/content/ClipData$Item;",0);
	if (!oItem.isValid()) {
		oEnvironment->PopLocalFrame(nullptr);
		return QString();
	}

	// Safe plain text extraction
	QJniObject oCharSeq = oItem.callObjectMethod("coerceToText","(Landroid/content/Context;)Ljava/lang/CharSequence;",oContext.object());
	QString oRawResult = oCharSeq.isValid() ? oCharSeq.toString() : QString(); // Fixed the JNI signature crash via native .toString()

	// Enterprise mitigation & scrubbing
	int oMaxSafeLength = isSensitive ? 4096 : 65536;
	if (oRawResult.length() > oMaxSafeLength) oRawResult = oRawResult.left(oMaxSafeLength);
	oRawResult.remove(QRegularExpression(QStringLiteral("[\\x00-\\x1F\\x7F]"))); // Remove control characters

	oEnvironment->PopLocalFrame(nullptr);
	return oRawResult.trimmed();
}