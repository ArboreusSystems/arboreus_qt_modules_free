// ----------------------------------------------------------
/*!
	\headerfile %{CN}
	\title
	\brief Template file files/cppheader/file.h

	\list
	\li @notice Template file classes/file.h
	\li @copyright Arboreus (http://arboreus.systems)
	\li @author Alexandr Kirilov (http://alexandr.kirilov.me)
	\li @created 29/11/2026 at 16:09:10
	\endlist
*/
// ----------------------------------------------------------

#ifndef AENUMSTRANSLATORMODE_H
#define AENUMSTRANSLATORMODE_H

// Precompiled includes
#include <aapplication_pch.h>

// System includes

// Application includes

// Constants and defintions

// Enums definitions
#define _A_ENUM_TRANSLATOR_MODE ARB::AEnumTranslatorMode::ATranslatorMode


// Namespace
namespace ARB {

class AEnumTranslatorMode: public QObject {

	Q_OBJECT

	public:

		enum class ATranslatorMode: int {

			Error = -1,
			Undefined = 0,
			UseConfigLanguage = 1,
			UseSystemLanguage = 2
		};
		Q_ENUM(ATranslatorMode)
};

} // namespace ARB

#endif // AENUMSTRANSLATORMODE_H
