/**
 * Org gateway host connect, session auth, SOAP login, and local port DML.
 *
 * @author Adarsh Dandriyal
 * @date 2026-09-23
 * @group P2O Team
 */
@IsTest
private class WD_OrgGatewayTest {
    /**
     * @description Admin used by runAs.
     */
    @TestSetup
    static void setup() {
        WD_TestUsers.createAdmin();
    }

    static final String QA_ORG = '00D000000000003';
    static final String EAST_ORG = '00D000000000004';
    static final String QA_URL = 'https://acme--qa.sandbox.my.salesforce.com';
    static final String EAST_URL = 'https://acme--east.sandbox.my.salesforce.com';
    static final String UAT_URL = 'https://acme--uat.sandbox.my.salesforce.com';

    /**
     * @description Named Credentials the gateway sees, so the tests do not depend on the ones deployed to the org.
     */
    static void useCredentials() {
        WD_OrgGateway.mockCredentials = new Map<String, String>{
            'WD_Acme_Qa' => QA_URL + '/',
            'WD_Acme_DevEast' => EAST_URL,
            'WD_Acme_UAT' => UAT_URL,
            WD_Constants.NC_TEST_LOGIN => 'https://test.salesforce.com'
        };
    }

    static String orgBody(String orgId) {
        return '{"done":true,"records":[{"attributes":{"type":"Organization"},"Id":"' + orgId + '"}]}';
    }

    static WD_TestMock orgMock(String orgId) {
        WD_TestMock mock = new WD_TestMock();
        mock.body = orgBody(orgId);
        Test.setMock(HttpCalloutMock.class, mock);
        return mock;
    }

    static User admin() {
        return WD_TestUsers.admin();
    }

    /**
     * @description Bootstrap creates the host connection.
     */
    @IsTest
    static void bootstrapCreatesHost() {
        System.runAs(admin()) {
            useCredentials();
            Test.startTest();
            WD_Types.Bootstrap boot = WD_OrgGateway.bootstrap();
            Test.stopTest();
            System.assertNotEquals(null, boot.hostOrgId);
            Boolean foundHost = false;
            for (WD_Types.ConnectionView view : boot.connections) {
                if (view.isHost && view.status == WD_Constants.STATUS_CONNECTED) {
                    foundHost = true;
                }
            }
            System.assert(foundHost, 'host connection');
            Map<String, String> aliases = new Map<String, String>();
            for (WD_Types.ConnectionView view : boot.connections) {
                if (view.id == null) {
                    aliases.put(view.namedCredential, view.alias);
                    System.assertEquals('Not connected', view.status);
                    System.assertEquals(true, view.needsReauth);
                }
            }
            System.assertEquals(
                new Set<String>{ 'WD_Acme_DevEast', 'WD_Acme_Qa', 'WD_Acme_UAT' },
                aliases.keySet(),
                'every WD_ Named Credential except the login ones shows up to connect'
            );
            System.assertEquals('Acme-Qa', aliases.get('WD_Acme_Qa'));
            Id hostId = [SELECT Id FROM WD_Org_Connection__c WHERE Auth_Type__c = :WD_Constants.AUTH_HOST LIMIT 1].Id;
            System.assertEquals(true, WD_OrgGateway.portFor(hostId).isHost());
        }
    }

    /**
     * @description Session token authorize stores an encrypted cipher.
     */
    @IsTest
    static void authorizeSessionStoresCipher() {
        System.runAs(admin()) {
            useCredentials();
            WD_Types.AuthRequest req = new WD_Types.AuthRequest();
            req.alias = 'Acme-Qa';
            req.instanceUrl = QA_URL;
            req.accessToken = '00DSESSIONTOKEN';
            req.username = 'qa@example.com';
            orgMock(QA_ORG);
            Test.startTest();
            WD_Types.ConnectionView view = WD_OrgGateway.authorizeSession(req);
            Test.stopTest();
            System.assertEquals(WD_Constants.STATUS_CONNECTED, view.status);
            WD_Org_Connection__c row = [
                SELECT Token_Cipher__c, Named_Credential__c
                FROM WD_Org_Connection__c
                WHERE Id = :view.id
            ];
            System.assert(String.isNotBlank(row.Token_Cipher__c), 'cipher stored');
            System.assertNotEquals('00DSESSIONTOKEN', row.Token_Cipher__c, 'not plaintext');
            System.assertEquals('WD_Acme_Qa', row.Named_Credential__c);
            System.assertEquals(true, view.tokenValid);
            System.assertEquals(false, view.needsReauth);
        }
    }

