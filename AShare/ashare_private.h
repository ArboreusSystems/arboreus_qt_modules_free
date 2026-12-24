// ----------------------------------------------------------
/*!
	\headerfile ashare_private.h
	\title
	\brief Private umbrella header aggregating internal AShare driver headers

	\list
	\li @notice Internal header, not part of the public AShare API
	\li @copyright Arboreus (http://arboreus.systems)
	\li @author Alexandr Kirilov (http://alexandr.kirilov.me)
	\li @created 24/12/2026
	\endlist
*/
// ----------------------------------------------------------

#ifndef ASHARE_PRIVATE_H
#define ASHARE_PRIVATE_H

// Precompiled includes
#include <ashare_pch.h>

// Base driver
#include <asharedriver.h>

// IOS includes
#if defined(Q_OS_IOS)
#include <asharedriverios.h>
#endif

// Android includes
#if defined(Q_OS_ANDROID)
#include <asharedriverandroid.h>
#endif

// MacOS includes
#if defined(Q_OS_MACOS)
#include <asharedrivermacos.h>
#endif

#endif // ASHARE_PRIVATE_H
