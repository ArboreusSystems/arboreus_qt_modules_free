// ----------------------------------------------------------
/*!
	\class AClipboardDriverMacOS
	\title
	\brief Template file files/cppheader/file.h

	\list
	\li @notice Template file classes/file.h
	\li @copyright Arboreus (http://arboreus.systems)
	\li @author Alexandr Kirilov (http://alexandr.kirilov.me)
	\li @created 13/09/2026 at 09:16:31
	\endlist
*/
// ----------------------------------------------------------

// Class header
#include "aclipboarddrivermacos.h"

// Namespace
using namespace ARB;


// -----------
/*!
	\fn

	Doc.
*/

static QString fAClipboardDriverMacOS_Take(uint16_t* inBuffer,intptr_t inLength) {

	if (!inBuffer) return QString();

	QString oOutput(reinterpret_cast<const QChar*>(inBuffer),static_cast<qsizetype>(inLength));
	fAClipboardDriverMacOS_Free(inBuffer,inLength);

	return oOutput;
}


// -----------
/*!
	\fn

	Doc.
*/

AClipboardDriverMacOS::AClipboardDriverMacOS(QObject* parent) : AClipboardDriver(parent) {

	pSignature = QStringLiteral("macos");

	fAClipboardDriverMacOS_Register();

	_A_DEBUG << "AClipboardDriverMacOS created";
}


// -----------
/*!
	\fn

	Doc.
*/

AClipboardDriverMacOS::~AClipboardDriverMacOS(void) {

#if DEBUG
	_A_DEBUG << "AClipboardDriverMacOS deleted";
#endif
}


// -----------
/*!
	\fn

	Doc.
*/

void AClipboardDriverMacOS::mClear(void) {

	fAClipboardDriverMacOS_Clear();

#if DEBUG
	_A_DEBUG << "AClipboardDriverMacOS clipboard cleared";
#endif
}


// -----------
/*!
	\fn

	Doc.
*/

void AClipboardDriverMacOS::mCopyText(const QString& inText) {

	fAClipboardDriverMacOS_CopyText(
		reinterpret_cast<const uint16_t*>(inText.utf16()),
		static_cast<intptr_t>(inText.size())
	);
}


// -----------
/*!
	\fn

	Doc.
*/

void AClipboardDriverMacOS::mCopyTextSensitive(const QString& inText,int inExpireTime) {

	fAClipboardDriverMacOS_CopyTextSensitive(
		reinterpret_cast<const uint16_t*>(inText.utf16()),
		static_cast<intptr_t>(inText.size()),
		static_cast<intptr_t>(inExpireTime)
	);

	_A_DEBUG << "AClipboardDriverMacOS sensitive text copied";
}


// -----------
/*!
	\fn

	Doc.
*/

QString AClipboardDriverMacOS::mPastText(void) {

	intptr_t oLength = 0;
	uint16_t* oBuffer = fAClipboardDriverMacOS_PastText(&oLength);

	return fAClipboardDriverMacOS_Take(oBuffer,oLength);
}


// -----------
/*!
	\fn

	Doc.
*/

QString AClipboardDriverMacOS::mPastTextSensitive(void) {

	intptr_t oLength = 0;
	uint16_t* oBuffer = fAClipboardDriverMacOS_PastTextSensitive(&oLength);

	return fAClipboardDriverMacOS_Take(oBuffer,oLength);
}
