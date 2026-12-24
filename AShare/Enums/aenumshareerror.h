// ----------------------------------------------------------
/*!
    \headerfile %{CN}
    \title
    \brief Template file files/cppheader/file.h

    \list
    \li @notice Template file classes/file.h
    \li @copyright Arboreus (http://arboreus.systems)
    \li @author Alexandr Kirilov (http://alexandr.kirilov.me)
    \li @created 24/12/2026 at 15:34:17
    \endlist
*/
// ----------------------------------------------------------

#ifndef AENUMSHAREERROR_H
#define AENUMSHAREERROR_H

// Precompiled includes
#include <ashare_pch.h>

// System includes

// Application includes

// Constants and defintions

// Enums definitions
#define _A_ENUM_SHARE_ERROR ARB::AEnumShareError::AShareError


// Namespace
namespace ARB {

class AEnumShareError: public QObject {

	Q_OBJECT

	public:

		enum class AShareError: int {

			None = 0,
			NotSupported = 1,
			InvalidConfig = 2,
			EmptyText = 3,
			AlreadyInProgress = 4,
			NoAllowedTargets = 5,
			NoMatchingTarget = 6,
			TargetUnavailable = 7,
			NoPresenter = 8,
			MissingEntitlement = 9,
			JavaClassesMissing = 10,
			OutOfMemory = 11,
			SystemError = 12
		};
		Q_ENUM(AShareError)
};

} // namespace ARB

#endif // AENUMSHAREERROR_H
