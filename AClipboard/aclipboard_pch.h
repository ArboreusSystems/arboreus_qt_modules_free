/* -------------------------------------------------------------------
 *  @doc
 *  @notice Template file apch.h
 *
 *  @copyright Arboreus (http://arboreus.systems)
 *  @author Alexandr Kirilov (http://alexandr.kirilov.me)
 *  @created 28/06/2026 at 11:19:05
 * */// --------------------------------------------------------------

#ifndef ACLIPBOARD_H_PCH
#define ACLIPBOARD_H_PCH

#if defined __cplusplus

#pragma once

// System includes
#include <QCoreApplication>
#include <QObject>
#include <QString>
#include <QGuiApplication>
#include <QClipboard>
#include <QMimeData>
#include <QUuid>
#include <algorithm>
#include <cstdint>
#include <cstring>

// Android includes
#if defined(Q_OS_ANDROID)
#include <QJniObject>
#include <QJniEnvironment>
#include <QtCore/qcoreapplication_platform.h>
#endif

// Application includes

// Constants and defintions

// Namespace


#endif // defined __cplusplus

#endif // ACLIPBOARD_H_PCH
