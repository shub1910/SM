public without sharing class TerminateUnitController {
    
    @AuraEnabled(cacheable=true)
    public static Id getSalesBookingId(Id milestoneId) {
        
        system.debug('--milestoneId : ' +milestoneId);
        Termination_Milestone__c tm = [ SELECT Id, Termination_Notice__r.Sales_Booking__c FROM Termination_Milestone__c WHERE Id = :milestoneId LIMIT 1 ];
        return tm.Termination_Notice__r.Sales_Booking__c; 
    }
    
    @AuraEnabled(Cacheable=true)
    public static List <Customer_Unit__c> getCustomerUnits(string salesBookingId) {
        Id bookingId = getSalesBookingId(salesBookingId);
        List<Customer_Unit__c> units = [Select Id,Name,Status__c,Cancellation_Reason__c,Cancellation_Date__c from Customer_Unit__c where Sales_Booking__r.Id =: bookingId AND Status__c != 'Cancelled'];
        return units;
    }

    @AuraEnabled(Cacheable=true)
    public static List <Customer_Unit__c> getCustomerUnitsfromBooking(string salesBookingId) {
        Id bookingId = getSalesBookingId(salesBookingId);
        List<Customer_Unit__c> units = [Select Id,Name,Status__c,Cancellation_Reason__c,Cancellation_Date__c from Customer_Unit__c where Sales_Booking__r.Id =: bookingId];
        return units;
    }
    
    @AuraEnabled
    public static string updateCustomerUnits(List<Customer_Unit__c> units, string salesBookingId, boolean fullCancellation) {
        set<Id> unitIds = new set<Id>();
        set<Id> inventoryIds = new Set<id>(); 
        string listofUnitsName; 
        System.debug('units ::::'+units);
        string result = '';
        try{
            Id bookingId = getSalesBookingId(salesbookingId);
            for(Customer_Unit__c unit: units) {
                unit.Prior_Status__c = unit.Status__c;
                unit.Status__c = 'Cancelled';
                unit.Termination_Status__c = 'Terminated';
                unit.Cancellation_Date__c = Date.today();
                if(unit.Id !=null) {
                    unitIds.add(unit.Id);
                }
            }
            if(units != null && !units.isEmpty()){
                update units;  
            }

            //
            list<Termination_Notices__c> lstNoticeMilestone = [SELECT Id, Name, Termination_Status__c, customer_unit__c FROM Termination_Notices__c WHERE Customer_unit__c IN :units AND Termination_Status__c = 'Final Termination' ];

            list<Termination_Notices__c> lstNoticesToUpdate = new list<Termination_Notices__c>();
            for (Termination_Notices__c loopvar : lstNoticeMilestone) {
                    
                    checkAndTerminate(loopvar.customer_unit__c);
                    loopvar.Termination_Status__c = 'Terminated';
                    lstNoticesToUpdate.add(loopvar);
                }
            
            if(lstNoticesToUpdate.size() > 0) update lstNoticesToUpdate;
            System.debug('--updateRelatedRecords ~ lstNoticesToUpdate : ' +lstNoticesToUpdate);
            //

            for(Customer_Unit__c unit :[SELECT Id, Name, Inventory__c FROM Customer_Unit__c WHERE Id IN:unitIds]){
                if(unit.Inventory__c != null)
                    inventoryIds.add(unit.Inventory__c);
                if(listofUnitsName == '' || listofUnitsName == null){
                    listofUnitsName = listofUnitsName+unit.Name;
                } else {
                    listofUnitsName = listofUnitsName+','+unit.Name;
                }
            }
            List<Inventory__c> inventoriesToUpdate = [SELECT id, prior_inv_status__c,prior_status_Cancellation__c,Inventory_Status__c from Inventory__c where Id IN:inventoryIds];
            System.debug('inventoriesToUpdate : '+inventoriesToUpdate);
            for(Inventory__c inventory :inventoriesToUpdate){
                inventory.prior_status_Cancellation__c = inventory.Inventory_Status__c;
                inventory.Inventory_Status__c = 'Cancelled Bin';
                inventory.Cancellation_DueDateTime__c = calculateDueDate();
            }
            
            if(inventoriesToUpdate != null && !inventoriesToUpdate.isEmpty()){
                update inventoriesToUpdate;
            }
            
            if(fullCancellation) {
                List<Task> tasks = [SELECT Id,Cancelled__c, Status, whatId, OwnerId, owner.name FROM Task WHERE whatId =:bookingId AND Status = 'Open'];
                if(tasks != null && !tasks.isEmpty())
                    for(Task task:tasks){
                        task.Prior_owner_Id__c = task.ownerId;
                        task.Cancelled__c = true;
                        task.Status = 'Auto Rejected';
                        task.Rejection_Reason__c = 'Rejeceted due to Booking Cancellation';
                    }
                UPDATE tasks;
            }
            
            List<Invoice__c> invoices;
            List<Debit_Memo__c> debitMemoList = new List<Debit_Memo__c>();
            if(fullCancellation) {
                invoices = [SELECT Id, Oracle_Invoice__c, Cancelled__c, Sync_Invoice_for_cancellation__c FROM Invoice__c WHERE Sales_Booking__c =:bookingId];
                debitMemoList = [SELECT Id, canceled_on_SB_cancellation__c FROM Debit_Memo__c WHERE (Customer_Unit__r.Sales_Booking__c =: bookingId OR Sales_Booking__c =: bookingId) AND Debit_Memo_Type__c LIKE '%Penalty%'];
                for(Invoice__c invoice:invoices){
                    invoice.canceled_on_SB_cancellation__c=false;
                }
            } else {
                //invoices = [select Id,Oracle_Invoice__c,Cancelled__c,Sync_Invoice_for_cancellation__c from Invoice__c where Invoice_Status__c != 'Paid' AND Invoice_Status__c != 'Partially Paid' AND Sales_Booking__c =:bookingId AND Customer_Unit__c IN:unitIds];
            }
            if(invoices != null && !invoices.isEmpty()){
                for(Invoice__c invoice:invoices){
                    if(invoice.Cancelled__c != true){
                        invoice.Cancelled__c = true;
                        invoice.canceled_on_SB_cancellation__c=true;
                        if(invoice.Oracle_Invoice__c != '' && invoice.Oracle_Invoice__c != null){
                            invoice.Sync_Invoice_for_cancellation__c = true;
                        } 
                        else{
                            invoice.Sync_Invoice_for_cancellation__c = false;
                        }
                    }
                }
                UPDATE invoices;
                
                List<Transaction__c> lsttrn = UnapplyTransactions.getPositiveTransactionsForInvoices(invoices);
                UnapplyTransactions.unapplyReceiptTransactions(lsttrn);
            }
            if(!debitMemoList.isEmpty()){
                for(Debit_Memo__c db:debitMemoList){
                    db.canceled_on_SB_cancellation__c = true;
                }
                UPDATE debitMemoList;
            }
            
            List<Selected_Payment_Plan__c> unitPaymentPlans = [Select Id,Is_Active__c,Payment_Plan__c, Customer_Unit__c from Selected_Payment_Plan__c where Customer_Unit__c IN:units];
            if(unitPaymentPlans != null && !unitPaymentPlans.isEmpty()){
                for(Selected_Payment_Plan__c unitpaymentPlan:unitPaymentPlans){
                    unitpaymentPlan.Is_Active__c = false;
                }
                UPDATE unitPaymentPlans;
            }
            result = 'success';
            
            callVoidEnvelope(unitIds, 'SPA');
        }catch(Exception e) {
            System.debug('Error Occurred::: '+e.getMessage());
            System.debug('Error Occurred::: Line Number ::: '+e.getLineNumber());
            result = 'error';
            throw new AuraHandledException(e.getMessage());
        }
        return result;
    }
    
    
    public static Boolean checkAndTerminate(Id CuId) {

        Set<String> requiredDocs = new Set<String>{ 'Additional Document', 'Defaulter Notice', 'NOC with Newspaper', 'Other Documents', 'Refund - Manager Cheque', 'SOA', 'DLD Termination Notice', 'Default Notice', 'Remedy Notice' };

        List<ContentDocumentLink> cdlList = [
            SELECT ContentDocument.Title
            FROM ContentDocumentLink
            WHERE LinkedEntityId = :CuId
        ];

        Set<String> existingDocs = new Set<String>();
        for (ContentDocumentLink cdl : cdlList) {
            existingDocs.add(cdl.ContentDocument.Title);
        }

        if (existingDocs.containsAll(requiredDocs)) {
           return TRUE;
        }

         return FALSE;
    }

    public static void callVoidEnvelope(Set<Id> cuIdSet, String documentType) {
        try {
            if(!cuIdSet.isEmpty() && documentType == 'SPA') {
                List<dfsle__EnvelopeStatus__c> envelopeStatus = [SELECT Id, Customer_Unit__c, Customer_Unit__r.Inventory__r.By_Pass_SPA_Voiding__c, dfsle__DocuSignId__c FROM dfsle__EnvelopeStatus__c WHERE Customer_Unit__c IN:cuIdSet AND Docusign_Envelope__r.dfsle__EmailSubject__c like '%Sign Your Sales and Purchase Agreement%' AND dfsle__Status__c NOT IN ('Voided','Completed')];
                for(dfsle__EnvelopeStatus__c es :envelopeStatus) {
                    if(!es.Customer_Unit__r.Inventory__r.By_Pass_SPA_Voiding__c) {
                        voidEnvelopes(es.dfsle__DocuSignId__c, 'Envelope Voided Due to Booking Cancellation');
                    }
                }
            }
        } catch (Exception e) {
            System.debug('Error voiding DocuSign envelope: ' + e.getMessage() +  ' Stack Trace: ' + e.getStackTraceString());
        }
    }
    
    @future(callout=true)
    public static void voidEnvelopes(String envelopeId, String voidReason) {
        dfsle.UUID envelopeUUID = dfsle.UUID.parse(envelopeId);
        dfsle.StatusService.voidEnvelope(envelopeUUID, voidReason);
    }
    
    @AuraEnabled
    public static string updateSalesBookingasCancelled(string salesbookingId, string CancellationReason, String rejectionReasons){
        string result = '';
        try {
            
            Id bookingId = getSalesBookingId(salesbookingId);
            Sales_Booking__c currentBooking = [SELECT Id, Deal_Status__c,Inventory__c,Cancellation_Date__c FROM Sales_Booking__c WHERE Id = :bookingId LIMIT 1];
            Set<String> cancellationNotAllowedStatuses = new Set<String>{'KYC Rejected', 'Token Payment Rejected', 'Auto Rejected', 'Auto Cancelled', 'Rejected', 'URF Time Out'};
                if(cancellationNotAllowedStatuses.contains(currentBooking.Deal_Status__c)) {
                    throw new AuraHandledException('Booking cannot be cancelled. Current status "' +currentBooking.Deal_Status__c + '" does not allow cancellation.');
                }
            Inventory__c inventoryObj = new Inventory__c();
            
            Sales_Booking__c booking = new Sales_Booking__c();
            booking.Id = bookingId;       
            booking.Prior_Status__c = currentBooking.Deal_Status__c;
            booking.Cancellation_Date__c = System.today();
            booking.Deal_Status__c = 'DLD Termination Completed';
            booking.Cancellation_Rejection_Reason__c = rejectionReasons;
            booking.Cancellation_Reason__c = CancellationReason;
            if(booking != null){
                update booking;
            }
            System.debug('salesbookingId : '+bookingId);
            updateCustomerUnits(getCustomerUnitsfromBooking(bookingId),bookingId,true);
            result = 'success';
        } catch(Exception e){
            System.debug('Error Occurred::: '+e.getMessage());
            System.debug('Error Occurred::: Line Number '+e.getLineNumber());
            result = 'error';
            throw new AuraHandledException(e.getMessage());
        }
        return result; 
    }
    
    @AuraEnabled
    public static String uploadCancelledDocument(String ContentVersionId, String fileName,string fileType,String recordId) {
        System.debug('uploadOtherData called ');
        String result = '';
        try {
            Map<String, Document__c> documentInsertMap = new Map<String, Document__c>();
            Map<String, contentVersion> documentFileInsertMap = new Map<String, contentVersion>();
            Id bookingId = getSalesBookingId(recordId);
            
            Document__c doc = new Document__c();
            doc.Document_Type__c = 'Cancellation';
            doc.Sales_Booking__c = bookingId;
            doc.FileExtension__c = fileType;
            doc.File_Name__c = fileName;
            insert doc;
            
            Document__c documentRec = [SELECT Id, Name,Document_type__c FROM Document__c WHERE Id =: doc.Id];
            documentInsertMap.put(documentRec.Name, documentRec);
            
            ContentVersion cv = new ContentVersion();
            cv.Title = fileName;
            cv.PathOnClient = fileName;
            cv.VersionData = DocumentListUploadFileController.getContentVersionBlob(ContentVersionId);//EncodingUtil.base64Decode(fileBlob);
            cv.IsMajorVersion = true;
            documentFileInsertMap.put(documentRec.Name, cv);
            DocumentListUploadFileController.insertfileData(documentFileInsertMap, documentInsertMap,documentRec.Document_Type__c,fileType,documentRec.Id, bookingId);
            result = 'Success - Documents with File created successfully';
            
        } catch(Exception ex) {
            result = 'Error : '+ex.getMessage();
        }
        return result;
    }
    
    public static string getSalesBookingId(string salesbookingId){
        Id bookingId;
        System.debug('bookingId==>'+salesBookingId);
        Schema.SObjectType sobjectType = Id.valueOf(salesBookingId).getSObjectType();
        String sobjectName = sobjectType.getDescribe().getName();
        if(sobjectName == 'Case'){
            Case cs = [SELECT Id, Existing_Customer_Unit__r.Sales_Booking__c, Sales_Booking__c FROM Case WHERE Id =: salesBookingId];
            bookingId = cs?.Sales_Booking__c != null ? cs.Sales_Booking__c : cs.Existing_Customer_Unit__r.Sales_Booking__c;
        } else {
            bookingId = salesBookingId;
        }
        return bookingId;
    }
    
    @AuraEnabled
    public static String updateCaseWithCancellation(Id caseId, String remarks) {
        try {
            Case caseRecord = new Case(
                Id = caseId,
                Status = 'Cancelled',
                Remarks__c = remarks
            );
            update caseRecord;
            return 'success';
        } catch(Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
    
    public static DateTime calculateDueDate() {
        BusinessHours bh = [SELECT Id FROM BusinessHours WHERE Name = 'UAE Business Hours'];
        Integer dueHours = Integer.valueOf(System.Label.CancellationDue_Hours);
        DateTime startDate = DateTime.now();
        DateTime dueDate = BusinessHours.add(bh.Id, startDate, (dueHours * 60 * 60 * 1000));
        return dueDate;
    }
}