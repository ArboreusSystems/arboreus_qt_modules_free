// ----------------------------------------------------------
/*!
	\class AClipboardDriverIOS
	\title
	\brief Template file files/cppheader/file.h

	\list
	\li @notice Template file classes/file.h
	\li @copyright Arboreus (http://arboreus.systems)
	\li @author Alexandr Kirilov (http://alexandr.kirilov.me)
	\li @created 13/09/2026 at 08:12:03
	\endlist
*/
// ----------------------------------------------------------

// Class header
#include "aclipboarddriverios.h"

// Namespace
using namespace ARB;


// -----------
/*!
	\fn

	Copies a Swift owned UTF-16 buffer into QString and releases
	(zeroes and frees) the buffer.
*/

static QString fAClipboardDriverIOS_Take(uint16_t* inBuffer,intptr_t inLength) {

	if (!inBuffer) return QString();

	QString oOutput(reinterpret_cast<const QChar*>(inBuffer),static_cast<qsizetype>(inLength));
	fAClipboardDriverIOS_Free(inBuffer,inLength);

	return oOutput;
}


// -----------
/*!
	\fn

	Doc.
*/

AClipboardDriverIOS::AClipboardDriverIOS(QObject* parent) : AClipboardDriver(parent) {

	pSignature = QStringLiteral("ios");

	// Destruction hook (Swift side): the pasteboard is cleared at once
	// when the application terminates, whatever expiration is pending
	fAClipboardDriverIOS_Register();

	_A_DEBUG << "AClipboardDriverIOS created";
}


// -----------
/*!
	\fn

	Doc.
*/

AClipboardDriverIOS::~AClipboardDriverIOS(void) {

	_A_DEBUG << "AClipboardDriverIOS deleted";
}


// -----------
/*!
	\fn

	Removes every pasteboard item at once, a sensitive item with a
	pending expiration date included.
*/

void AClipboardDriverIOS::mClear(void) {

	fAClipboardDriverIOS_Clear();

	_A_DEBUG << "AClipboardDriverIOS clipboard cleared";
}


// -----------
/*!
	\fn

	Doc.
*/

void AClipboardDriverIOS::mCopyText(const QString& inText) {

	fAClipboardDriverIOS_CopyText(
		reinterpret_cast<const uint16_t*>(inText.utf16()),
		static_cast<intptr_t>(inText.size())
	);
}


// -----------
/*!
	\fn

	Doc.
*/

void AClipboardDriverIOS::mCopyTextSensitive(const QString& inText,int inExpireTime) {

	fAClipboardDriverIOS_CopyTextSensitive(
		reinterpret_cast<const uint16_t*>(inText.utf16()),
		static_cast<intptr_t>(inText.size()),
		static_cast<intptr_t>(inExpireTime)
	);

	_A_DEBUG << "AClipboardDriverIOS sensitive text copied";
}


// -----------
/*!
	\fn

	Doc.
*/

QString AClipboardDriverIOS::mPastText(void) {

	intptr_t oLength = 0;
	uint16_t* oBuffer = fAClipboardDriverIOS_PastText(&oLength);

	return fAClipboardDriverIOS_Take(oBuffer,oLength);
}


// -----------
/*!
	\fn

	Doc.
*/

QString AClipboardDriverIOS::mPastTextSensitive(void) {

	intptr_t oLength = 0;
	uint16_t* oBuffer = fAClipboardDriverIOS_PastTextSensitive(&oLength);

	return fAClipboardDriverIOS_Take(oBuffer,oLength);
}
