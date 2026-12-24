// ----------------------------------------------------------
/*!
	\class AShareDriverMacOS
	\title
	\brief Template file files/cppheader/file.h

	\list
	\li @notice Template file classes/file.h
	\li @copyright Arboreus (http://arboreus.systems)
	\li @author Alexandr Kirilov (http://alexandr.kirilov.me)
	\li @created 22/12/2026 at 20:59:20
	\endlist
*/
// ----------------------------------------------------------

// Before any include: <string.h> declares memset_s only with it
#ifndef __STDC_WANT_LIB_EXT1__
#define __STDC_WANT_LIB_EXT1__ 1
#endif
#include <string.h>

// Class header
#include "asharedrivermacos.h"

// Namespace
using namespace ARB;

// Implemented in asharemacos.swift
extern "C" {

	bool AShareMacOS_ShareText(const char* inText,ptrdiff_t inLength);
	bool AShareMacOS_ShareTextSensitive(const char* inText,ptrdiff_t inLength);
}


// -----------
/*!
	\fn

	Doc.
*/

AShareDriverMacOS::AShareDriverMacOS(QObject* parent) : AShareDriver(parent) {

	_A_DEBUG << "AShareDriverMacOS created";
}


// -----------
/*!
	\fn

	Doc.
*/

AShareDriverMacOS::~AShareDriverMacOS(void) {

	_A_DEBUG << "AShareDriverMacOS deleted";
}


// -----------
/*!
	\fn

	Doc.
*/

void AShareDriverMacOS::mShareText(const QString& inText) {

	const QByteArray oText = inText.toUtf8();
	if (!AShareMacOS_ShareText(oText.constData(),oText.size())) {
		emit this->sgError(
			_A_ENUM_SHARE_ERROR::NotSupported,
			QStringLiteral("Sharing is not supported on macOS")
		);
	}
}


// -----------
/*!
	\fn

	Shares sensitive text and wipes the buffer of the caller.
*/

void AShareDriverMacOS::mShareTextSensitiveUtf8(QByteArray& inText, const AShareOptions& inOptions) {

	Q_UNUSED(inOptions);

	char* const oBytes = inText.data();
	const qsizetype oSize = inText.size();

	const bool oIsShared = AShareMacOS_ShareTextSensitive(oBytes,oSize);

	memset_s(oBytes,oSize,0,oSize);

	if (!oIsShared) {
		emit this->sgError(
			_A_ENUM_SHARE_ERROR::NotSupported,
			QStringLiteral("Sharing is not supported on macOS")
		);
	}
}
