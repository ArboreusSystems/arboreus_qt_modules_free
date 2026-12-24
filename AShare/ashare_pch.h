/* -------------------------------------------------------------------
 *  @doc
 *  @notice Template file apch.h
 *
 *  @copyright Arboreus (http://arboreus.systems)
 *  @author Alexandr Kirilov (http://alexandr.kirilov.me)
 *  @created 30/11/2026 at 18:29:30
 * */// --------------------------------------------------------------

#ifndef ASHARE_PCH_H
#define ASHARE_PCH_H

#if defined __cplusplus

#pragma once

// Apple SDK: declare memset_s in <string.h> even when PCH is enabled
#if defined(__APPLE__)
#ifndef __STDC_WANT_LIB_EXT1__
#define __STDC_WANT_LIB_EXT1__ 1
#endif
#include <string.h>
#endif

// System includes
#include <cstddef>
#include <limits>

#include <QByteArray>
#include <QCoreApplication>
#include <QObject>
#include <QString>
#include <QStringList>

// Android includes
#if defined(Q_OS_ANDROID)
#include <QJniEnvironment>
#include <QJniObject>
#include <QMutex>
#include <QMutexLocker>
#endif

// Application includes

// Constants and defintions

// Namespace


#endif // defined __cplusplus

#endif // ASHARE_PCH_H
