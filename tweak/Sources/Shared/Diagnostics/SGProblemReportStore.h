#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

// Declared low and defined in App/About/ProblemReports.m, so Shared pages can open the reports page
// without importing App (layer rule).
@class UIViewController;
UIViewController *SGProblemReportsPage(void);

// Local, on-device problem reports. Nothing here uploads: a report is a single JSON file in
// Documents/Spotium/Reports. Upload and account history need a service contract that Spotium does
// not have.
FOUNDATION_EXPORT NSString *const SGProblemReportErrorDomain;
FOUNDATION_EXPORT NSString *const SGKeyLocalCrashReports;   // default on
FOUNDATION_EXPORT NSString *const SGKeyAskAfterCrash;        // default on
FOUNDATION_EXPORT NSString *const SGKeyPendingCrashReport;   // Spotium-owned key for the pending-crash flag
FOUNDATION_EXPORT NSUInteger const SGProblemReportMaxCount;
FOUNDATION_EXPORT NSUInteger const SGProblemReportMaxBytes;

typedef NS_ENUM(NSInteger, SGProblemReportError) {
    SGProblemReportErrorInvalidDirectory = 1,
    SGProblemReportErrorWriteFailed,
    SGProblemReportErrorInvalidReport,
    SGProblemReportErrorUnsafePath,
};

NSURL *SGProblemReportDirectoryURL(void);
NSURL * _Nullable SGWriteProblemReportToDirectory(NSURL *directory, NSString *kind,
                                                   NSDictionary *context, NSError **error);
NSURL * _Nullable SGWriteProblemReport(NSString *kind, NSDictionary *context, NSError **error);
NSArray<NSDictionary *> *SGReadProblemReports(NSError **error);
NSArray<NSDictionary *> *SGReadProblemReportsInDirectory(NSURL *directory, NSError **error);
BOOL SGDeleteProblemReport(NSURL *url, NSError **error);
BOOL SGDeleteProblemReportInDirectory(NSURL *directory, NSURL *url, NSError **error);
BOOL SGDeleteAllProblemReports(NSError **error);
// Same deletion scoped to an explicit report directory (used by tests and callers with a custom store).
BOOL SGDeleteAllProblemReportsInDirectory(NSURL *directory, NSError **error);
BOOL SGAcknowledgeProblemReport(NSURL *url);
void SGInstallProblemReportExceptionCapture(void);
void SGRecordUncaughtException(NSException *exception);
NSURL * _Nullable SGProblemReportPendingCrashURL(void);
BOOL SGLocalCrashReportsEnabled(void);
BOOL SGAskAfterCrashEnabled(void);

NS_ASSUME_NONNULL_END
