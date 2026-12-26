// ----------------------------------------------------------
/*!
	\headerfile %{CN}
	\title
	\brief Template file files/cppheader/file.h

	\list
	\li @notice Template file classes/file.h
	\li @copyright Arboreus (http://arboreus.systems)
	\li @author Alexandr Kirilov (http://alexandr.kirilov.me)
	\li @created 26/12/2026
	\endlist
*/
// ----------------------------------------------------------

#ifndef ADEVICE_PRIVATE_H
#define ADEVICE_PRIVATE_H

// Precompiled includes

// System includes

// Application includes
#include <adevicedriver.h>

#if defined(Q_OS_IOS)
#include <adevicedriverios.h>
#elif defined(Q_OS_ANDROID)
#include <adevicedriverandroid.h>
#elif defined(Q_OS_MACOS)
#include <adevicedrivermacos.h>
#endif

// Constants and defintions

#endif // ADEVICE_PRIVATE_H
