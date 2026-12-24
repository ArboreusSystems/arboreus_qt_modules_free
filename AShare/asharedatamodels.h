// ----------------------------------------------------------
/*!
	\headerfile AShareTypes
	\title
	\brief Shared types, error codes and per-share options for AShare

	\list
	\li @notice Template file classes/file.h
	\li @copyright Arboreus (http://arboreus.systems)
	\li @author Alexandr Kirilov (http://alexandr.kirilov.me)
	\li @created 24/12/2026
	\endlist
*/
// ----------------------------------------------------------

#ifndef ASHAREDATAMODELS_H
#define ASHAREDATAMODELS_H

// Precompiled includes
#include <ashare_pch.h>

// Namespace
namespace ARB {

struct AShareOptions {

	QStringList pAllowedActivityTypes;
	QString pPreviewTitle;
	bool pHasAllowedActivityTypes = false;
	bool pHasPreviewTitle = false;

	void mSetAllowedActivityTypes(const QStringList& inTypes) {

		pAllowedActivityTypes = inTypes;
		pHasAllowedActivityTypes = true;
	}

	void mSetPreviewTitle(const QString& inTitle) {

		pPreviewTitle = inTitle;
		pHasPreviewTitle = true;
	}
};

} // namespace ARB

#endif // ASHAREDATAMODELS_H
