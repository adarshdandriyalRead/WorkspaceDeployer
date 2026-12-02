/**
 * Tests for rule set naming from WD Deployer Config.
 *
 * @author Adarsh Dandriyal
 * @date 2026-12-02
 * @group P2O Team
 */
@IsTest
private class WD_RulesetNamingTest {
    /**
     * @description With no config the defaults apply.
     */
    @IsTest
    static void defaultsWithoutConfig() {
        System.assertEquals('\'DFO_%_RS\'', WD_RulesetNaming.shellLike());
        System.assertEquals(true, WD_RulesetNaming.isGenerated('DFO_0qDabc_RS'));
        System.assertEquals(true, WD_RulesetNaming.isSkipped('DFO_x_ROR'));
        System.assertEquals(false, WD_RulesetNaming.isSkipped('DFO_x_RS'));
        System.assertEquals(false, WD_RulesetNaming.isSkipped(null));
        System.assertEquals('{"a":"DFO_*","b":"x"}', WD_RulesetNaming.maskNames('{"a":"DFO_Abc_RS","b":"x"}'));
        System.assertEquals('', WD_RulesetNaming.maskNames(''));
    }

    /**
     * @description Org config replaces every default; a blank field keeps its default.
     */
    @IsTest
    static void configOverridesDefaults() {
        upsert new WD_Deployer_Config__c(
            SetupOwnerId = UserInfo.getOrganizationId(),
            Ruleset_Name_Prefix__c = ' ACM$_ ',
            Ruleset_Name_Suffix__c = '_SET',
            Ruleset_Skip_Contains__c = 'ACM$_GEN',
            Ruleset_Skip_Suffix__c = ''
        );
        System.assertEquals('\'ACM$_%_SET\'', WD_RulesetNaming.shellLike());
        System.assertEquals(true, WD_RulesetNaming.isGenerated('ACM$_GEN1_SET'));
        System.assertEquals(true, WD_RulesetNaming.isSkipped('ACM$_x_ROR'));
        System.assertEquals(false, WD_RulesetNaming.isSkipped('ACM$_x_SET'));
        System.assertEquals('ACM$_* and DFO_Old_RS', WD_RulesetNaming.maskNames('ACM$_Abc_SET and DFO_Old_RS'));
    }
}
