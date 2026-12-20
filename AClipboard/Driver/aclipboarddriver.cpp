// ----------------------------------------------------------
/*!
	\class AClipboardDriver
	\title
	\brief Template file files/cppheader/file.h

	\list
	\li @notice Template file classes/file.h
	\li @copyright Arboreus (http://arboreus.systems)
	\li @author Alexandr Kirilov (http://alexandr.kirilov.me)
	\li @created 13/09/2026 at 08:10:29
	\endlist
*/
// ----------------------------------------------------------

// Class header
#include "aclipboarddriver.h"

// Namespace
using namespace ARB;


// -----------
/*!
	\fn

	Doc.
*/

AClipboardDriver::AClipboardDriver(QObject* parent)	: QObject(parent) {

	_A_DEBUG << "AClipboardDriver created";
}


// -----------
/*!
	\fn

	Doc.
*/

AClipboardDriver::~AClipboardDriver(void) {

#if DEBUG
	_A_DEBUG << "AClipboardDriver deleted";
#endif
}


// -----------
/*!
	\fn

	Doc.
*/

void AClipboardDriver::mClear(void) {

	QClipboard* oClipboard = QGuiApplication::clipboard();
	if (oClipboard) oClipboard->clear(QClipboard::Clipboard);
}


// -----------
/*!
	\fn

	Doc.
*/

void AClipboardDriver::mCopyText(const QString& inText) {

	QClipboard* oClipboard = QGuiApplication::clipboard();
	if (oClipboard) oClipboard->setText(inText,QClipboard::Clipboard);
}


// -----------
/*!
	\fn

	Doc.
*/

void AClipboardDriver::mCopyTextSensitive(const QString& inText,int inExpireTime) {

	Q_UNUSED(inExpireTime);

	_A_INFO << "AClipboardDriver no native sensitive copy on this platform, regular copy used, no expiry";
	mCopyText(inText);
}


// -----------
/*!
	\fn

	Doc.
*/

QString AClipboardDriver::mPastText(void) {

	QClipboard* oClipboard = QGuiApplication::clipboard();
	if (!oClipboard) return QString();

	return oClipboard->text(QClipboard::Clipboard);
}


// -----------
/*!
	\fn

	Doc.
*/

QString AClipboardDriver::mPastTextSensitive(void) {

	QString oOutput = mPastText();
	if (!oOutput.isEmpty()) mClear();

	return oOutput;
}