    /**
     * @description Ping marks a past-expiry session token as Expired.
     */
    @IsTest
    static void pingMarksExpiredSession() {
        System.runAs(admin()) {
            useCredentials();
            WD_Types.AuthRequest req = new WD_Types.AuthRequest();
            req.alias = 'Acme-Qa';
            req.instanceUrl = QA_URL;
            req.accessToken = 'DEADTOKEN';
            orgMock(QA_ORG);
            Test.startTest();
            WD_Types.ConnectionView saved = WD_OrgGateway.authorizeSession(req);
            update new WD_Org_Connection__c(Id = saved.id, Token_Expires_At__c = Datetime.now().addMinutes(-5));
            WD_Types.ConnectionView view = WD_OrgGateway.ping(saved.id);
            Test.stopTest();
            System.assertEquals(false, view.tokenValid);
            System.assertEquals(true, view.needsReauth);
            System.assertEquals('Expired', view.status);
        }
    }

    /**
     * @description A second org's access-token auth uses that org's Named Credential.
     */
    @IsTest
    static void authorizeSessionUsesSecondOrgCredential() {
        System.runAs(admin()) {
            useCredentials();
            WD_Types.AuthRequest req = new WD_Types.AuthRequest();
            req.alias = 'Acme-DevEast';
            req.instanceUrl = EAST_URL;
            req.accessToken = 'EAST_TOKEN';
            orgMock(EAST_ORG);
            Test.startTest();
            WD_Types.ConnectionView view = WD_OrgGateway.authorizeSession(req);
            Test.stopTest();
            System.assertEquals(WD_Constants.STATUS_CONNECTED, view.status);
            System.assertEquals(true, view.tokenValid);
            WD_Org_Connection__c row = [
                SELECT Named_Credential__c, Instance_Url__c
                FROM WD_Org_Connection__c
                WHERE Alias__c = 'Acme-DevEast'
                LIMIT 1
            ];
            System.assertEquals('WD_Acme_DevEast', row.Named_Credential__c);
            System.assert(row.Instance_Url__c.contains('--east.'), row.Instance_Url__c);
            System.assertEquals(true, view.isSandbox);
        }
    }

    /**
     * @description Authorize URL includes the alias state and consumer key.
     */
    @IsTest
    static void oauthAuthorizeUrlIncludesClient() {
        System.runAs(admin()) {
            useCredentials();
            WD_OrgGateway.mockConsumerKey = 'TEST_CLIENT';
            Test.startTest();
            String url = WD_OrgGateway.oauthAuthorizeUrl('Acme-Qa');
            Test.stopTest();
            System.assert(url.contains('TEST_CLIENT'), url);
            System.assert(url.contains('response_type=code'), url);
            System.assert(url.startsWith(QA_URL + '/services/oauth2/authorize'), 'login page is the named credential host: ' + url);
        }
    }

    /**
     * @description My Domain decides sandbox or production; the login URL only decides for other hosts.
     */
    @IsTest
    static void sandboxComesFromMyDomain() {
        System.runAs(admin()) {
            useCredentials();
            System.assertEquals(true, WD_RecordUtil.isSandboxOrg('https://acme--uat.sandbox.my.salesforce.com', 'https://login.salesforce.com'));
            System.assertEquals(false, WD_RecordUtil.isSandboxOrg('https://acme.my.salesforce.com', 'https://test.salesforce.com'));
            System.assertEquals(true, WD_RecordUtil.isSandboxOrg('', 'https://test.salesforce.com'));
            System.assertEquals(false, WD_RecordUtil.isSandboxOrg(null, 'https://login.salesforce.com'));
            System.assertEquals(false, WD_RecordUtil.isSandboxOrg('https://na1.salesforce.com', null));
        }
    }

