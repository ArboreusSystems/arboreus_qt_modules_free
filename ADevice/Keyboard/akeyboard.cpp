// ----------------------------------------------------------
/*!
	\class AKeyboard
	\title
	\brief Template file files/cppheader/file.h

	\list
	\li @notice Template file classes/file.h
	\li @copyright Arboreus (http://arboreus.systems)
	\li @author Alexandr Kirilov (http://alexandr.kirilov.me)
	\li @created 09/07/2026 at 20:41:40
	\endlist
*/
// ----------------------------------------------------------

// Class header
#include "akeyboard.h"

// Application includes
#include <adevicedriver.h>

// Namespace
using namespace ARB;


// -----------
/*!
	\fn

	Doc.
*/

AKeyboard::AKeyboard(ADeviceDriver* inDriver,QObject* parent) : QObject(parent) {

	pDriver = inDriver;

	_A_DEBUG << "AKeyboard created";
}


// -----------
/*!
	\fn

	Doc.
*/

AKeyboard::~AKeyboard(void) {

	_A_DEBUG << "AKeyboard deleted";
}


// -----------
/*!
	\fn

	Doc.
*/

double AKeyboard::mHeight(void) {

	return pDriver->mKeyboardHeight();
}
