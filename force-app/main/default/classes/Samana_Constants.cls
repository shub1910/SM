public with sharing class Samana_Constants {
    public static final List<String> commonProfiles = new List<String>{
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
    public static final List<String> createLeads=new List<String>{'System Administrator', 'Lead Manager', 'Sales Executive', 'Marketing Head', 'Telesales Agents', 'Digital Team Managers', 'Property Consultant', 'Sales Admin', 'Sales VP'};
    // public static final String TOKEN_POP = 'Token Payment Verification by finance team';
    public static final String TOKEN_POP = 'Token Payment Verification by finance team';
    public static final String TASK_SALES_BOOKING = 'Sales Booking';
    public static final String NEED_FOR_MORE_INFO = 'Need For More Information';
    public static final Integer TOKEN_POP_DEFAULT_SLA =  2;
    public static final Integer QUEUE_DEFALUT_SLA =  2*60;
    public static final Integer TIER_1_DEFALUT_SLA =  2*60;
    public static final Integer TIER_2_DEFALUT_SLA =  2*60;
    public static final Integer DEFAULT_SLA =  60;
    public static final List<String> OQOOD_STATUSES = new List<String>{'Completed', 'Submitted to DLD'};
    public static final Map<String, String> transactionType2ChargeMap = new Map<String, String>{
        'Admin fee Invoice'                 => 'Administration Fees',
        'Broker deal credit note'           => 'Other Charges Invoice (If any)',
        'Debit note'                        => 'Other Charges Invoice (If any)',
        'Early settlement Discount JV'      => 'Other Charges Invoice (If any)',
        'FGR Units Credit Note'             => 'Other Charges Invoice (If any)',
        'Furniture Fees'                    => 'Other Charges Invoice (If any)',
        'Furniture Pack Invoice'            => 'Furniture Pack Invoice',
        'Hand Over Invoice'                 => 'Other Charges Invoice (If any)',
        'Investor deal credit note'         => 'Other Charges Invoice (If any)',
        'KYC Invoice'                       => 'Other Charges Invoice (If any)',
        'NOC for Pre'                       => 'Other Charges Invoice (If any)',
        'NOC for resale'                    => 'Other Charges Invoice (If any)',
        'NOC for Title Deed Invoice'        => 'NOC for Title Deed',
        'Oqood Invoice'                     => 'Oqood Transaction Fee',
        'Other Charges Invoice (If any)'    => 'Other Charges Invoice (If any)',
        'Partial/Full Credit Note'          => 'Other Charges Invoice (If any)',
        'Payment plan Invoices'             => 'Other Charges Invoice (If any)',
        'Penalty Invoice'                   => 'Other Charges Invoice (If any)',
        'Service Charges'                   => 'Unit Service Charge Fees',
        'Transfer from Other Unit'          => 'Other Charges Invoice (If any)',
        'Transfer to Other Unit'            => 'Other Charges Invoice (If any)'
    };
    public static final Map<String, String> chargeName2transactionTypeMap = new Map<String, String>{
        'Administration Fees'               =>  'Admin fee Invoice' ,
        'NOC for Title Deed'                =>  'NOC for Title Deed Invoice',
        'Oqood Transaction Fee'             =>  'Oqood Invoice',
        'Unit Service Charge Fees'          =>  'Service Charges',
        'DP'                                =>  'Payment plan Invoices',
        'Installment'                       =>  'Payment plan Invoices',
        'DP,Installment'                    =>  'Payment plan Invoices',
        'Furniture Pack Invoice'            => 'Furniture Pack Invoice',
        'Other Charges Invoice (If any)'    =>  'Other Charges Invoice (If any)'
    };

    public static String getTransactionTypeFromChargeName(String chargeName){
        if(chargeName2transactionTypeMap.containsKey(chargeName)){
            return chargeName2transactionTypeMap.get(chargeName);
        }
        return chargeName2transactionTypeMap.get('Other Charges Invoice (If any)');
    }

    // public static final List<String> reAssignTaskProfiles = getProfileNamesFormLabel();
    
    // public static List<String> getProfileNamesFormLabel() {
    //     // Retrieve the Custom Label value
    //     String labelValue = System.Label.Re_Assign_Task_Profiles; 
        
    //     // Split by comma and trim each value
    //     List<String> processedValues = new List<String>();
        
    //     if (String.isNotBlank(labelValue)) {
    //         for (String value : labelValue.split(',')) {
    //             String trimmedValue = value.trim();
    //             if (String.isNotBlank(trimmedValue)) {
    //                 processedValues.add(trimmedValue);
    //             }
    //         }
    //     }
        
    //     return processedValues;
    // }
    public static final set<String> reassignButtonVisibility = new Set<String>{'Sales Admin', 'Sales Admin HOD'};
    public static final set<String> reAssignTaskProfiles = new set<String>{'Sales Operation Manager', 'System Administrator','System Admin Clone', 'SysAdmin Data Migration',
   'CRM HOD', 'COO', 'Chief finance Officer', 'Finance Manager', 'Head - Channel Relations', 'CCO', 'CEO', 'CFO'};
    


}