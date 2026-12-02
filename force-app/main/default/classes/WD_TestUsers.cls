/**
 * Test users for Workspace Deployer tests.
 *
 * @author Adarsh Dandriyal
 * @date 2026-12-02
 * @group P2O Team
 * @description Keeps the tests free of any project's own test data factory.
 */
@IsTest
public class WD_TestUsers {
    public static final String PROFILE_SYSTEM_ADMIN = 'System Administrator';

    /**
     * @description Inserts an active System Administrator user.
     * @return The inserted user
     */
    public static User createAdmin() {
        Profile adminProfile = [SELECT Id FROM Profile WHERE Name = :PROFILE_SYSTEM_ADMIN LIMIT 1];
        User u = new User(
            ProfileId = adminProfile.Id,
            LastName = 'WD Test Admin',
            Email = 'wd.test.admin@example.com',
            Username = UUID.randomUUID().toString() + '@wd-test.example.com',
            Alias = 'wdadmin',
            TimeZoneSidKey = 'America/Los_Angeles',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            IsActive = true
        );
        insert u;
        return u;
    }

    /**
     * @description Newest active System Administrator, used with System.runAs.
     * @return User
     */
    public static User admin() {
        return [
            SELECT Id
            FROM User
            WHERE Profile.Name = :PROFILE_SYSTEM_ADMIN AND IsActive = true
            ORDER BY CreatedDate DESC
            LIMIT 1
        ];
    }
}
