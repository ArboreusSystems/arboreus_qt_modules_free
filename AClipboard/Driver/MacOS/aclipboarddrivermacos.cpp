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

	Copies a Swift owned UTF-16 buffer into QString and releases
	(zeroes and frees) the buffer, also when QString throws
	std::bad_alloc.
*/

static QString fAClipboardDriverMacOS_Take(uint16_t* inBuffer,intptr_t inLength) {

	if (!inBuffer) return QString();

	struct ABufferGuard {
		uint16_t* pBuffer;
		intptr_t pLength;
		~ABufferGuard(void) { fAClipboardDriverMacOS_Free(pBuffer,pLength); }
	} oGuard{inBuffer,inLength};

	return QString(reinterpret_cast<const QChar*>(inBuffer),static_cast<qsizetype>(inLength));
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

#ifdef QT_DEBUG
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

#ifdef QT_DEBUG
	_A_DEBUG << "AClipboardDriverMacOS clipboard cleared";
#endif
}


// -----------
/*!
	\fn

	Clears the pasteboard only if it still holds the sensitive text this
	driver copied.
*/

void AClipboardDriverMacOS::mClearSensitive(void) {

	fAClipboardDriverMacOS_ClearSensitive();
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

	const bool oResult = fAClipboardDriverMacOS_CopyTextSensitive(
		reinterpret_cast<const uint16_t*>(inText.utf16()),
		static_cast<intptr_t>(inText.size()),
		static_cast<intptr_t>(inExpireTime)
	);

	if (!oResult) {
		_A_WARNING << "AClipboardDriverMacOS can't write sensitive text";
		return;
	}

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
