public without sharing class refundHandler {
    
    @InvocableMethod(label='Sync Refund' description='Sync Supplier and Customer information to external system')
    public static void syncSupplierCustomer(List<String> customerRequests) {
        
        Map<String, Object> dataMap = (Map<String, Object>) JSON.deserializeUntyped(customerRequests[0]);
        system.debug('dataMap==>'+dataMap);
        String customerId = (String) dataMap.get('customerId');
        String caseId = (String) dataMap.get('caseId');
        String debitMemoId = (String) dataMap.get('debitMemoId');
        
        
        if(customerRequests != null && !customerRequests.isEmpty()) {
            if(!String.isBlank(caseId)){
                updateReceipts(caseId, debitMemoId);
            }
            List<String> accIds = new List<String>{customerId};
            List<String> caseIds = new List<String>{caseId};
            List<Case> cases = [SELECT Id, AccountId, Refund_Amount__c, Refund_Type__c,Existing_Customer_Unit__c,Existing_Customer_Unit__r.Sales_Booking__c,
           Existing_Customer_Unit__r.Sales_Booking__r.Project__r.Operating_Unit__r.Name,
           Existing_Customer_Unit__r.Sales_Booking__r.Project__r.Operating_Unit__r.Legal_Entity_Name__c,
           EOI__c,EOI__r.Project__r.Operating_Unit__r.Name,EOI__r.Project__r.Operating_Unit__r.Legal_Entity_Name__c  FROM Case WHERE Id IN :caseIds];
            List<AP_Invoice__c> apInvoices = new List<AP_Invoice__c>();
            System.debug('cases ==>'+ JSON.serialize(cases));
            // APCommissionHandler.CaseAccountSyncCallout(cases);
            Map<Id, Id> caseAccountIdLst = new Map<id,id>();
            for(Case cse: cases) {
                if(cse.AccountId != null) {
                    caseAccountIdLst.put(cse.Id, cse.AccountId);
                    AP_Invoice__c apinv = new AP_Invoice__c(
                        Invoice_Type__c = 'Customer Refund',
                        is_FGR__c = false,
                        Invoice_Description__c = 'AP Invoice for Refund: '+cse.Refund_Type__c,
                        Customer_Unit__c = cse.Existing_Customer_Unit__c,
                        Sales_Booking__c = cse.Existing_Customer_Unit__r.Sales_Booking__c,
                        EOI__c = cse.EOI__c,
                        Due_Amount__c = cse.Refund_Amount__c,
                        Billing_Date__c = Date.today(),
                        Invoice_Category__c = 'Actual',
                        Case__c = cse.Id,
                        GL_Date__c = Date.today(),                      
                        // Added by Vikas 24/02/2026 Start
                        Account__c = cse.AccountId,
                        Business_Unit__c = cse.Existing_Customer_Unit__c != NULL ? 
                                            cse.Existing_Customer_Unit__r.Sales_Booking__r?.Project__r?.Operating_Unit__r?.Name :
                                            cse.EOI__r.Project__r?.Operating_Unit__r?.Name,
                        Legal_Entity__c = cse.Existing_Customer_Unit__c != null ? 
                                            cse.Existing_Customer_Unit__r.Sales_Booking__r?.Project__r?.Operating_Unit__r?.Legal_Entity_Name__c :
                                            cse.EOI__r?.Project__r?.Operating_Unit__r?.Legal_Entity_Name__c,
                        Refund_Amount__c = cse.Refund_Amount__c,
                        Sync_AP_Invoive_to_Oracle__c = true
                        /*Invoice_Date__c = Date.today(),
                        Accounting_Date__c = Date.today()*/
                        // Added by Vikas 24/02/2026 End
                        
                    );
                    apInvoices.add(apinv);
                }
            }
            if(!apInvoices.isEmpty()){
                INSERT apInvoices;
            }
            System.debug('caseAccountIdLst ==>'+ JSON.serialize(caseAccountIdLst));
           /* if (!caseAccountIdLst.keySet().isEmpty()) {
                ID jobID = System.enqueueJob(new APCommissionHandler(CaseAccountIdLst,'Account'));
                System.debug('jobID ==>'+ jobID);
            }*/
            System.debug('APCommissionHandler call ended ==>');
            /*if (!accIds.isEmpty()) {
            OracleCalloutController.syncCustomerToAPSupplier(caseIds);
            }
            if (!caseIds.isEmpty()) {
            OracleCalloutController.syncSRDetailsToAPInvoice(caseIds);
            }*/
        }
    }
    public static void updateReceipts(String caseId, String debitMemoId) {
        if (caseId == null || String.isBlank(caseId)) return;
        
        try {
            
            Case caseObj = [SELECT Id, JSON_Data__c FROM Case WHERE Id = :caseId LIMIT 1];
            
            if (String.isBlank(caseObj.JSON_Data__c)) return;
            
            System.debug('caseObj.JSON_Data__c ==> ' + caseObj.JSON_Data__c);
            List<Object> rawList = (List<Object>) JSON.deserializeUntyped(caseObj.JSON_Data__c);
            Set<Id> receiptIds = new Set<Id>();
            Set<Id> creditIds = new Set<Id>();
            List<Receipt__c> receiptsList = new List<Receipt__c>();
            List<Credit_Memo__c> cmList = new List<Credit_Memo__c>();
            List<Transaction__c> transactionRecords = new List<Transaction__c>();
            for (Object item : rawList) {
                Map<String, Object> receipt = (Map<String, Object>) item;
                if (receipt.containsKey('Id')) {
                    receiptIds.add((String) receipt.get('Id'));
                }
                if (receipt.containsKey('CreditMemoId')) {
                    creditIds.add((String) receipt.get('CreditMemoId'));
                }
            }
            Map<Id,Receipt__c> receiptsMap = new Map<Id,Receipt__c>([SELECT Id, Unapplied_Amount__c, Refund_Amount__c FROM Receipt__c WHERE Id IN: receiptIds]);
            Map<Id,Credit_Memo__c> cmMap = new Map<Id,Credit_Memo__c>([SELECT Id, Fund_Transfer_Amount__c,Refund_Amount__c FROM Credit_Memo__c WHERE Id IN: creditIds]); //Refund_Amount__c added in query by Komal S
            for (Object item2 : rawList) {
                Map<String, Object> receipt2 = (Map<String, Object>) item2;
                
                    
                    Object amount = receipt2.get('refundAmount');
                    String recId = (String) receipt2.get('Id');
                    String creditMemoId = (String) receipt2.get('CreditMemoId');
                    if (receipt2.containsKey('Id') && receipt2.containsKey('refundAmount')) {
                        
                        if (amount != null) {
                            Decimal refundAmount = receiptsMap.get((String) receipt2.get('Id')).Refund_Amount__c != null ? receiptsMap.get((String) receipt2.get('Id')).Refund_Amount__c : 0;
                            Receipt__c rcpt = new Receipt__c();
                            rcpt.Id = (String) receipt2.get('Id');
                            rcpt.Refund_Amount__c = refundAmount + Decimal.valueOf(String.valueOf(amount));
                            rcpt.Amount_Refunded_Date__c = System.today();
                            receiptsList.add(rcpt);
                        }
                    }
                    if (receipt2.containsKey('CreditMemoId') && receipt2.containsKey('refundAmount')) {
                        if (amount != null) {
                            Decimal holdAmount = cmMap.get((String) receipt2.get('CreditMemoId')).Refund_Amount__c != null ? cmMap.get((String) receipt2.get('CreditMemoId')).Refund_Amount__c: 0; //Refund_Amount__c changes done by Komal S
                            Credit_Memo__c cm = new Credit_Memo__c();
                            cm.Id = (String) receipt2.get('CreditMemoId');
                            cm.Refund_Amount__c = holdAmount + Decimal.valueOf(String.valueOf(amount)); //Refund_Amount__c changes done by Komal S
                            cmList.add(cm);
                        }
                    }

                    Transaction__c tc = new Transaction__c();
                    tc.Receipt__c = !String.isBlank(recId) ? (String) receipt2.get('Id') : null;
                    tc.Credit_Memo__c = !String.isBlank(creditMemoId) ? (String) receipt2.get('CreditMemoId') : null;
                    if (amount != null) {
                        tc.Amount_Number__c = Decimal.valueOf(String.valueOf(amount));
                    }
                    if(!String.isBlank(debitMemoId)){
                        tc.Debit_Memo__c = debitMemoId;
                    }
                tc.GL_Date__c = System.today();
                tc.Trnasaction_Date__c = System.today();
                tc.Type__c = 'Refund';
                transactionRecords.add(tc);
            }
            if(!receiptsList.isEmpty()){
                System.debug('Updated==>' + receiptsList + ' receiptsList.');
                UPDATE receiptsList;
                
            }
            if(!transactionRecords.isEmpty()){
                INSERT transactionRecords;
                System.debug('INSERTED ' + transactionRecords + ' transactionRecords.');
            }
            if(!cmList.isEmpty()){
                UPDATE cmList;
            }
            
        } catch (Exception ex) {
            System.debug('Error while updating receipts: ' + ex.getMessage());
            throw new AuraHandledException('Error while updating receipts: ' + ex.getMessage());
        }
    }


    // @InvocableMethod(label='Sync Refund' description='Sync Supplier and Customer information to external system')
    // public static List<String> syncSupplierCustomer(List<String> customerRequests) {
        
    //     Map<String, Object> dataMap = (Map<String, Object>) JSON.deserializeUntyped(customerRequests[0]);
    //     system.debug('dataMap==>'+dataMap);
    //     String customerId = (String) dataMap.get('customerId');
    //     String caseId = (String) dataMap.get('caseId');
    //     String debitMemoId = (String) dataMap.get('debitMemoId');
    //     List<String> messages = new List<String>();
    //     String message = 'Success';
        
        
    //     if(customerRequests != null && !customerRequests.isEmpty()) {
    //         if(!String.isBlank(caseId)){
    //          messages = updateReceipts(caseId, debitMemoId);
    //         }
    //         List<String> accIds = new List<String>{customerId};
    //         List<String> caseIds = new List<String>{caseId};
    //         List<Case> cases = [SELECT Id, AccountId, Refund_Amount__c,EOI__c, Refund_Type__c, Existing_Customer_Unit__c, Existing_Customer_Unit__r.Sales_Booking__c  FROM Case WHERE Id IN :caseIds];
    //         List<AP_Invoice__c> apInvoices = new List<AP_Invoice__c>();
    //         System.debug('cases ==>'+ JSON.serialize(cases));
    //         // APCommissionHandler.CaseAccountSyncCallout(cases);
    //         Map<Id, Id> caseAccountIdLst = new Map<id,id>();
    //         for(Case cse: cases) {
    //             if(cse.AccountId != null) {
    //                 caseAccountIdLst.put(cse.Id, cse.AccountId);
    //                 AP_Invoice__c apinv = new AP_Invoice__c(
    //                     Invoice_Type__c = 'Customer Refund',
    //                     is_FGR__c = false,
    //                     Invoice_Description__c = 'AP Invoice for Refund: '+cse.Refund_Type__c,
    //                     Customer_Unit__c = cse.Existing_Customer_Unit__c,
    //                     Sales_Booking__c = cse.Existing_Customer_Unit__r.Sales_Booking__c,
    //                     EOI__c = cse.EOI__c,
    //                     Due_Amount__c = cse.Refund_Amount__c,
    //                     Billing_Date__c = Date.today(),
    //                     Invoice_Category__c = 'Actual',
    //                     Case__c = cse.Id
    //                 );
    //                 apInvoices.add(apinv);
    //             }
    //         }
    //         if(!apInvoices.isEmpty()){
    //             INSERT apInvoices;
    //         }
    //         System.debug('caseAccountIdLst ==>'+ JSON.serialize(caseAccountIdLst));
    //         if (!caseAccountIdLst.keySet().isEmpty()) {
    //             ID jobID = System.enqueueJob(new APCommissionHandler(CaseAccountIdLst,'Account'));
    //             System.debug('jobID ==>'+ jobID);
    //             messages.add(message);
    //         }
    //         System.debug('APCommissionHandler call ended ==>');
    //         /*if (!accIds.isEmpty()) {
    //         OracleCalloutController.syncCustomerToAPSupplier(caseIds);
    //         }
    //         if (!caseIds.isEmpty()) {
    //         OracleCalloutController.syncSRDetailsToAPInvoice(caseIds);
    //         }*/
    //     }
    //     return messages;
    // }
    // public static List<String> updateReceipts(String caseId, String debitMemoId) {
    //     List<String> messages = new List<String>();
    //     String message = 'Success';
    //     if (caseId != null && String.isNotBlank(caseId)){
        
    //         try {
                
    //             Case caseObj = [SELECT Id, JSON_Data__c FROM Case WHERE Id = :caseId LIMIT 1];
                
    //             if (!String.isBlank(caseObj.JSON_Data__c)){
                
    //                 System.debug('caseObj.JSON_Data__c ==> ' + caseObj.JSON_Data__c);
    //                 List<Object> rawList = (List<Object>) JSON.deserializeUntyped(caseObj.JSON_Data__c);
    //                 Set<Id> receiptIds = new Set<Id>();
    //                 Set<Id> creditIds = new Set<Id>();
    //                 List<Receipt__c> receiptsList = new List<Receipt__c>();
    //                 List<Credit_Memo__c> cmList = new List<Credit_Memo__c>();
    //                 List<Transaction__c> transactionRecords = new List<Transaction__c>();
    //                 for (Object item : rawList) {
    //                     Map<String, Object> receipt = (Map<String, Object>) item;
    //                     if (receipt.containsKey('Id')) {
    //                         receiptIds.add((String) receipt.get('Id'));
    //                     }
    //                     if (receipt.containsKey('CreditMemoId')) {
    //                         creditIds.add((String) receipt.get('CreditMemoId'));
    //                     }
    //                 }
    //                 Map<Id,Receipt__c> receiptsMap = new Map<Id,Receipt__c>([SELECT Id, Unapplied_Amount__c, Refund_Amount__c FROM Receipt__c WHERE Id IN: receiptIds]);
    //                 Map<Id,Credit_Memo__c> cmMap = new Map<Id,Credit_Memo__c>([SELECT Id, Fund_Transfer_Amount__c FROM Credit_Memo__c WHERE Id IN: creditIds]);
    //                 for (Object item2 : rawList) {
    //                     Map<String, Object> receipt2 = (Map<String, Object>) item2;
                        
                            
    //                         Object amount = receipt2.get('refundAmount');
    //                         String recId = (String) receipt2.get('Id');
    //                         String creditMemoId = (String) receipt2.get('CreditMemoId');
    //                         if (receipt2.containsKey('Id') && receipt2.containsKey('refundAmount')) {
                                
    //                             if (amount != null) {
    //                                 Decimal refundAmount = receiptsMap.get((String) receipt2.get('Id')).Refund_Amount__c != null ? receiptsMap.get((String) receipt2.get('Id')).Refund_Amount__c : 0;
    //                                 if (Decimal.valueOf(String.valueOf(amount)) > receiptsMap.get(recId).Unapplied_Amount__c) {
    //                                         message = 'Insufficient Funds for Receipt ' + receiptsMap.get(recId).Name;
    //                                         messages.add(message);
    //                                         return messages;
    //                                     }
    //                                 Receipt__c rcpt = new Receipt__c();
    //                                 rcpt.Id = (String) receipt2.get('Id');
    //                                 rcpt.Refund_Amount__c = refundAmount + Decimal.valueOf(String.valueOf(amount));
    //                                 rcpt.Amount_Refunded_Date__c = System.today();
    //                                 receiptsList.add(rcpt);
    //                             }
    //                         }
    //                         if (receipt2.containsKey('CreditMemoId') && receipt2.containsKey('refundAmount')) {
    //                             if (amount != null) {
    //                                 Decimal holdAmount = cmMap.get((String) receipt2.get('CreditMemoId')).Fund_Transfer_Amount__c != null ? cmMap.get((String) receipt2.get('CreditMemoId')).Fund_Transfer_Amount__c : 0;
    //                                 if (Decimal.valueOf(String.valueOf(amount)) > cmMap.get(creditMemoId).Unapplied_Amount__c) {
    //                                         message = 'Insufficient Funds for Credit Memo ' + cmMap.get(creditMemoId).Name;
    //                                         messages.add(message);
    //                                         return messages;
    //                                     }
    //                                 Credit_Memo__c cm = new Credit_Memo__c();
    //                                 cm.Id = (String) receipt2.get('CreditMemoId');
    //                                 cm.Fund_Transfer_Amount__c = holdAmount + Decimal.valueOf(String.valueOf(amount));
    //                                 cmList.add(cm);
    //                             }
    //                         }

    //                         Transaction__c tc = new Transaction__c();
    //                         tc.Receipt__c = !String.isBlank(recId) ? (String) receipt2.get('Id') : null;
    //                         tc.Credit_Memo__c = !String.isBlank(creditMemoId) ? (String) receipt2.get('CreditMemoId') : null;
    //                         if (amount != null) {
    //                             tc.Amount_Number__c = Decimal.valueOf(String.valueOf(amount));
    //                         }
    //                         if(!String.isBlank(debitMemoId)){
    //                             tc.Debit_Memo__c = debitMemoId;
    //                         }
    //                     tc.GL_Date__c = System.today();
    //                     tc.Trnasaction_Date__c = System.today();
    //                     tc.Type__c = 'Refund';
    //                     transactionRecords.add(tc);
    //                 }
    //                 if(!receiptsList.isEmpty()){
    //                     System.debug('Updated==>' + receiptsList + ' receiptsList.');
    //                     UPDATE receiptsList;
                        
    //                 }
    //                 if(!transactionRecords.isEmpty()){
    //                     INSERT transactionRecords;
    //                     System.debug('INSERTED ' + transactionRecords + ' transactionRecords.');
    //                 }
    //                 if(!cmList.isEmpty()){
    //                     UPDATE cmList;
    //                 }
    //             }
    //             messages.add(message);
    //             return messages;
                
    //         } catch (Exception ex) {
    //             System.debug('Error while updating receipts: ' + ex.getMessage());
    //             messages.add('Error: ' + ex.getMessage());
    //             return messages;
    //         }
    //     }
    //     messages.add('No data provided');
    //     return messages;
    // }
    
    public class CustomerRequest {
        @InvocableVariable(required=true)
        public Id customerId;
        @InvocableVariable(required=true)
        public Id caseId;
        @InvocableVariable(required=true)
        public Id debitMemoId;
    }
}