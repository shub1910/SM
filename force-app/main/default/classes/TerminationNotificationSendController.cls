public class TerminationNotificationSendController {

     @AuraEnabled(cacheable=true)
    public static List<Termination_Notices__c> getCustomerUnits() {

        List<Termination_notices__c> lstTerminationCatA = [SELECT Id, Name, Customer_unit__c, Customer_Unit__r.Name,Customer_Unit__r.Account__r.Name,Customer_Unit__r.Account__r.Email_Address_Masked__c,
                                                          Customer_Unit__r.Sales_Booking__r.Name,Dev_Notice_Generation_Date__c,Customer_Unit__r.Outstanding_Installment_Amount__c,
                                                          Customer_Unit__r.Project_Completion__c FROM Termination_notices__c WHERE Record_type_Name__c = 'Category A' AND Developer_Notice_Sent_to_Customer__c = false];

       return lstTerminationCatA;
       /* set<Id> lstTerminationCUIds = new set<Id>();
        for(Termination_notices__c loopvar :lstTerminationCatA)
        {
            lstTerminationCUIds.add(loopvar.Customer_unit__c); 
        }
        
        return [
            SELECT Id, Name, Sales_Booking__r.Name, Account__r.Name, Defaulter_Notice_Generated__c, Outstanding_Amont__c,
            Paid_Amount_Excluding_VAT__c,Outstanding_Installment_Amount__c,Overdue_Percentage__c,
            Paid_Percentage_Excluding_VAT__c,Project_Completion__c,
            Internal_Completion__c, DLD_Fee_Number__c,
            Selling_Price_Number__c, Selling_Price_Inclusive_VAT__c,
            Total_Outstanding__c, Total_Overdue_Percentage__c,
            Total_Paid_Amount_Including_Penalty__c,
            Total_Paid_Percentage__c, 
            (
                SELECT Id, Name,Dev_Notice_Generation_Date__c
                FROM Termination_Notices__r where Record_type_Name__c = 'Category A' AND Developer_Notice_Sent_to_Customer__c = false
            )
            FROM Customer_Unit__c
            WHERE Id IN :lstTerminationCUIds 
            AND sent__c = false  
            AND Sales_Booking__r.Deal_Status__c = 'Sold'
            AND Sales_Booking__r.SPA_Status__c = 'SPA Executed'
            AND Sales_Booking__r.Oqood_Status__c IN ('Completed', 'Submitted to DLD', 'Completed/pending Auditing (with DLD)')
            AND Sales_Booking__r.Booking_Type__c NOT IN ('Resale', 'Management Deal')
            AND (
            Termination_Status__c = NULL
            OR (Termination_Status__c != NULL
            AND Termination_Status__c NOT IN ('Closed Customer Settled', 'Terminated'))
            )
            AND Project_Completion__c >= 100
            AND Outstanding_Installment_Amount__c > 10000
        ];*/
    }
     @AuraEnabled
    public static void uploadFile(String base64, String filename, String recordId, String docType) {
        set<Id> customerUnitIds = new set<Id>();
        Termination_Notices__c loopvar = [SELECT Id, Name, Customer_unit__c FROM Termination_Notices__c WHERE Id = :recordId];
               system.debug('loopvar');
        system.debug(loopvar.Customer_Unit__c);
            String cdId = UploadFileswithStandardDocuController.uploadFile(base64, filename, loopvar.Customer_unit__c, docType);
            //list<ContentVersion> lstCV = [SELECT Id, Title, ContentDocumentId, FirstPublishLocationId FROM ContentVersion WHERE ContentDocumentId = :cdId ];
            //ContentVersionTriggerHandler.linkNoticesToTermination(lstCV);
    }

  @AuraEnabled
    public static void runBatch(list<Id> noticeIds) {
        
        set<Id> customerUnitIds = new set<Id>();
        set<Id> salesBookingIds = new set<Id>();
        for(Termination_Notices__c loopvar : [SELECT Id, Name, Customer_unit__c, Customer_Unit__r.Sales_Booking__c FROM Termination_Notices__c WHERE Id IN :noticeIds]){
                customerUnitIds.add(loopvar.Customer_unit__c);
                salesBookingIds.add(loopvar.Customer_Unit__r.Sales_Booking__c);
        }
        
       
         //  Buyer Validation Logic
       if(!salesBookingIds.isEmpty()) {
        List<Buyer__c> activeBuyers = [
            SELECT Id, Name, Account__c, Account__r.Email_Address__c, Sales_Booking__c 
            FROM Buyer__c 
            WHERE Sales_Booking__c IN :salesBookingIds 
            AND Status__c = 'Active'
        ];

        // Group buyers by Booking ID for specific error messaging (optional)
        if(activeBuyers.isEmpty()) {
            throw new AuraHandledException('Validation Failed: No active buyers found!!.');
        }

        for (Buyer__c buyer : activeBuyers) {
            if (buyer.Account__c == null || String.isBlank(buyer.Account__r.Email_Address__c)) {
                throw new AuraHandledException('Validation Failed: One or more active buyers are missing an Account or Email Address.');
            }
        }
        } else {
            throw new AuraHandledException('Validation Failed: Selected units are not linked to a Sales Booking.');
        }
        
        //

        Email_Notification_Control__mdt emailConfig = [
                SELECT DeveloperName, Restrict_email__c 
                FROM Email_Notification_Control__mdt
                WHERE DeveloperName = 'Termination_Category_A'
                Limit 1
            ];
        if(emailConfig.Restrict_email__c) throw new AuraHandledException('Please enable Email notification to send Email(s)');

        if (customerUnitIds == null || customerUnitIds.isEmpty()) {
            throw new AuraHandledException('No records selected.');
        }

        system.debug('--TerminationNotificationSendController ~ customerUnitIds : ' +customerUnitIds);

        set<Id> SetcustomerunitIds = new set<Id>();
        for(Id loopvar : customerUnitIds)
        {
            SetcustomerunitIds.add(loopvar);
        }
        Database.executeBatch(new CustomerUnitEmailBatch(SetcustomerunitIds, 'TerminationNotification'), 200 );
    }
}