/* -------------------------------------------------------------------
 *  @doc
 *  @notice Template file apch.h
 *
 *  @copyright Arboreus (http://arboreus.systems)
 *  @author Alexandr Kirilov (http://alexandr.kirilov.me)
 *  @created 21/09/2026 at 20:33:09
 * */// --------------------------------------------------------------

#ifndef APRIVATE_H_PCH
#define APRIVATE_H_PCH

#if defined __cplusplus

#pragma once

// System includes
#include <QObject>
#include <QByteArray>
#include <QByteArrayView>
#include <QMetaType>
#include <QString>
#include <QVariant>
#include <QtCore/qglobal.h>
#include <cstddef>
#include <string.h>
#include <limits>
#include <sys/mman.h>
#include <sys/resource.h>
#include <unistd.h>
#include <memory>
#include <algorithm>
#include <cstring>
#include <functional>
#include <utility>
#include <new>
#include <fcntl.h>
#include <pthread.h>
#include <cstdlib>
#include <cstdint>
#include <atomic>

#if !defined(__APPLE__) && !defined(__ANDROID__)
# include <sys/random.h>
#endif

// OpenSSL includes
#include <openssl/crypto.h>

// Apple includes
#if defined(__APPLE__)
#include <TargetConditionals.h>
#include <sys/sysctl.h>
#if TARGET_OS_OSX && !(defined(TARGET_OS_MACCATALYST) && TARGET_OS_MACCATALYST)
#define ARB_PRIVATE_BUFFER_MACOS 1
#include <sys/ptrace.h>
#endif
#endif

// #if defined(Q_OS_IOS) || defined(Q_OS_MACOS)
// # include <dlfcn.h>
// # include <sys/sysctl.h>
// #endif

//Android includes
#ifdef Q_OS_ANDROID
#include <QtCore/private/qandroidextras_p.h>
#include <QJniObject>
# include <sys/prctl.h>
#endif

// Application includes

// Constants and defintions

// Namespace

#endif // defined __cplusplus

#endif // APRIVATE_H_PCH
