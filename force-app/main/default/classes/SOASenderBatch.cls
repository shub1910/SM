global class SOASenderBatch implements Database.Batchable<SObject>, Database.Stateful{
   
    //set of statuses to exclude for customer unit
    private static final Set<String> excludedStatuses = new Set<String>{'Cancelled','Auto Cancelled','URF Time Out','Rejected','Auto Rejected','Timed Out','Transferred','Proof Of Payment Rejected','KYC Rejected','Token Payment Rejected','Under Cancellation'};
    @TestVisible private Id orgWideEmailId;
     @TestVisible static Blob testPdfBlob;

    @TestVisible
    public void setOrgWideEmailId(Id emailId) {
        this.orgWideEmailId = emailId;
    }

     global SOASenderBatch() {
        if (orgWideEmailId == null) {
            // Query OrgWideEmailAddress only if not injected (normal run)
            OrgWideEmailAddress owEmail = [SELECT Id FROM OrgWideEmailAddress WHERE DisplayName = 'Samana No Reply' LIMIT 1];
            orgWideEmailId = owEmail.Id;
        }
    }
    global Database.QueryLocator start(Database.BatchableContext bc) {
        return Database.getQueryLocator([SELECT Id, Name, Status__c, Send_SOA_Last_Time__c, Sales_Booking__c FROM Customer_Unit__c WHERE Status__c NOT IN :excludedStatuses AND Send_SOA_Last_Time__c = true ]);
    }
    global void execute(Database.BatchableContext bc, List<Customer_Unit__c> scope){
        System.debug('SOASenderBatch.execute started with ' +scope.size() + ' Customer Units');
        //collecting salesbooking Ids from customer units
        Set<Id> salesBookingIds = new Set<Id>();
        for(Customer_Unit__c unit: scope){
            if (unit.Sales_Booking__c != null) {
                salesBookingIds.add(unit.Sales_Booking__c);
            }
        }
        //querying Buyers related to this sales bookings
        List<Buyer__c> buyers = [SELECT Id, name,Email__c, Account__r.Email_Address__c, Sales_Booking__c,Primary_Party__c, Account__c FROM Buyer__c WHERE Sales_Booking__c IN :salesBookingIds AND Primary_Party__c = true AND Account__c != null];
        System.debug('Found ' + buyers.size() + ' Buyers related to Sales Bookings');
        //Mapping sales bookings id to list of buyers
        Map<Id, List<Buyer__c>> salesBookingIdToBuyers = new Map<Id, List<Buyer__c>>();
        for (Buyer__c buyer : buyers) {
            if (!salesBookingIdToBuyers.containsKey(buyer.Sales_Booking__c)) {
                salesBookingIdToBuyers.put(buyer.Sales_Booking__c, new List<Buyer__c>());
            }
            salesBookingIdToBuyers.get(buyer.Sales_Booking__c).add(buyer);
        }
        OrgWideEmailAddress OWEmail = [SELECT Id FROM OrgWideEmailAddress WHERE DisplayName = 'Samana No Reply' LIMIT 1];
        List<Customer_Unit__c> unitsToUpdate = new List<Customer_Unit__c>();
        for (Customer_Unit__c unit : scope) {
            if (unit.Sales_Booking__c == null) {
                continue;
            }
            List<Buyer__c> relatedBuyers = salesBookingIdToBuyers.get(unit.Sales_Booking__c);
            if (relatedBuyers == null || relatedBuyers.isEmpty()) {
                continue;
            }
            for (Buyer__c buyer : relatedBuyers) {
                if (buyer.Email__c != null && buyer.Account__r != null && buyer.Email__c.equalsIgnoreCase(buyer.Account__r.Email_Address__c)){
                    try {
                        System.debug('Preparing to send email for Customer Unit: ' + unit.Id + ', Name: ' + unit.Name + ' to Buyer Email: ' + buyer.Email__c);
                        Blob pdfBlob = generateSOAPdf(unit.Id);
                        sendEmailWithAttachment(buyer.Account__r.Email_Address__c,unit.Name, pdfBlob, OWEmail.Id);
                        System.debug('Email sent successfully to ' + buyer.Email__c + ' for Customer Unit ' + unit.Id);
                        unit.Send_SOA_Last_Time__c = false;
                        unit.SOA_Date__c = System.now();
                        unitsToUpdate.add(unit);
                    }catch(Exception e){
                        System.debug('Error sending SOA for Customer Unit ' + unit.Id + ': ' + e.getMessage());
                        System.debug('Stack trace: ' + e.getStackTraceString());
                    }
                }
            }
        }
        if(!unitsToUpdate.isEmpty()){
            System.debug('Updating ' + unitsToUpdate.size() + ' Customer Units with Send_SOA_Last_Time__c = false and SOA_Date__c');
            update unitsToUpdate;
        }else{
            System.debug('No Customer Units to update');
        }
    }
    global void finish(Database.BatchableContext bc){

    }
    private Blob generateSOAPdf(Id customerUnitId){
        if (testPdfBlob != null) {
            return testPdfBlob;
        }
        PageReference pdfPage = Page.GenerateSOASamana;
        pdfPage.getParameters().put('id', customerUnitId);
        return pdfPage.getContentAsPDF();
    }
    private void sendEmailWithAttachment(String toEmail,String unitName, Blob pdfBlob, Id orgWideEmailId){
        Messaging.EmailFileAttachment attachment = new Messaging.EmailFileAttachment();
        attachment.setFileName(unitName + '_SOA.pdf');
        attachment.setBody(pdfBlob);
        attachment.setContentType('application/pdf');

        Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
        mail.setToAddresses(new String[] { toEmail });
        mail.setOrgWideEmailAddressId(orgWideEmailId);
        mail.setSubject('Statement of Account for ' + unitName);
        //mail.setPlainTextBody('Please find attached the Statement of Account.'+unitName);
        String body = 'Dear Valued Client,\n\n' +
              'Greetings from Samana.\n' +
              'Please find attached the statement of account for ' + unitName + '.\n\n' +
              'Best regards,\n' +
              'Samana Developers';
        mail.setPlainTextBody(body);
        mail.setFileAttachments(new Messaging.EmailFileAttachment[] { attachment });
        //Messaging.sendEmail(new Messaging.SingleEmailMessage[] { mail }); //Disabled_Email_Activity - 01/08/2025
        //List<Messaging.SendEmailResult> results = Messaging.sendEmail(new Messaging.SingleEmailMessage[] { mail }); //Disabled_Email_Activity - 01/08/2025
		List<Messaging.SendEmailResult> results =  new List<Messaging.SendEmailResult>(); // Added Disabled_Email_Activity - 01/08/2025
        
        for (Messaging.SendEmailResult res : results) {
            if (!res.isSuccess()) {
                for (Messaging.SendEmailError err : res.getErrors()) {
                    System.debug('Email failed to send. Error message: ' + err.getMessage());
                    System.debug('Status code: ' + err.getStatusCode());
                    System.debug('Fields: ' + err.getFields());
                }
            }else{
                System.debug('Email sent successfully.');
            }
        }
    }
}