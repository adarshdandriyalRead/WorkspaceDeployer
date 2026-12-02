/**
 * Shared literals for Workspace Deployer. Keep one source of picklist and NC names.
 *
 * @author Adarsh Dandriyal
 * @date 2026-09-23
 * @group P2O Team
 * @description Constants for org auth, session status, and DRO object API names.
 */
public with sharing class WD_Constants {
	/** @description REST API version used for remote callouts. */
	public static final String API_VERSION = '67.0';
	/** @description ConditionData insert/update mints DRO RuleSet at this version. */
	public static final String CONDITION_API_VERSION = '67.0';
	/** @description Named Credential for sandbox login SOAP/OAuth. */
	public static final String NC_TEST_LOGIN = 'WD_Test_Login';
	/** @description Named Credential for production login SOAP/OAuth. */
	public static final String NC_PROD_LOGIN = 'WD_Prod_Login';
	/** @description Host org uses local SOQL/DML instead of callouts. */
	public static final String AUTH_HOST = 'Host';
	/** @description SOAP username/password login. */
	public static final String AUTH_PASSWORD = 'Password';
	/** @description Pasted session / access token. */
	public static final String AUTH_SESSION = 'Session';
	/** @description OAuth web-server flow. */
	public static final String AUTH_OAUTH = 'OAuth';
	/** @description Connection is usable. */
	public static final String STATUS_CONNECTED = 'Connected';
	/** @description Compare finished; user can cherry-pick. */
	public static final String SESSION_READY = 'Ready';
	/** @description Compare in flight. */
	public static final String SESSION_COMPARING = 'Comparing';
	/** @description Deploy in flight. */
	public static final String SESSION_DEPLOYING = 'Deploying';
	/** @description Deploy finished with no row errors. */
	public static final String SESSION_DONE = 'Done';
	/** @description Compare or deploy failed. */
	public static final String SESSION_ERROR = 'Error';
	/** @description Create missing target row. */
	public static final String CHANGE_CREATE = 'CREATE';
	/** @description Patch selected fields only. */
	public static final String CHANGE_UPDATE = 'UPDATE';
	/** @description Target-only row; never deleted. */
	public static final String CHANGE_EXTRA = 'EXTRA';
	/** @description Swimlane step order differs; information only, never selected or deployed. */
	public static final String CHANGE_ORDER = 'ORDER';
	/** @description A rule reads a context tag the target does not hydrate; information only, never deployed. */
	public static final String CHANGE_CONTEXT = 'CONTEXT';
	/** @description Context Attribute Deployer: remove the target attribute's mappings and hydration. */
	public static final String CHANGE_DELETE = 'DELETE';
	/** @description Context Attribute Deployer: blocked until the reason in Notes is fixed; never selected. */
	public static final String CHANGE_HOLD = 'HOLD';
	/** @description Diff row kind for one context attribute and its tags, mappings and hydration. */
	public static final String KIND_CONTEXT_ATTRIBUTE = 'ContextAttribute';
	/** @description Context Attribute Deployer run modes. */
	public static final String CONTEXT_MODE_CREATE = 'create';
	/** @description Context Attribute Deployer run modes. */
	public static final String CONTEXT_MODE_MODIFY = 'modify';
	/** @description Context Attribute Deployer run modes. */
	public static final String CONTEXT_MODE_DELETE = 'delete';
}