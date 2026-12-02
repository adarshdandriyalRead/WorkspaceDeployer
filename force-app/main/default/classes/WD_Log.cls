/**
 * Logging for Workspace Deployer.
 *
 * @author Adarsh Dandriyal
 * @date 2026-12-02
 * @group P2O Team
 * @description Writes to the debug log so the app needs no project logger. To send entries to a project logger
 * (for example Nebula Logger), change only this class; callers keep the same five methods.
 */
public with sharing class WD_Log {
	static String scenario = '';

	/**
	 * @description Prefix for every entry until the next call.
	 * @param name Scenario name, for example Workspace Deployer
	 */
	public static void setScenario(String name) {
		scenario = name == null ? '' : name;
	}

	/**
	 * @description Progress entry.
	 * @param source Class that logs
	 * @param message Text
	 * @param recordId Related record, or null
	 */
	public static void info(String source, String message, Id recordId) {
		write(LoggingLevel.INFO, source, message, recordId, null);
	}

	/**
	 * @description Something was skipped but the run continues.
	 * @param source Class that logs
	 * @param message Text
	 * @param recordId Related record, or null
	 * @param ex Cause, or null
	 */
	public static void warn(String source, String message, Id recordId, Exception ex) {
		write(LoggingLevel.WARN, source, message, recordId, ex);
	}

	/**
	 * @description A row or run failed.
	 * @param source Class that logs
	 * @param message Text
	 * @param recordId Related record, or null
	 * @param ex Cause, or null
	 */
	public static void error(String source, String message, Id recordId, Exception ex) {
		write(LoggingLevel.ERROR, source, message, recordId, ex);
	}

	/**
	 * @description Flushes buffered entries. Debug-log entries are written immediately, so this does nothing here.
	 */
	public static void save() {
		return;
	}

	@TestVisible
	static String format(String source, String message, Id recordId, Exception ex) {
		String text = '[' + scenario + '] ' + source + ': ' + WD_RecordUtil.redactTokens(message);
		if (recordId != null) {
			text += ' (record ' + recordId + ')';
		}
		if (ex != null) {
			text += ' | ' + ex.getTypeName() + ': ' + WD_RecordUtil.redactTokens(ex.getMessage());
		}
		return text;
	}

	static void write(LoggingLevel level, String source, String message, Id recordId, Exception ex) {
		System.debug(level, format(source, message, recordId, ex));
	}
}
