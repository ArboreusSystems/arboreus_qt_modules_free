// ----------------------------------------------------------
/*!
    \headerfile %{CN}
    \title
    \brief Template file files/cppheader/file.h

    \list
    \li @notice Template file classes/file.h
    \li @copyright Arboreus (http://arboreus.systems)
    \li @author Alexandr Kirilov (http://alexandr.kirilov.me)
    \li @created 20/12/2026 at 18:48:53
    \endlist
*/
// ----------------------------------------------------------

#ifndef ACLIPBOARDCONFIG_H
#define ACLIPBOARDCONFIG_H

// Precompiled includes
#include <aclipboard_pch.h>

// System includes

// Application includes

// Constants and defintions

// Namespace
namespace ARB {

// Interface
class AClipboardConfig {

	public:

		virtual ~AClipboardConfig(void) = default;

		virtual int AClipboardConfig_DefaultExpireTime(void) = 0;
};

} // namespace ARB

Q_DECLARE_INTERFACE(ARB::AClipboardConfig,"ARB::AClipboardConfig/1.0")

#endif // ACLIPBOARDCONFIG_H
