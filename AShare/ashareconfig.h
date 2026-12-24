// ----------------------------------------------------------
/*!
    \headerfile %{CN}
    \title
    \brief Template file files/cppheader/file.h

    \list
    \li @notice Template file classes/file.h
    \li @copyright Arboreus (http://arboreus.systems)
    \li @author Alexandr Kirilov (http://alexandr.kirilov.me)
    \li @created 24/12/2026 at 14:01:47
    \endlist
*/
// ----------------------------------------------------------

#ifndef ASHARECONFIG_H
#define ASHARECONFIG_H

// Precompiled includes
#include <ashare_pch.h>

// System includes

// Application includes

// Constants and defintions

// Namespace
namespace ARB {

// Interface
class AShareConfig {

	public:

		virtual ~AShareConfig(void) = default;

		virtual const QStringList& AShareConfig_AllowedActivityTypes(void) = 0;
		virtual QString AShareConfig_PreviewTitle(void) = 0;
		virtual bool AShareConfig_PrivacyScreenEnabled(void) = 0;
		virtual int AShareConfig_MaxIncomingTextBytes(void) = 0;
};

} // namespace ARB

Q_DECLARE_INTERFACE(ARB::AShareConfig,"ARB::AShareConfig/1.0")

#endif // ASHARECONFIG_H
