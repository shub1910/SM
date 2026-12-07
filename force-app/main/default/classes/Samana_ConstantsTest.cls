@isTest
public class Samana_ConstantsTest {
    @isTest
    public static void testConstantsValues() {
        // Test List<String> commonProfiles
        List<String> expectedCommonProfiles = new List<String>{
            'System Administrator', 'Account Manager', 'Agency Admin Users', 'Audit CAO', 'CEO', 'CRM Executive', 'CRM HOD', 
                'CRM Manager', 'Director', 'Finance', 'Group Director', 'Head - Channel Relations', 'Head of Project', 'Head of Sales', 
                'Lead Manager', 'Marketing Head', 'Marketing Manager', 'Marketing Operations Admin', 'Marketing Team', 
                'Project HOD', 'Property Consultant', 'Sales Admin HOD', 'Sales VP', 'Telesales Agents', 'Legal Team', 
                'Digital Team Managers', 'API Integration Profile', 'Collection Executive', 'TradeInApproveRejectSite Profile', 
                'Anypoint Integration', 'Agent Onboarding Profile', 'Inventory Approval Site Profile', 'Invoice Payment Gateway Profile', 
                'Lead Creation Profile', 'Payment Gateway Profile', 'Payment Redirect Profile', 'QR Code Invoice Profile', 
                'QR Code Profile', 'QR Code-Receipt Profile', 'Agency Operation Team', 'Agency Relation Manager', 'COO', 
                'Collections Manager', 'Head of Agency', 'Sales Manager', 'Sales Operations', 'CFO', 'CCO', 'CRM Agent', 
                'Chief Finance Officer', 'Collection', 'Sales Admin', 'Finance Manager', 'Sales Operation Manager', 'Inventory Manager', 
                'Finance Director', 'Sales Executive', 'Marketing User', 'Solution Manager', 'Contract Manager'};
                    System.assertEquals(expectedCommonProfiles, Samana_Constants.commonProfiles, 'commonProfiles list values should match.');
        
        // Test List<String> createLeads
        List<String> expectedCreateLeads = new List<String>{
            'System Administrator', 'Lead Manager', 'Sales Executive', 'Marketing Head', 
                'Telesales Agents', 'Digital Team Managers', 'Property Consultant', 'Sales Admin', 'Sales VP'
                };
                    Samana_Constants.getTransactionTypeFromChargeName('Administration Fees');
        //  System.assertEquals(expectedCreateLeads, Samana_Constants.createLeads, 'createLeads list values should match.');
    }
}