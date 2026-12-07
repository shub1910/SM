/********************************************************************************
 * Class Name   : Constants
 * Created date : 
 * Created by   : 
 * Description  : 
 * 
 * Version  | Modified Date | Modified By   |  Description
 * ------------------------------------------------------------------------------
 * 1.1      | 15-10-2025    | Adarsh        | for having value of SOQL, Queued and DML limits threshhold for field tracking
 * 1.2      | 22-10-2025    | Adarsh        | added leadReassignmentExcludeStatus list to hold the lead status to be excluded
 *                                               while reassignment query in LeadReassignmentApexClass.cls
 * 1.3      | 28-10-2025    | Adarsh       | added invoice item type sets for admin fees, oqood fees and installment
 * 2.0      | 29-06-2026    | Pruthvi      | BITRIX:30618 Change Email address PDC Checkbounce Emails from No-Reply to Collections.
 * 2.1      | 13-08-2026    | Gowtham      | Moved Allowed_Profile_To_Assign_Tasks profile names to Custom Label Allowed_Profile_To_Assign_Tasks
 *************************************************************************************/
public without sharing class Constants {
    //K1
    public static final String CLEARED = 'CLEARED';
    public static final String BOUNCED = 'BOUNCED';
    public static final String CANCELLED = 'CANCELLED';
    public static final String REVERSED = 'REVERSED';
    public static final String CLEARED_AND_BOUNCED = 'Cleared and Bounced';
    public static final String RECEIPT_REVERSAL_EMAIL_TEMPLATE ='Receipt_Reversal_LX';
    public static final String RECEIPT_REVERSAL_EMAILFLAGMASTER ='ReceiptPaymentConfirmation';
    public static final String CDC ='CDC';
    public static final String CHECKBOUNCE_EMAIL_TEMPLATE ='Cheque_Bounce_Intimation';
    public static final String CHECKBOUNCE_EMAILFLAGMASTER ='PDCchequeBounce';
    public static final String COMPLETED ='Completed';
    public static final String ON_HOLD ='On Hold';
    //K1
    
    public static final String SALES_ADMIN_DEPARTMENT = 'Sales Admin';
    public static final String FINANCE_DEPARTMENT = 'Finance';
    public static final String SALES_DEPARTMENT = 'Sales';
    public static final String TaskSubject = 'Token Payment Verification by finance team : ';
    public static final String TASK_SUBJECT_DP_CONFIRMATION = 'Down payment confirmation by finance team : ';
    public static final Integer timeoutHours = -4;
    public static final String PRE_RESERVED = 'Pre-reserved';
    public static final String LEADSOURCE_EVENTS = 'Event';

    //Integration Constants
    public static string CONTENT_TYPE_KEY = 'content-type';
    public static string CONTENT_TYPE_VALUE = 'application/json';
    public static string ACCEPT_TYPE_KEY = 'Accept';
    public static string ACCEPT_TYPE_VALUE = 'application/json';
    public static string METHOD_POST = 'POST';
    public static string METHOD_PUT = 'PUT';
    public static string METHOD_GET = 'GET';
    public static string AUTHORIZATION_KEY = 'Authorization';
    public static string BEARER_KEY = 'Bearer ';

    //Invoice Integration
    public static set<string> INVOICEAPI_DOCUMENTTYPES =new Set<String> {'Broker Invoice'}; 
    // Define the Sales profiles that should not see Generated SPA documents
    public static Set<String> SALES_PROFILES = new Set<String> {'Property Consultant', 'Sales Manager', 'Sales VP'};

    public static Set<String> leadSource = new Set<String> {'Self','MOE Promotional Venue','Citywalk Promotional Venue','JBR Promotional Venue','DCC Promotional Venue','Agents'};

    // Profiles for assigning the tasks
    // Version 2.1 start - profile names moved to Custom Label Allowed_Profile_To_Assign_Tasks (comma-separated)
    public static final Set<String> Allowed_Profile_To_Assign_Tasks = new Set<String>(Label.Allowed_Profile_To_Assign_Tasks.split(','));
    // Version 2.1 end

    public static String ADMIN_FEE_DESC = 'Administration Fees';
    public static String OQOOD_FEE_DESC = 'Oqood Transaction Fee';
    public static String DP_DESC = 'DP';
    public static String INS_DESC = 'Installment';
    public static String INV_PAID_STATUS = 'Paid';


    public static final Set<String> RECEIPT_ORACLE_STATUS = 
        new Set<String>{ 'CLEARED' };

    public static final Set<String> RECEIPT_APPROVAL_STATUS = 
        new Set<String>{ 'Approved','Auto Approved' };

    public static final String PAYMENT_CONFIRMATION_TEMPLATE = 'Payment_Confirmation_SAMANA_Developers1';
    public static final String EMAIL_SENDER_NAME = 'Samana No Reply';
    public static final String PDC_CHECKBOUNCE_AND_REMINDER_SENDER_NAME = 'Collections'; // Version 2.0
    public static final String EMAIL_FLAG_PRINT_RECEIPT = 'PrintReceiptEmail';
    public static final String FP_DEFAULT_FOR_PROJECT = 'SAMANA Project 01';
    
    //Added by Komal S
    public static final String PDC_Due_Email_Reminder_Template = 'PDC_Reminder_Email';
    public static final String PDC_DUE_REMAINDER_EMAILFLAGMASTER = 'PDC_Due_Reminder_Email'; //K1

    @AuraEnabled
    public static string getFPDefaultForProject(){
        try {
            return FP_DEFAULT_FOR_PROJECT;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    //v1.1 start
    public static Integer QUEUEABLE_JOBS_THRESHOLD = 20;
    public static Integer SOQL_LIMITS_THRESHOLD = 70;
    public static Integer DML_LIMITS_THRESHOLD = 100;
    //v1.1 end

    public static final Set<String> leadReassignmentExcludeStatus = new Set<String>{'Closed Won'}; //v1.2

    public static final Set<String> invoiceItemTypeAdminFees = new Set<String>{'Admin fee Invoice','Admin Fee'}; //v1.3
    public static final Set<String> invoiceItemTypeOqoodFees = new Set<String>{'Oqood Invoice','Oqood Fee'}; //v1.3
    public static final Set<String> invoiceItemTypeInstallment = new Set<String>{'Installment','Payment plan Invoices'}; //v1.3

    public static final String CLEARANCE_PDF_NOC_TT = 'NOC for Resale';
    public static final String CLEARANCE_PDF_SERVCHARG_TT = 'Service Charges';
    public static final String CLEARANCE_PDF_NOCTD_TT = 'NOC for Title Deed Invoice';
    public static final String CLEARANCE_PDF_NOCPTD_TT = 'NOC for Pre-title deed Invoice';
    public static final String CLEARANCE_PDF_HOI_TT = 'Hand Over Invoice';
    public static final String CLEARANCE_PDF_PPI_TT = 'Payment plan Invoices';

    // Variable for Additon and Deletion of Joint Buyers
    public static Set<String> AllowedProfilesForJB = new Set<String> {'Sales Operation Manager','Sales Operations','Sales Operations Restricted Access','Sales Admin HOD','System Administrator'};

    public static final List<String> CONSTRUCT_UPDT_TO_CUST_EXC_DEAL_STS;
    public static final String Test_Email_Trigger = Label.Test_Email_Trigger;
    public static final String Construction_Update_Email_Display_Name = Label.Construction_Update_Email_Display_Name;

    static {
        CONSTRUCT_UPDT_TO_CUST_EXC_DEAL_STS = Label.Exclude_Deal_Status_For_Construct_Updates_To_Cust.split(',');
    }

    public static final String REJECTION_EVENT_ERROR = 'This inventory REJECTION EVENT is still true. Please make it false or contact the System Administrator.';
    
    //Added by Komal S
    public static Boolean isOracleSyncOn = AppSetting__mdt.getInstance('OracleIntegrationSync').Boolean_Value__c;
    public static String batchName = '';

}