    /**
     * @description A production My Domain is saved as production, so the app asks again before writing to it.
     */
    @IsTest
    static void productionDomainIsNotSandbox() {
        System.runAs(admin()) {
            useCredentials();
            WD_Types.AuthRequest req = new WD_Types.AuthRequest();
            req.alias = 'Acme-DevEast';
            req.instanceUrl = 'https://acme.my.salesforce.com';
            req.accessToken = 'PROD_TOKEN';
            orgMock(QA_ORG);
            Test.startTest();
            WD_Types.ConnectionView view = WD_OrgGateway.authorizeSession(req);
            Test.stopTest();
            System.assertEquals(false, view.isSandbox);
            System.assertEquals(false, [SELECT Is_Sandbox__c FROM WD_Org_Connection__c WHERE Id = :view.id].Is_Sandbox__c);
        }
    }

    /**
     * @description The consumer key comes only from this org's config; without it, login asks for it to be set.
     */
    @IsTest
    static void consumerKeyComesFromThisOrgsSetting() {
        System.runAs(admin()) {
            useCredentials();
            String failure;
            try {
                WD_OrgGateway.consumerKey();
            } catch (WD_Types.AppException ex) {
                failure = ex.getMessage();
            }
            System.assert(failure.contains('WD Deployer Config'), failure);

            upsert new WD_Deployer_Config__c(SetupOwnerId = UserInfo.getOrganizationId(), OAuth_Consumer_Key__c = ' ORG_OWN_KEY ');
            System.assertEquals('ORG_OWN_KEY', WD_OrgGateway.consumerKey());
        }
    }

    /**
     * @description SOAP login parses session XML through Named Credential mock.
     */
    @IsTest
    static void authorizePasswordSoap() {
        System.runAs(admin()) {
            useCredentials();
            WD_TestMock mock = new WD_TestMock();
            mock.statusCode = 200;
            mock.body =
                '<loginResponse><sessionId>SOAPSESSION</sessionId>' +
                '<serverUrl>' + QA_URL + '/services/Soap/u/66.0/x</serverUrl>' +
                '<organizationId>00D000000000003AAA</organizationId>' +
                '<userName>qa@example.com</userName></loginResponse>';
            mock.bodyByPath.put('/query/', orgBody(QA_ORG));
            Test.setMock(HttpCalloutMock.class, mock);
            WD_Types.AuthRequest req = new WD_Types.AuthRequest();
            req.alias = 'Acme-Qa';
            req.loginUrl = 'https://test.salesforce.com';
            req.username = 'qa@example.com';
            req.password = 'secret';
            req.securityToken = 'tok';
            Test.startTest();
            WD_Types.ConnectionView view = WD_OrgGateway.authorizePassword(req);
            Test.stopTest();
            System.assertEquals(WD_Constants.STATUS_CONNECTED, view.status);
            System.assertEquals('qa@example.com', view.username);
        }
    }

    /**
     * @description A token the org rejects is refused and no connection is saved.
     */
    @IsTest
    static void authorizeSessionRejectsBadToken() {
        System.runAs(admin()) {
            useCredentials();
            WD_TestMock mock = orgMock(QA_ORG);
            mock.statusCode = 401;
            mock.body = '[{"errorCode":"INVALID_SESSION_ID","message":"Session expired or invalid"}]';
            WD_Types.AuthRequest req = new WD_Types.AuthRequest();
            req.alias = 'Acme-Qa';
            req.instanceUrl = QA_URL;
            req.accessToken = 'BADTOKEN';
            String failure;
            Test.startTest();
            try {
                WD_OrgGateway.authorizeSession(req);
            } catch (WD_Types.AppException ex) {
                failure = ex.getMessage();
            }
            Test.stopTest();
            System.assert(failure != null && failure.contains('Could not connect to Acme-Qa through WD_Acme_Qa'), failure);
            System.assert(failure.contains('Nothing was saved'), failure);
            System.assertEquals(0, [SELECT COUNT() FROM WD_Org_Connection__c WHERE Alias__c = 'Acme-Qa']);
        }
    }

