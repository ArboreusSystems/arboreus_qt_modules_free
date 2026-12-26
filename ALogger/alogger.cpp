/* -------------------------------------------------------------------
 *  @doc
 *  @notice Template file tablemodel.h
 *
 *  @copyright Arboreus (http://arboreus.systems)
 *  @author Alexandr Kirilov (http://alexandr.kirilov.me)
 *  @created 23/09/2025 at 08:13:13
 * */// --------------------------------------------------------------

// Class header
#include <alogger.h>

// Namespace
using namespace ARB;

// Global variables
ALogger* gLogger = nullptr;
bool gLoggerInitiated = false;
bool gLoggerStopping = false;
QList<ALoggerMessageModel> gLoggerMessageCache = {};
QMutex gLoggerMutex;


// -----------
/*!
	\fn

	Doc.
*/


ALogger::ALogger(QObject* parent) : AThreadTemplate<ALoggerService>(new ALoggerService,parent) {

	QObject::connect(
		this,&ALogger::sgInit,
		this->mService(),&ALoggerService::slInit,
		Qt::QueuedConnection
	);
	QObject::connect(
		this->mService(),&ALoggerService::sgInitiated,
		this,&ALogger::slInitiated,
		Qt::QueuedConnection
	);
	QObject::connect(
		this,&ALogger::sgWriteToLog,
		this->mService(),&ALoggerService::slWriteToLog
	);

	_A_DEBUG << "ALogger created";
}


// -----------
/*!
	\fn

	Doc.
*/

ALogger::~ALogger(void) {

#if DEBUG
	_A_DEBUG << "ALogger deleted";
#endif
}


// -----------
/*!
	\fn

	Doc.
*/

ALogger& ALogger::mInstance(void) {

	static ALogger* oInstance = []() {
		gLogger = new ALogger;
		qAddPostRoutine(
			[]() {
				delete gLogger;
			}
		);
		return gLogger;
	}();
	return *oInstance;
}


// -----------
/*!
	\fn

	Doc.
*/

void ALogger::mInit(ALoggerProperties* inProperties) {

	if (inProperties->Agent) {
		inProperties->Agent->moveToThread(this);
	}

	emit sgInit(inProperties);
}


// -----------
/*!
	\fn

	Doc.
*/

void ALogger::mMessageHandler(QtMsgType inType, const QMessageLogContext& inContext, const QString& inMessage) {

	ALoggerMessageModel oMessageModel = ALogger::mCreateModel(inType,inContext,inMessage);

	{
		QMutexLocker oLocker(&gLoggerMutex);
		if (!gLoggerInitiated) {
			gLoggerMessageCache.append(oMessageModel);
			return;
		}
	}

	gLogger->mWriteToLog(oMessageModel);
}


// -----------
/*!
	\fn

	Doc.
*/

ALoggerMessageModel ALogger::mCreateModel(QtMsgType inType, const QMessageLogContext& inContext, const QString& inMessage) {

	QString oThreadIDString = QStringLiteral("0x%1");
	QString oThreadIDValue = oThreadIDString.arg((long)QThread::currentThread(),0,16);

	ALoggerMessageModel oMessageModel;
	oMessageModel.Type = inType;
	oMessageModel.Time = QDateTime::currentMSecsSinceEpoch();
	oMessageModel.ThreadID = oThreadIDValue.toUtf8();
	oMessageModel.Message = inMessage.toUtf8();

	QString oAuthor = inMessage.left(3);
	if (oAuthor == QLatin1String(_A_LOGGER_DEFAULT_STRING_USER)) {
		oMessageModel.Author = _A_LOGGER_DEFAULT_STRING_USER;
	} else if (oAuthor == QLatin1String(_A_LOGGER_DEFAULT_STRING_NETWORK)) {
		oMessageModel.Author = _A_LOGGER_DEFAULT_STRING_NETWORK;
	} else {
		oMessageModel.Author = _A_LOGGER_DEFAULT_STRING_SYSTEM;
	}

#ifdef QT_DEBUG

	oMessageModel.File = inContext.file ? inContext.file : "no file";
	oMessageModel.Function = inContext.function ? inContext.function : "no function";
	oMessageModel.Line = inContext.line;

#endif

	return oMessageModel;
}


// -----------
/*!
	\fn

	Doc.
*/

void ALogger::mWriteToLog(ALoggerMessageModel inMessage) {

	emit sgWriteToLog(inMessage);
}


// -----------
/*!
	\fn

	Doc.
*/

void ALogger::slInitiated(void) {

	while (true) {

		QList<ALoggerMessageModel> oMessages;
		{
			QMutexLocker oLocker(&gLoggerMutex);
			if (gLoggerMessageCache.isEmpty()) {
				gLoggerInitiated = true;
				break;
			}
			oMessages.swap(gLoggerMessageCache);
		}

		for (int i = 0; i < oMessages.length(); i++) {
			this->mWriteToLog(oMessages.at(i));
		}
	}

	_A_DEBUG << "ALogger initiated";

	emit sgInitiated();
}