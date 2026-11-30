// ----------------------------------------------------------
/*!
	\headerfile AApplicationMetatypes
	\title
	\brief Template file wizard/classes/cpp/file.h

	\list
	\li @notice Template file classes/file.h
	\li @copyright Arboreus (http://arboreus.systems)
	\li @author Alexandr Kirilov (http://alexandr.kirilov.me)
	\li @created 29/11/2026 at 16:16:11
	\endlist
*/
// ----------------------------------------------------------

#ifndef AAPPLICATIONMETATYPES_H
#define AAPPLICATIONMETATYPES_H

// Precompiled includes
#include <aapplication_pch.h>

// System includes

// Application includes
#include <aenumstranslatormode.h>

// Constants and definitions
#define _A_META_APPLICATION_ENUM_TRANSLATOR_MODE \
	AEnumTranslatorMode::staticMetaObject,"AEnums",1,0,"ATranslatorMode",\
	QStringLiteral("Can't create AEnumTranslatorMode")

// Namesapces
namespace ARB {

// Class definitions
class AApplicationMetatypes : public QObject {

	Q_OBJECT

	public:

		explicit AApplicationMetatypes(QObject* parent = nullptr);
		virtual ~AApplicationMetatypes(void);
};

} // namespace ARB

#endif // AAPPLICATIONMETATYPES_H
