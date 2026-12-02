/**
 * Tests for the Workspace Deployer logger.
 *
 * @author Adarsh Dandriyal
 * @date 2026-12-02
 * @group P2O Team
 */
@IsTest
private class WD_LogTest {
    /**
     * @description Every method runs without a project logger, and entries carry scenario, record and cause.
     */
    @IsTest
    static void logsWithoutProjectLogger() {
        Id recordId = UserInfo.getUserId();
        Exception cause = new WD_Types.AppException('boom');
        Test.startTest();
        WD_Log.setScenario('Workspace Deployer');
        WD_Log.info('WD_LogTest', 'started', recordId);
        WD_Log.warn('WD_LogTest', 'skipped', null, cause);
        WD_Log.error('WD_LogTest', 'failed', recordId, cause);
        WD_Log.save();
        String text = WD_Log.format('WD_LogTest', 'failed', recordId, cause);
        Test.stopTest();
        System.assert(text.startsWith('[Workspace Deployer] WD_LogTest: failed'), text);
        System.assert(text.contains('(record ' + recordId + ')'), text);
        System.assert(text.contains('boom'), text);
    }

    /**
     * @description A blank scenario and no record or cause still give a readable entry.
     */
    @IsTest
    static void formatsBareEntry() {
        WD_Log.setScenario(null);
        System.assertEquals('[] Src: msg', WD_Log.format('Src', 'msg', null, null));
    }
}
