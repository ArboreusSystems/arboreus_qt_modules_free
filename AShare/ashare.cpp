/* -------------------------------------------------------------------
 *  @doc
 *  @notice Template file tablemodel.h
 *
 *  @copyright Arboreus (http://arboreus.systems)
 *  @author Alexandr Kirilov (http://alexandr.kirilov.me)
 *  @created 30/11/2026 at 18:29:30
 * */// --------------------------------------------------------------

// Class header
#include <ashare.h>
#include <ashare_private.h>

// Namespace
using namespace ARB;


// -----------
/*!
	\fn

	Doc.
*/

AShare::AShare(QObject* parent) : QObject(parent) {

#if defined(Q_OS_IOS)
	pDriver = new AShareDriverIOS(this);
#elif defined(Q_OS_ANDROID)
	pDriver = new AShareDriverAndroid(this);
#elif defined(Q_OS_MACOS)
	pDriver = new AShareDriverMacOS(this);
#else
	pDriver = new AShareDriver(this);
#endif

	QObject::connect(
		this,&AShare::sgInit,
		pDriver,&AShareDriver::slInit
	);
	QObject::connect(
		pDriver,&AShareDriver::sgInitiated,
		this, &AShare::slInitiated
	);

	QObject::connect(
		pDriver,&AShareDriver::sgTextReceived,
		this,&AShare::sgTextReceived
	);
	QObject::connect(
		pDriver,&AShareDriver::sgFinished,
		this,&AShare::sgFinished
	);
	QObject::connect(
		pDriver,&AShareDriver::sgError,
		this,&AShare::sgError
	);

	_A_DEBUG << "AShare created";
}


// -----------
/*!
	\fn

	Doc.
*/

AShare::~AShare(void) {

#if DEBUG
	_A_DEBUG << "AShare deleted";
#endif
}


// -----------
/*!
	\fn

	Doc.
*/

AShare& AShare::mInstance(void) {

	static AShare* pInstance = nullptr;
	if (!pInstance) {
		QCoreApplication* oApp = QCoreApplication::instance();
		pInstance = new AShare(oApp);
		if (oApp) {
			QObject::connect(oApp, &QObject::destroyed, []() {
				pInstance = nullptr;
			});
		}
	}
	return *pInstance;
}


// -----------
/*!
	\fn

	Doc.
*/

void AShare::mInit(QObject* inConfig) {

	pConfig = qobject_cast<AShareConfig*>(inConfig);
	if (!pConfig) {
		emit this->sgError(
			_A_ENUM_SHARE_ERROR::InvalidConfig,
			QStringLiteral("Invalid AShareConfig object")
		);
		return;
	}

	mSetAllowedActivityTypes(pConfig->AShareConfig_AllowedActivityTypes());
	mSetPreviewTitle(pConfig->AShareConfig_PreviewTitle());
	mSetPrivacyScreenEnabled(pConfig->AShareConfig_PrivacyScreenEnabled());
	mSetMaxIncomingTextBytes(pConfig->AShareConfig_MaxIncomingTextBytes());

	emit this->sgInit();
}


// -----------
/*!
	\fn

	Doc.
*/

void AShare::slInitiated(void) {

	_A_DEBUG << "AShare initiated";

	emit this->sgInitiated();
}


// -----------
/*!
	\fn

	Doc.
*/

void AShare::mShareText(const QString& inText) {

	if (inText.isEmpty()) {
		emit this->sgError(
			_A_ENUM_SHARE_ERROR::EmptyText,
			QStringLiteral("Nothing to share")
		);
		return;
	}
	pDriver->mShareText(inText);
}


// -----------
/*!
	\fn

	Doc.
*/

void AShare::mShareTextSensitive(const QString& inText) {

	if (inText.isEmpty()) {
		emit this->sgError(
			_A_ENUM_SHARE_ERROR::EmptyText,
			QStringLiteral("Nothing to share")
		);
		return;
	}
	pDriver->mShareTextSensitive(inText, AShareOptions());
}


// -----------
/*!
	\fn

	Doc.
*/

void AShare::mShareTextSensitiveWithOptions(const QString& inText,const AShareOptions& inOptions) {

	if (inText.isEmpty()) {
		emit this->sgError(
			_A_ENUM_SHARE_ERROR::EmptyText,
			QStringLiteral("Nothing to share")
		);
		return;
	}
	pDriver->mShareTextSensitive(inText, inOptions);
}


// -----------
/*!
	\fn

	Doc.
*/

void AShare::mShareTextSensitiveUtf8(QByteArray& inText) {

	this->mShareTextSensitiveUtf8(inText,AShareOptions());
}


// -----------
/*!
	\fn

	Doc.
*/

void AShare::mShareTextSensitiveUtf8(QByteArray& inText,const AShareOptions& inOptions) {

	if (inText.isEmpty()) {
		emit this->sgError(
			_A_ENUM_SHARE_ERROR::EmptyText,
			QStringLiteral("Nothing to share")
		);
		return;
	}
	pDriver->mShareTextSensitiveUtf8(inText, inOptions);
}


// -----------
/*!
	\fn

	Doc.
*/

void AShare::mSetAllowedActivityTypes(const QStringList& inTypes) {

	pDriver->mSetAllowedActivityTypes(inTypes);
}


// -----------
/*!
	\fn

	Doc.
*/

void AShare::mSetPreviewTitle(const QString& inTitle) {

	pDriver->mSetPreviewTitle(inTitle);
}


// -----------
/*!
	\fn

	Doc.
*/

void AShare::mSetPrivacyScreenEnabled(bool inIsEnabled) {

	pDriver->mSetPrivacyScreenEnabled(inIsEnabled);
}


// -----------
/*!
	\fn

	Doc.
*/

void AShare::mSetMaxIncomingTextBytes(int inBytes) {

	pDriver->mSetMaxIncomingTextBytes(inBytes);
}
