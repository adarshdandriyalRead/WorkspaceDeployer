/**
 * Rule set naming read from WD Deployer Config.
 *
 * @author Adarsh Dandriyal
 * @date 2026-12-02
 * @group P2O Team
 * @description Which rule set names are reusable shells, which are skipped, and which names are
 * ignored when comparing ConditionData. A blank field uses the default.
 */
public with sharing class WD_RulesetNaming {
	public static final String DEFAULT_PREFIX = 'DFO_';
	public static final String DEFAULT_SUFFIX = '_RS';
	public static final String DEFAULT_SKIP_CONTAINS = 'DFO_0qD';
	public static final String DEFAULT_SKIP_SUFFIX = '_ROR';

	/**
	 * @description Start of managed rule set names.
	 * @return Prefix
	 */
	public static String prefix() {
		return pick(config().Ruleset_Name_Prefix__c, DEFAULT_PREFIX);
	}

	/**
	 * @description End of reusable shell names.
	 * @return Suffix
	 */
	public static String suffix() {
		return pick(config().Ruleset_Name_Suffix__c, DEFAULT_SUFFIX);
	}

	/**
	 * @description Text that marks a rule set the app never reuses or recompiles.
	 * @return Marker
	 */
	public static String skipContains() {
		return pick(config().Ruleset_Skip_Contains__c, DEFAULT_SKIP_CONTAINS);
	}

	/**
	 * @description End of names that are never reused.
	 * @return Suffix
	 */
	public static String skipSuffix() {
		return pick(config().Ruleset_Skip_Suffix__c, DEFAULT_SKIP_SUFFIX);
	}

	/**
	 * @description Quoted SOQL LIKE value for shell names, for example 'DFO_%_RS'.
	 * @return Quoted pattern
	 */
	public static String shellLike() {
		return WD_RecordUtil.soqlQuote(prefix() + '%' + suffix());
	}

	/**
	 * @description True when the name contains the skip marker.
	 * @param api Rule set ApiName or Name
	 * @return Generated
	 */
	public static Boolean isGenerated(String api) {
		return String.isNotBlank(api) && api.contains(skipContains());
	}

	/**
	 * @description True when the rule set must not be reused as a shell.
	 * @param api Rule set ApiName or Name
	 * @return Skip
	 */
	public static Boolean isSkipped(String api) {
		return isGenerated(api) || (String.isNotBlank(api) && api.endsWith(skipSuffix()));
	}

	/**
	 * @description Replaces every managed rule set name with Prefix*, so names that differ by org compare equal.
	 * @param text ConditionData text
	 * @return Text with names masked
	 */
	public static String maskNames(String text) {
		if (String.isBlank(text)) {
			return text;
		}
		String start = prefix();
		return Pattern.compile(Pattern.quote(start) + '[A-Za-z0-9_]+')
			.matcher(text)
			.replaceAll(Matcher.quoteReplacement(start + '*'));
	}

	static WD_Deployer_Config__c config() {
		WD_Deployer_Config__c cfg = WD_Deployer_Config__c.getOrgDefaults();
		return cfg == null ? new WD_Deployer_Config__c() : cfg;
	}

	static String pick(String value, String fallback) {
		return String.isBlank(value) ? fallback : value.trim();
	}
}