    /**
     * @description A password login for a different org than the Named Credential is refused.
     */
    @IsTest
    static void authorizePasswordRejectsOtherOrg() {
        System.runAs(admin()) {
            useCredentials();
            WD_TestMock mock = new WD_TestMock();
            mock.body =
                '<loginResponse><sessionId>SOAPSESSION</sessionId>' +
                '<serverUrl>https://other.sandbox.my.salesforce.com/services/Soap/u/66.0/x</serverUrl>' +
                '<organizationId>00DXX0000000001</organizationId>' +
                '<userName>qa@example.com</userName></loginResponse>';
            mock.bodyByPath.put('/query/', orgBody(QA_ORG));
            Test.setMock(HttpCalloutMock.class, mock);
            WD_Types.AuthRequest req = new WD_Types.AuthRequest();
            req.alias = 'Acme-Qa';
            req.username = 'qa@example.com';
            req.password = 'secret';
            String failure;
            Test.startTest();
            try {
                WD_OrgGateway.authorizePassword(req);
            } catch (WD_Types.AppException ex) {
                failure = ex.getMessage();
            }
            Test.stopTest();
            System.assert(failure != null && failure.contains('points at org ' + QA_ORG), failure);
            System.assertEquals(0, [SELECT COUNT() FROM WD_Org_Connection__c WHERE Alias__c = 'Acme-Qa']);
        }
    }

    /**
     * @description A token for the host org is refused.
     */
    @IsTest
    static void verifyLoginRejectsHostOrg() {
        System.runAs(admin()) {
            useCredentials();
            orgMock(UserInfo.getOrganizationId());
            String failure;
            Test.startTest();
            try {
                WD_OrgGateway.verifyLogin('Acme-Qa', 'TOKEN', 'https://example.my.salesforce.com');
            } catch (WD_Types.AppException ex) {
                failure = ex.getMessage();
            }
            Test.stopTest();
            System.assert(failure != null && failure.contains('That login is for this org'), failure);
        }
    }

    /**
     * @description A login for this org is kept when the alias's Named Credential calls this org, and that connection
     * goes through the API like any other org rather than the host's local DML.
     */
    @IsTest
    static void hostOrgLoginThroughOwnCredentialUsesApi() {
        System.runAs(admin()) {
            useCredentials();
            WD_OrgGateway.mockOrgDomain = UAT_URL;
            WD_Types.AuthRequest req = new WD_Types.AuthRequest();
            req.alias = 'Acme-UAT';
            req.instanceUrl = UAT_URL;
            req.accessToken = 'SELF_TOKEN';
            orgMock(UserInfo.getOrganizationId());
            Test.startTest();
            WD_Types.ConnectionView view = WD_OrgGateway.authorizeSession(req);
            WD_OrgPort port = WD_OrgGateway.portFor(view.id);
            Test.stopTest();
            System.assertEquals(WD_Constants.STATUS_CONNECTED, view.status);
            System.assertEquals(false, view.isHost, 'only the auto host row is local');
            System.assertEquals(false, port.isHost(), 'the API login uses the remote port');
        }
    }

    /**
     * @description An alias typed in another letter case still reaches the Named Credential as it is spelled.
     */
    @IsTest
    static void aliasCaseResolvesCredential() {
        System.runAs(admin()) {
            useCredentials();
            WD_Types.AuthRequest req = new WD_Types.AuthRequest();
            req.alias = 'Acme-DEVEAST';
            req.instanceUrl = EAST_URL;
            req.accessToken = 'EAST_TOKEN';
            orgMock(EAST_ORG);
            Test.startTest();
            WD_Types.ConnectionView view = WD_OrgGateway.authorizeSession(req);
            Test.stopTest();
            System.assertEquals(WD_Constants.STATUS_CONNECTED, view.status);
            System.assertEquals(
                'WD_Acme_DevEast',
                [SELECT Named_Credential__c FROM WD_Org_Connection__c WHERE Id = :view.id].Named_Credential__c
            );
        }
    }

