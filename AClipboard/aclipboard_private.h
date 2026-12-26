// ----------------------------------------------------------
/*!
    \headerfile %{CN}
    \title
    \brief Template file files/cppheader/file.h

    \list
    \li @notice Template file classes/file.h
    \li @copyright Arboreus (http://arboreus.systems)
    \li @author Alexandr Kirilov (http://alexandr.kirilov.me)
    \li @created 26/12/2026 at 11:08:42
    \endlist
*/
// ----------------------------------------------------------

#ifndef ACLIPBOARD_PRIVATE_H
#define ACLIPBOARD_PRIVATE_H

// Precompiled includes

// System includes

// Application includes
#include <aclipboarddriver.h>

#if defined(Q_OS_IOS)
#include <aclipboarddriverios.h>
#elif defined(Q_OS_ANDROID)
#include <aclipboarddriverandroid.h>
#elif defined(Q_OS_MACOS)
#include <aclipboarddrivermacos.h>
#endif

// Constants and defintions

#endif // ACLIPBOARD_PRIVATE_H
