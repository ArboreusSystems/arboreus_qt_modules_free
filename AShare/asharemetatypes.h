// ----------------------------------------------------------
/*!
	\headerfile AShareMetatypes
	\title
	\brief Template file wizard/classes/cpp/file.h

	\list
	\li @notice Template file classes/file.h
	\li @copyright Arboreus (http://arboreus.systems)
	\li @author Alexandr Kirilov (http://alexandr.kirilov.me)
	\li @created 24/12/2026 at 15:41:05
	\endlist
*/
// ----------------------------------------------------------
#ifndef ASHAREMETATYPES_H
#define ASHAREMETATYPES_H

// Precompiled includes
#include <ashare_pch.h>

// System includes

// Application includes
#include <aenumshareerror.h>

// Constants and definitions
#define _A_META_SHARE_ENUM_SHARE_ERROR \
	ARB::AEnumShareError::staticMetaObject,"AEnums",1,0,"AShareError",\
	QStringLiteral("Can't create AEnumShareError")

// Namesapces
namespace ARB {

// Class definitions
class AShareMetatypes : public QObject {

	Q_OBJECT

	public:

		explicit AShareMetatypes(QObject* parent = nullptr);
		virtual ~AShareMetatypes(void);
};

} // namespace ARB

#endif // ASHAREMETATYPES_H