    /**
     * @description An alias with no Named Credential is refused before any callout.
     */
    @IsTest
    static void unknownAliasNamesMissingCredential() {
        System.runAs(admin()) {
            useCredentials();
            String failure;
            Test.startTest();
            try {
                WD_OrgGateway.verifyLogin('Acme-NoSuchOrg', 'TOKEN', 'https://example.my.salesforce.com');
            } catch (WD_Types.AppException ex) {
                failure = ex.getMessage();
            }
            Test.stopTest();
            System.assert(failure != null && failure.contains('No Named Credential WD_Acme_NoSuchOrg'), failure);
            System.assert(failure.contains('Nothing was saved'), failure);
        }
    }

    /**
     * @description A SOAP fault is shown with its reason and a hint instead of a bare HTTP code.
     */
    @IsTest
    static void passwordFaultShowsReason() {
        System.runAs(admin()) {
            useCredentials();
            WD_TestMock mock = new WD_TestMock();
            mock.statusCode = 500;
            mock.body =
                '<soapenv:Fault><faultcode>INVALID_LOGIN</faultcode>' +
                '<faultstring>INVALID_LOGIN: Invalid username, password, security token; or user locked out.</faultstring>' +
                '</soapenv:Fault>';
            Test.setMock(HttpCalloutMock.class, mock);
            WD_Types.AuthRequest req = new WD_Types.AuthRequest();
            req.alias = 'Acme-Qa';
            req.loginUrl = 'https://test.salesforce.com';
            req.username = 'qa@example.com';
            req.password = 'secret';
            String failure;
            Test.startTest();
            try {
                WD_OrgGateway.authorizePassword(req);
            } catch (WD_Types.AppException ex) {
                failure = ex.getMessage();
            }
            Test.stopTest();
            System.assert(failure != null && failure.contains('Salesforce rejected the login for qa@example.com: INVALID_LOGIN'), failure);
            System.assert(failure.contains('sandbox username'), failure);
            System.assertEquals(0, [SELECT COUNT() FROM WD_Org_Connection__c WHERE Alias__c = 'Acme-Qa']);
            System.assert(WD_OrgGateway.loginFault('u', 'INVALID_OPERATION: login() is disabled', 500).contains('SOAP login is turned off'));
            System.assert(WD_OrgGateway.loginFault('u', 'LOGIN_MUST_USE_SECURITY_TOKEN', 500).contains('Reset My Security Token'));
            System.assert(WD_OrgGateway.loginFault('u', null, 503).contains(': HTTP 503.'));
        }
    }

    /**
     * @description Local port can insert a connection row.
     */
    @IsTest
    static void localPortCreateUpdate() {
        System.runAs(admin()) {
            useCredentials();
            WD_LocalOrgPort port = new WD_LocalOrgPort();
            Map<String, Object> fields = new Map<String, Object>{
                'Name' => 'Local',
                'Alias__c' => 'LocalAlias',
                'Auth_Type__c' => WD_Constants.AUTH_HOST,
                'Status__c' => 'New',
                'Is_Sandbox__c' => true
            };
            Test.startTest();
            String recId = port.createRecord('WD_Org_Connection__c', fields);
            port.updateRecord('WD_Org_Connection__c', recId, new Map<String, Object>{ 'Status__c' => WD_Constants.STATUS_CONNECTED });
            List<Map<String, Object>> rows = port.query(
                'SELECT Id, Alias__c, Status__c FROM WD_Org_Connection__c WHERE Id = \'' + recId + '\''
            );
            Test.stopTest();
            System.assertEquals(1, rows.size());
            System.assertEquals(true, port.isHost());
        }
    }
}