// ----------------------------------------------------------
/*!
	\class AShareDriver
	\title
	\brief Template file files/cppheader/file.h

	\list
	\li @notice Template file classes/file.h
	\li @copyright Arboreus (http://arboreus.systems)
	\li @author Alexandr Kirilov (http://alexandr.kirilov.me)
	\li @created 22/12/2026 at 20:48:45
	\endlist
*/
// ----------------------------------------------------------

// Class header
#include "asharedriver.h"

// Namespace
using namespace ARB;


// -----------
/*!
	\fn

	Doc.
*/

AShareDriver::AShareDriver(QObject* parent) : QObject(parent) {

	_A_DEBUG << "AShareDriver created";
}


// -----------
/*!
	\fn

	Doc.
*/

AShareDriver::~AShareDriver(void) {

	_A_DEBUG << "AShareDriver deleted";
}


// -----------
/*!
	\fn

	Doc.
*/

void AShareDriver::slInit(void) {

	_A_DEBUG << "AShareDriver initiated";

	emit this->sgInitiated();
}


// -----------
/*!
	\fn

	Doc.
*/

void AShareDriver::mShareText(const QString& inText) {

	Q_UNUSED(inText);

	emit this->sgError(
		_A_ENUM_SHARE_ERROR::NotSupported,
		QStringLiteral("Sharing is not supported on this platform")
	);
}


// -----------
/*!
	\fn

	Doc.
*/

void AShareDriver::mShareTextSensitive(const QString& inText,const AShareOptions& inOptions) {

	QByteArray oText = inText.toUtf8();
	this->mShareTextSensitiveUtf8(oText,inOptions);
}


// -----------
/*!
	\fn

	Doc.
*/

void AShareDriver::mShareTextSensitiveUtf8(QByteArray& inText,const AShareOptions& inOptions) {

	Q_UNUSED(inOptions);

	mWipe(inText);

	emit this->sgError(
		_A_ENUM_SHARE_ERROR::NotSupported,
		QStringLiteral("Sharing is not supported on this platform")
	);
}


// -----------
/*!
	\fn

	Doc.
*/

void AShareDriver::mWipe(QByteArray& inText) {

	volatile char* const oBytes = inText.data();
	const qsizetype oSize = inText.size();
	for (qsizetype i = 0; i < oSize; ++i) {
		oBytes[i] = '\0';
	}
}


// -----------
/*!
	\fn

	Doc.
*/

void AShareDriver::mSetAllowedActivityTypes(const QStringList& inTypes) {

	pAllowedActivityTypes = inTypes;
}


// -----------
/*!
	\fn

	Doc.
*/

void AShareDriver::mSetPreviewTitle(const QString& inTitle) {

	pPreviewTitle = inTitle;
}


// -----------
/*!
	\fn

	Doc.
*/

void AShareDriver::mSetPrivacyScreenEnabled(bool inIsEnabled) {

	Q_UNUSED(inIsEnabled);
}


// -----------
/*!
	\fn

	Doc.
*/

void AShareDriver::mSetMaxIncomingTextBytes(int inBytes) {

	if (inBytes > 0) pMaxIncomingTextBytes = inBytes;
}


// -----------
/*!
	\fn

	Doc.
*/

const QStringList& AShareDriver::mEffectiveAllowedActivityTypes(const AShareOptions& inOptions) const {

	return inOptions.pHasAllowedActivityTypes ? inOptions.pAllowedActivityTypes : pAllowedActivityTypes;
}


// -----------
/*!
	\fn

	Doc.
*/

const QString& AShareDriver::mEffectivePreviewTitle(const AShareOptions& inOptions) const {

	return inOptions.pHasPreviewTitle ? inOptions.pPreviewTitle : pPreviewTitle;
}
