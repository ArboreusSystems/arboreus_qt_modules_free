// ----------------------------------------------------------
/*!
	\headerfile %{CN}
	\title
	\brief Template file files/cppheader/file.h

	\list
	\li @notice Template file classes/file.h
	\li @copyright Arboreus (http://arboreus.systems)
	\li @author Alexandr Kirilov (http://alexandr.kirilov.me)
	\li @created 01/01/2026 at 16:29:50
	\endlist
*/
// ----------------------------------------------------------

#ifndef AOUTPUTQVARIANT_H
#define AOUTPUTQVARIANT_H

// Precompiled includes
#include <atemplates_pch.h>

// System includes

// Application includes
#include <auniversaldefinitions.h>

// Constants and defintions

// Namespace
namespace ARB {

class AOutputQVariant {

	public:

		_A_ENUM_STATUS pStatus = _A_ENUM_STATUS::Undefined;
		int pCode = 0;
		QVariant pValue = QVariant::fromValue(0);

		AOutputQVariant(const AOutputQVariant&) = delete;
		AOutputQVariant& operator=(const AOutputQVariant&) = delete;


		// -----------
		/*!
			\fn

			Doc.
		*/

		AOutputQVariant(AOutputQVariant&& inOutput) noexcept :
			pStatus(inOutput.pStatus),
			pCode(inOutput.pCode),
			pValue(std::move(inOutput.pValue)) {

			inOutput.pStatus = _A_ENUM_STATUS::Undefined;
			inOutput.pCode = 0;
			inOutput.pValue = QVariant();
		}


		// -----------
		/*!
			\fn

			Doc.
		*/

		AOutputQVariant& operator=(AOutputQVariant&& inOutput) noexcept {

			if (this != &inOutput) {

				mClear();
				pStatus = inOutput.pStatus;
				pCode = inOutput.pCode;
				pValue = std::move(inOutput.pValue);

				inOutput.pStatus = _A_ENUM_STATUS::Undefined;
				inOutput.pCode = 0;
				inOutput.pValue = QVariant();
			}

			return *this;
		}


		// -----------
		/*!
			\fn

			Doc.
		*/

		explicit AOutputQVariant(void) = default;


		// -----------
		/*!
			\fn

			Doc.
		*/

		virtual ~AOutputQVariant(void) {

			mClear();
		}


		// -----------
		/*!
			\fn

			Doc.
		*/

		QVariantMap mToVariantMap(void) {

			QVariant oDetachedValue = pValue;
			if (oDetachedValue.canConvert<QString>()) {
				QString oStr = oDetachedValue.toString();
				oStr.detach();
				oDetachedValue = QVariant::fromValue(oStr);
			} else if (oDetachedValue.canConvert<QByteArray>()) {
				QByteArray oBytes = oDetachedValue.toByteArray();
				oBytes.detach();
				oDetachedValue = QVariant::fromValue(oBytes);
			} else if (oDetachedValue.canConvert<QVariantMap>()) {
				QVariantMap oMap = oDetachedValue.toMap();
				oMap.detach();
				oDetachedValue = QVariant::fromValue(oMap);
			} else if (oDetachedValue.canConvert<QVariantList>()) {
				QVariantList oList = oDetachedValue.toList();
				oList.detach();
				oDetachedValue = QVariant::fromValue(oList);
			}

			QVariantMap oResult = {};
			oResult.insert(QLatin1StringView("pStatus"),QVariant::fromValue(pStatus));
			oResult.insert(QLatin1StringView("pCode"),QVariant::fromValue(pCode));
			oResult.insert(QLatin1StringView("pValue"),oDetachedValue);

			return oResult;
		}


		// -----------
		/*!
			\fn

			Doc.
		*/

		QVariantList mToVariantList(void) {

			QVariant oDetachedValue = pValue;

			if (oDetachedValue.canConvert<QString>()) {
				QString oStr = oDetachedValue.toString();
				oStr.detach();
				oDetachedValue = QVariant::fromValue(oStr);
			} else if (oDetachedValue.canConvert<QByteArray>()) {
				QByteArray oBytes = oDetachedValue.toByteArray();
				oBytes.detach();
				oDetachedValue = QVariant::fromValue(oBytes);
			} else if (oDetachedValue.canConvert<QVariantMap>()) {
				QVariantMap oMap = oDetachedValue.toMap();
				oMap.detach();
				oDetachedValue = QVariant::fromValue(oMap);
			} else if (oDetachedValue.canConvert<QVariantList>()) {
				QVariantList oList = oDetachedValue.toList();
				oList.detach();
				oDetachedValue = QVariant::fromValue(oList);
			}

			QVariantList oResult = {};
			oResult.insert(0,QVariant::fromValue(pStatus));
			oResult.insert(1,QVariant::fromValue(pCode));
			oResult.insert(2,oDetachedValue);

			return oResult;
		}

	private:

		void mClear(void) {

			if (!pValue.isValid() || pValue.isNull()) return;

			const int oUserType = pValue.userType();
			if (oUserType == QMetaType::QString) {

				QString oString = std::move(pValue).toString();
				pValue = QVariant();

				if (!oString.isEmpty()) {
					volatile ushort* pRaw = reinterpret_cast<volatile ushort*>(oString.data());
					for (qsizetype i = 0; i < oString.length(); ++i) {
						pRaw[i] = 0;
					}
					oString.clear();
					oString.squeeze();
				}

			} else if (oUserType == QMetaType::QByteArray) {

				QByteArray oBytes = std::move(pValue).toByteArray();
				pValue = QVariant();

				if (!oBytes.isEmpty()) {
					volatile char* pVolatileBytes = oBytes.data();
					for (qsizetype i = 0; i < oBytes.size(); ++i) {
						pVolatileBytes[i] = 0;
					}
					oBytes.clear();
					oBytes.squeeze();
				}

			} else if (oUserType == QMetaType::QVariantMap) {

				QVariantMap oMap = std::move(pValue).toMap();
				pValue = QVariant();
				oMap.clear();

			} else if (oUserType == QMetaType::QVariantList) {

				QVariantList oList = std::move(pValue).toList();
				pValue = QVariant();
				oList.clear();
			}

			pValue.clear();
			pValue = QVariant();
		}
};

} // namespace ARB

Q_DECLARE_METATYPE(ARB::AOutputQVariant)

#endif // AOUTPUTQVARIANT_H
