public without sharing class ReinstateSalesBookingController {
    
    @AuraEnabled(cacheable=true)
    public static Sales_Booking__c getSalesBookingDetails(String salesBookingId) {
        Id bookingId = getSalesBookingId(salesBookingId);
        Sales_Booking__c booking = [SELECT Id, Name, Deal_Status__c, Cancellation_Reason__c, Cancellation_Date__c, Inventory__r.Id, Inventory__r.Inventory_Status__c FROM Sales_Booking__c WHERE Id = :bookingId];
        return booking;
    }
    
    @AuraEnabled(cacheable=true)
    public static List<String> getReasonPicklistValues() {
        List<String> options = new List<String>();
        Schema.DescribeFieldResult fieldResult = Sales_Booking__c.Reinstatement_Reason__c.getDescribe();
        List<Schema.PicklistEntry> picklistValues = fieldResult.getPicklistValues();
        
        for(Schema.PicklistEntry entry : picklistValues) {
            if(entry.isActive()) {
                options.add(entry.getValue());
            }
        }
        return options;
    }
    
    public static String getSalesBookingId(String salesbookingId) {
        Id bookingId;
        Schema.SObjectType sObjectType = Id.valueOf(salesbookingId).getSObjectType();
        String sobjectName = sObjectType.getDescribe().getName();
        if(sobjectName == 'Case') {
            Case cs = [SELECT Id, Existing_Customer_Unit__r.Sales_Booking__c, Sales_Booking__c FROM Case WHERE Id = :salesbookingId];
            bookingId = cs?.Sales_Booking__c != null ? cs.Sales_Booking__c : cs.Existing_Customer_Unit__r.Sales_Booking__c;
        } else {
            bookingId = salesbookingId;
        }
        return bookingId;
    }
    
    public static void restoreTasksForReinstatement(Id salesBookingId) {
        List<Task> tasksToRestore = [SELECT Id, Subject, Status, Cancelled__c, OwnerId, Due_Date__c,
                                         Prior_Owner__c, Prior_owner_Id__c, owner.name, WhatId ,RecordTypeId, Task_Type__c
                                         FROM Task 
                                         WHERE WhatId = :salesBookingId 
                                         AND (
                                             (Cancelled__c = true AND Prior_owner_Id__c != null) 
                                             OR 
                                             (Subject = 'Compliance Verification By Audit' AND Status = 'Rejected')
                                         )];
            System.debug('Task List: ' + tasksToRestore.size());
            
            List<Task> tasksToUpdate = new List<Task>();
            List<Task> tasksToInsert = new List<Task>();

            Boolean complianceTaskCloned = false;

            if(tasksToRestore != null && !tasksToRestore.isEmpty()) {
                for(Task objTask : tasksToRestore) {
                    if (objTask.Subject == 'Compliance Verification By Audit' && objTask.Status == 'Rejected') {
                        if (!complianceTaskCloned) {
                            Task newTask = objTask.clone(false, true, false, false);
                            newTask.Status = 'Open';
                            newTask.Due_Date__c = system.now().addDays(1);
                            tasksToInsert.add(newTask);
                            complianceTaskCloned = true;
                        }
                    } else {
                        objTask.Cancelled__c = false;
                        system.debug('previous owner'+objTask.Prior_owner_Id__c);
                        objTask.Status = 'Open';
                        objTask.Due_Date__c = system.now().addDays(1); 
                        if(objTask.Prior_owner_Id__c != null) {
                            objTask.OwnerId = objTask.Prior_owner_Id__c;
                        }
                        tasksToUpdate.add(objTask);
                    }
                }
                
                if (!tasksToUpdate.isEmpty()) {
                    update tasksToUpdate;
                }
                if (!tasksToInsert.isEmpty()) {
                    insert tasksToInsert;
                }
            }

    }
    
    @AuraEnabled
    public static String reinstateSalesBooking(String salesBookingId, String reinstatementReason, List<Map<String, Object>> fileData, Boolean createInvoices) {
        String result = '';
        Savepoint sp = Database.setSavepoint();
        try {
            Id bookingId = getSalesBookingId(salesBookingId);
            Sales_Booking__c booking = [SELECT Id, Deal_Status__c, Prior_Status__c, ReinstatementFlag__c, Reinstatement_Reason__c, Inventory__c, Reinstatement_DateTime__c, Reinstatement_Count__c FROM Sales_Booking__c WHERE Id = :bookingId];
            if(booking.Inventory__c == null) {
                throw new AuraHandledException('No inventory associated with this booking');
            }
            Inventory__c inventory = [SELECT Id, Inventory_Status__c, prior_inv_status__c,prior_status_Cancellation__c FROM Inventory__c WHERE Id = :booking.Inventory__c];
            Set<String> reinstatementAllowedStatuses = new Set<String>{'KYC Rejected', 'Token Payment Rejected', 'Auto Rejected', 'Auto Cancelled', 'Rejected', 'AML Rejected'};
                
                Boolean canreinstate = ((booking.Deal_Status__c == 'Cancelled' && inventory.Inventory_Status__c == 'Cancelled Bin') || reinstatementAllowedStatuses.contains(booking.Deal_Status__c));
            
            if(canreinstate) {
                // Collect records for bulk update
                List<SObject> recordsToUpdate = new List<SObject>();
                
                // Prepare booking for update
                Decimal currentCount = booking.Reinstatement_Count__c != null ? booking.Reinstatement_Count__c : 0;
                booking.Reinstatement_Count__c = currentCount + 1;
                booking.Reinstatement_Reason__c = reinstatementReason;
                booking.Reinstatement_DateTime__c = DateTime.now();
                booking.ReinstatementFlag__c = true;
                
                // Restoring the previous deal status on sales booking
                if(booking.Prior_Status__c != null && booking.Prior_Status__c != '') {
                    booking.Deal_Status__c = booking.Prior_Status__c;
                } 
                recordsToUpdate.add(booking);
                
                // Prepare inventory for update
                if(inventory.prior_status_Cancellation__c != null && inventory.prior_status_Cancellation__c != '') {
                    system.debug('inventory status'+inventory.prior_status_Cancellation__c);
                    inventory.Inventory_Status__c = inventory.prior_status_Cancellation__c;
                    system.debug('inventory status'+inventory.prior_status_Cancellation__c);
                    inventory.Reinstatement_Date__c = DateTime.now();
                    recordsToUpdate.add(inventory);
                }
                
                // Bulk update booking and inventory
                if(!recordsToUpdate.isEmpty()) {
                    update recordsToUpdate;
                }
                
                restoreCustomerUnits(bookingId);
                restoreTasksForReinstatement(bookingId);
                restoreDebitMemos(bookingId);
                restoreCarParkings(bookingId);
                
                // Create invoices if requested
                if(createInvoices != null && createInvoices) {
                    //createReinstatementInvoices(bookingId);
                    ReinstatementInvoices(bookingId);
                }
                
                if (fileData != null && !fileData.isEmpty()) {
                    system.debug('Processing files..');
                    List<Map<String, String>> convertedFileData = convertFileData(fileData);
                    processFilesWithUploadController(salesBookingId, convertedFileData);
                }else{
                    System.debug('No files to process');
                }
                
                result = 'success';
            } else {
                throw new AuraHandledException('Booking cannot be reinstated as Deal Status should be cancelled & Inventory Status should be cancelled Bin');
            }
        } catch(Exception e) {
            Database.rollback(sp);
            System.debug('Error occurred: ' + e.getMessage());
            throw new AuraHandledException(e.getMessage());
        }
        
        return result;
    }
    
    @TestVisible
    private static void ReinstatementInvoices(Id salesBookingId) {
        List<Invoice__c> invListToInsert = new List<Invoice__c>();
        List<Invoice_Item__c> InvoiceItemListToInsert = new List<Invoice_Item__c>();
        Set<Id> failedPaymentTermsIdSet = new Set<Id>();
        Map<id,id> InstallmentInvoiveIdMap = new Map<id,id>();
        List<Invoice__c> invLst=[select id , name ,Currency__c,Invoice_Description__c,Invoice_Item_type__c,Installment_No__c,Customer_Unit__c,Payment_Term__c,Invoice_Due_Date__c, 
                                canceled_on_SB_cancellation__c,Invoice_Category__c,Validated__c,Transaction_Type__c,Transaction_Type_Id__c,
                                (select id, VAT__c, Due_Amount_Number__c,Description__c , Item_Type__c  , Currency__c,Immediate_Registration_fees__c  from Invoice_Items__r ),
                                (select id, Debit_Memo_Type__c, Invoice__c, Exchange_Rate__c, Debit_Amount_Number__c, Applied_Amount_Number__c,Currency__c,Sales_Booking__c,
                                Customer_Unit__c,Transaction_Type1__c FROM Debit_Memos__r WHERE Debit_Memo_Type__c = 'Penalty On Late Payment' AND canceled_on_SB_cancellation__c = true)
                                from Invoice__c where Sales_Booking__r.id =:salesBookingId and canceled_on_SB_cancellation__c=true];
        for(Invoice__c inv: invLst){
            
            Invoice__c invoiceRec = new Invoice__c();
            invoiceRec.Invoice_Type__c = 'Invoice';
            invoiceRec.Sales_Booking__c = salesBookingId;
            invoiceRec.Currency__c = inv.Currency__c;
            invoiceRec.Installment_No__c = inv.Installment_No__c;
            invoiceRec.Invoice_Description__c =inv.Invoice_Description__c;
            invoiceRec.Customer_Unit__c = inv.Customer_Unit__c;
            invoiceRec.Payment_Term__c = inv.Payment_Term__c;
            invoiceRec.Invoice_Due_Date__c = inv.Invoice_Due_Date__c;
            invoiceRec.Invoice_Category__c = inv.Invoice_Category__c;
            invoiceRec.Invoice_Item_type__c = inv.Invoice_Item_type__c;
            invoiceRec.Validated__c =inv.Validated__c ;
            invoiceRec.Billing_Date__c =  System.today() ;
            invoiceRec.GL_Date__c =  System.today();
            invoiceRec.Transaction_Type__c = inv.Transaction_Type__c;
            invoiceRec.Transaction_Type_Id__c =  inv.Transaction_Type_Id__c;
            invListToInsert.add(invoiceRec);   
        }
        
        system.debug('invListToInsert>>'+invListToInsert.size());

        //Invoice insert
        if(invListToInsert.size() > 0){
            Map<Id, List<Database.Error>> errors = new Map<Id, List<Database.Error>>();
            List<Database.SaveResult> srs  = database.insert(invListToInsert, false);
            for(Integer i = 0; i < srs.size(); i++){
                if(!srs[i].isSuccess()){
                    errors.put(invListToInsert[i].Payment_Term__c , srs[i].getErrors());
                    failedPaymentTermsIdSet.add(invListToInsert[i].Payment_Term__c);
                }
                else{
                    InstallmentInvoiveIdMap.put(invLst[i].id, invListToInsert[i].id);
                }   
                
            }
            system.debug('errors>>'+errors);
        }
        
        system.debug(' InstallmentInvoiveIdMap>>'+InstallmentInvoiveIdMap);
        system.debug('2 invLst>>'+invLst.size());
        List<Debit_Memo__c> newDBList = new List<Debit_Memo__c>();
        // Create InvoiceItemLst
        for(Invoice__c inv : invLst){
            
            for(Invoice_Item__c invItem : inv.Invoice_Items__r){
                
                Invoice_Item__c invoiceItemRec = new Invoice_Item__c();
                invoiceItemRec.Invoice__c = InstallmentInvoiveIdMap.get(inv.Id);
                
                invoiceItemRec.VAT__c =  invItem.VAT__c;//paymentTermRecordsMap.get(inv.Payment_Term__c).VAT_Rate__c != null ? paymentTermRecordsMap.get(inv.Payment_Term__c).VAT_Rate__c : 0.0;
                invoiceItemRec.Due_Amount_Number__c = invItem.Due_Amount_Number__c ;//paymentTermRecordsMap.get(inv.Payment_Term__c).Due_Amount_Number__c;
                invoiceItemRec.Description__c =  invItem.Description__c;//paymentTermRecordsMap.get(inv.Payment_Term__c).Payment_Milestone_Name__c;
                invoiceItemRec.Item_Type__c = invItem.Item_Type__c;//'Payment plan Invoices';
                invoiceItemRec.Currency__c = invItem.Currency__c;
                invoiceItemRec.Immediate_Registration_fees__c = invItem.Immediate_Registration_fees__c;
                InvoiceItemListToInsert.add(invoiceItemRec);    
            }
            for(Debit_Memo__c db : inv.Debit_Memos__r){
                Debit_Memo__c newDb = new Debit_Memo__c(
                    Invoice__c = db.Invoice__c,
                    Debit_Memo_Type__c = db.Debit_Memo_Type__c,
                    Exchange_Rate__c = db.Exchange_Rate__c,
                    Debit_Amount_Number__c = db.Debit_Amount_Number__c,
                    Applied_Amount_Number__c = db.Applied_Amount_Number__c,
                    Currency__c = db.Currency__c,
                    Sales_Booking__c = db.Sales_Booking__c,
                    Customer_Unit__c = db.Customer_Unit__c,
                    Transaction_Type1__c = db.Transaction_Type1__c
                    );
                newDBList.add(newDB);
            }
        }
        system.debug('InvoicAeItemListToInsert>>'+InvoiceItemListToInsert.size());
        
        if(InvoiceItemListToInsert.size() > 0){
            Map<Id, List<Database.Error>> errors = new Map<Id, List<Database.Error>>();
            List<Database.SaveResult> srs  = database.insert(InvoiceItemListToInsert, false);
            for(Integer i = 0; i < srs.size(); i++){
                if(!srs[i].isSuccess()){
                    errors.put(InvoiceItemListToInsert[i].Invoice__c , srs[i].getErrors());
                }
                
            }
            system.debug('2 errors>>'+errors);
        }
        if(!newDBList.isEmpty()){
             Map<Id, List<Database.Error>> errors = new Map<Id, List<Database.Error>>();
            List<Database.SaveResult> srs  = database.insert(newDBList, false);
            for(Integer i = 0; i < srs.size(); i++){
                if(!srs[i].isSuccess()){
                    errors.put(newDBList[i].Invoice__c , srs[i].getErrors());
                }
                
            }
            system.debug('2 errors>>'+errors);
        }
        system.debug('InvoicAeItemListToInsert>>'+InvoiceItemListToInsert.size());       
        
    }
    
    // UPDATED METHOD: Enhanced invoice creation with proper transaction type handling
    // @TestVisible
    // private static void createReinstatementInvoices(Id salesBookingId) {
    //     try {
    //         System.debug('=== Starting enhanced invoice creation for reinstatement ===');
            
    //         // Get sales booking details
    //         Sales_Booking__c salesBooking = [SELECT Id, Project__c, Selling_Price__c, Deal_Submission_Date__c
    //                                          FROM Sales_Booking__c 
    //                                          WHERE Id = :salesBookingId LIMIT 1];
            
    //         // Get customer units for this sales booking
    //         List<Customer_Unit__c> customerUnits = [SELECT Id, Name, Sales_Booking__c, Project__c, Project__r.Project_Currency__c, 
    //                                                 Project__r.Country__c, Inventory__r.Usage_Type__c, Project__r.Property_Status__c
    //                                                 FROM Customer_Unit__c 
    //                                                 WHERE Sales_Booking__c = :salesBookingId 
    //                                                 AND Status__c != 'Cancelled'];
            
    //         if(customerUnits.isEmpty()) {
    //             System.debug('No active customer units found for sales booking: ' + salesBookingId);
    //             return;
    //         }
            
    //         // Get transaction types for the project
    //         Set<Id> projectIds = new Set<Id>();
    //         for(Customer_Unit__c unit : customerUnits) {
    //             projectIds.add(unit.Project__c);
    //         }
            
    //         Map<Id, Map<String, Transaction_Type__c>> proj2transactionTypeMap = getTransactionTypes(projectIds);
            
    //         for(Customer_Unit__c unit : customerUnits) {
    //             // Create invoices for installments (including DP)
    //             createInstallmentInvoices(unit, salesBooking, proj2transactionTypeMap);
                
    //             // Create invoices for other charges
    //             createOtherChargesInvoices(unit, salesBooking, proj2transactionTypeMap);
                
                
    //         }
            
    //     } catch(Exception e) {
    //         System.debug('Error creating reinstatement invoices: ' + e.getMessage());
    //         System.debug('Stack trace: ' + e.getStackTraceString());
    //         throw new AuraHandledException('Failed to create invoices during reinstatement: ' + e.getMessage());
    //     }
    // }
    
    // UPDATED METHOD: Enhanced installment invoice creation with transaction types
   /* @TestVisible
    private static void createInstallmentInvoices(Customer_Unit__c customerUnit, Sales_Booking__c salesBooking, Map<Id, Map<String, Transaction_Type__c>> proj2transactionTypeMap) {
        try {
            // Get payment line items that need invoices
            List<Payment_Line_Item__c> paymentLineItems = [SELECT Id, Due_Amount_Number__c, Due_Type__c, Name, 
                                                           Installment__c, Payment_Date__c, Paid_Amount_Number__c, 
                                                           Balance_to_Pay__c, Invoice_Status__c, Final_Amount__c,
                                                           Invoice_Generated__c, Payment_Milestone_Name__c, VAT__c,
                                                           Total_Amount_Incl_VAT__c
                                                           FROM Payment_Line_Item__c 
                                                           WHERE Payment_Date__c <= TODAY 
                                                           AND Balance_to_Pay__c > 0.00 
                                                           AND Selected_Payment_Plan__r.Is_Active__c = true 
                                                           AND Selected_Payment_Plan__r.Customer_Unit__c = :customerUnit.Id
                                                           ORDER BY Payment_Date__c ASC];
            
            if(paymentLineItems.isEmpty()) {
                System.debug('No pending payment line items for customer unit: ' + customerUnit.Id);
                return;
            }
            
            // Get transaction type for installments
            Map<String, Transaction_Type__c> transactionTypeMap = proj2transactionTypeMap.get(customerUnit.Project__c);
            Transaction_Type__c installmentTT = null;
            
            if(transactionTypeMap != null) {
                installmentTT = transactionTypeMap.get(Samana_Constants.getTransactionTypeFromChargeName('DP,Installment'));
            }
            
            // Bulk collections
            List<Invoice__c> invoicesToInsert = new List<Invoice__c>();
            List<Invoice_Item__c> invoiceItemsToInsert = new List<Invoice_Item__c>();
            List<Payment_Line_Item__c> paymentLineItemsToUpdate = new List<Payment_Line_Item__c>();
            Map<Id, String> transactionTypeSFNameMap = new Map<Id, String>();
            
            if(installmentTT != null) {
                transactionTypeSFNameMap.put(installmentTT.Id, installmentTT.Oracle_Transaction_Type_Name__c);
            }
            
            // Prepare all records for bulk operations
            for(Payment_Line_Item__c pli : paymentLineItems) {
                // Create Invoice using enhanced method
                Invoice__c invoice = createEnhancedInstallmentInvoice(pli, customerUnit, salesBooking, installmentTT);
                invoicesToInsert.add(invoice);
                
                // Mark payment line item as invoice generated
                pli.Invoice_Generated__c = true;
                paymentLineItemsToUpdate.add(pli);
            }
            
            // Bulk insert invoices
            if(!invoicesToInsert.isEmpty()) {
                insert invoicesToInsert;
                
                // Create invoice items after invoices are inserted
                for(Integer i = 0; i < invoicesToInsert.size(); i++) {
                    Invoice__c invoice = invoicesToInsert[i];
                    Payment_Line_Item__c pli = paymentLineItems[i];
                    
                    Invoice_Item__c invoiceItem = createEnhancedInstallmentInvoiceItem(invoice, pli, customerUnit, transactionTypeSFNameMap);
                    invoiceItemsToInsert.add(invoiceItem);
                }
                
                // Bulk insert invoice items
                if(!invoiceItemsToInsert.isEmpty()) {
                    insert invoiceItemsToInsert;
                }
                
                // Bulk update payment line items
                if(!paymentLineItemsToUpdate.isEmpty()) {
                    update paymentLineItemsToUpdate;
                }
                
                System.debug('Created ' + invoicesToInsert.size() + ' installment invoices for customer unit: ' + customerUnit.Id);
            }
            
        } catch(Exception e) {
            System.debug('Error creating installment invoices for customer unit ' + customerUnit.Id + ': ' + e.getMessage());
            throw e;
        }
    }
    */
    // UPDATED METHOD: Enhanced other charges invoice creation with transaction types
  /*  @TestVisible
    private static void createOtherChargesInvoices(Customer_Unit__c customerUnit, Sales_Booking__c salesBooking, Map<Id, Map<String, Transaction_Type__c>> proj2transactionTypeMap) {
        try {
            System.debug('Creating other charges invoices for customer unit: ' + customerUnit.Id);
            
            // Get existing invoices to check what charges have already been invoiced
            List<Invoice__c> existingInvoices = [SELECT Id, Name, Invoice_Description__c 
                                                 FROM Invoice__c 
                                                 WHERE Customer_Unit__c = :customerUnit.Id AND Invoice_Status__c != 'Canceled'
                                                ];
            
            
            // Get customer unit other charges
            List<Customer_Unit_Other_Charges__c> customerUnitOtherCharges = [SELECT Id, Charges_Name__c, Other_Charge__c, Amount__c, Type__c, 
                                                                             Rate__c, VAT_Rate__c, Sales_Booking__c, Customer_Unit__c
                                                                             FROM Customer_Unit_Other_Charges__c
                                                                             WHERE Customer_Unit__c = :customerUnit.Id 
                                                                             AND Sales_Booking__c = :salesBooking.Id];
            
            
            
            // Combine both lists for processing
            Map<String, Transaction_Type__c> transactionTypeMap = proj2transactionTypeMap.get(customerUnit.Project__c);
            
            // Bulk collections
            List<Invoice__c> invoicesToInsert = new List<Invoice__c>();
            List<Invoice_Item__c> invoiceItemsToInsert = new List<Invoice_Item__c>();
            Map<Id, String> transactionTypeSFNameMap = new Map<Id, String>();
            
            // Process Customer Unit Other Charges
            for(Customer_Unit_Other_Charges__c cuoc : customerUnitOtherCharges) {
                
                
                Invoice__c invoice = createEnhancedOtherChargeInvoice(cuoc, customerUnit, salesBooking, transactionTypeMap, transactionTypeSFNameMap);
                invoicesToInsert.add(invoice);
            }
            
            
            
            // Bulk insert invoices
            if(!invoicesToInsert.isEmpty()) {
                insert invoicesToInsert;
                
                // Create invoice items after invoices are inserted
                for(Invoice__c invoice : invoicesToInsert) {
                    Invoice_Item__c invoiceItem = createEnhancedOtherChargeInvoiceItem(invoice, customerUnitOtherCharges,  salesBooking, transactionTypeSFNameMap);
                    if(invoiceItem != null) {
                        invoiceItemsToInsert.add(invoiceItem);
                    }
                }
                
                // Bulk insert invoice items
                if(!invoiceItemsToInsert.isEmpty()) {
                    insert invoiceItemsToInsert;
                }
                
                System.debug('Created ' + invoicesToInsert.size() + ' other charges invoices for customer unit: ' + customerUnit.Id);
            }
            
        } catch(Exception e) {
            System.debug('Error creating other charges invoices for customer unit ' + customerUnit.Id + ': ' + e.getMessage());
            System.debug('Stack trace: ' + e.getStackTraceString());
            throw e;
        }
    }
    
    */
    
    // NEW HELPER METHODS from TaskTriggerHandler
    /*
    @TestVisible
    private static Map<Id, Map<String, Transaction_Type__c>> getTransactionTypes(Set<Id> projectIds) {
        Map<Id, Map<String, Transaction_Type__c>> proj2transactionTypeMap = new Map<Id, Map<String, Transaction_Type__c>>();
        for(Transaction_Type__c tt : [SELECT Id, Project__c, SF_Transaction_Type_Name__c, Oracle_Transaction_Type_Name__c, 
                                      Transaction_Category__c, Transaction_Type_ID__c, Transaction_Type_Description__c, VAT_Rate__c
                                      FROM Transaction_Type__c
                                      WHERE Transaction_Category__c IN ('Invoice') AND Project__c != NULL
                                      AND Oracle_Transaction_Type_Name__c != NULL AND Project__c IN :projectIds]) {
                                          if(proj2transactionTypeMap.containsKey(tt.Project__c)) {
                                              proj2transactionTypeMap.get(tt.Project__c).put(tt.Oracle_Transaction_Type_Name__c, tt);
                                          } else {
                                              proj2transactionTypeMap.put(tt.Project__c, new Map<String, Transaction_Type__c>{tt.Oracle_Transaction_Type_Name__c => tt});
                                          }
                                      }
        return proj2transactionTypeMap;
    }
*/    
    
    
  /*  @TestVisible
    private static Invoice__c createEnhancedInstallmentInvoice(Payment_Line_Item__c pli, Customer_Unit__c customerUnit, Sales_Booking__c salesBooking, Transaction_Type__c tt) {
        return new Invoice__c(
            Invoice_Type__c = 'Invoice',
            Sales_Booking__c = salesBooking.Id,
            Currency__c = customerUnit.Project__r.Project_Currency__c,
            Invoice_Description__c = pli.Installment__c,
            Customer_Unit__c = customerUnit.Id,
            Payment_Term__c = pli.Id,
            DP_Invoice__c = (pli.Installment__c == 'DP'),
            Validated__c = true,
            Is_Invoice_Related_To_Installment__c = true,
            Invoice_Category__c = 'Actual',
            Invoice_Due_Date__c = pli.Payment_Date__c ?? salesBooking.Deal_Submission_Date__c,
            GL_Date__c = pli.Payment_Date__c ?? salesBooking.Deal_Submission_Date__c,
            Billing_Date__c = System.today(),
            Transaction_Type_Id__c = tt != null ? tt.Transaction_Type_ID__c : '',
            Transaction_Type__c = tt != null ? tt.Id : null
        );
    }
    
    @TestVisible
    private static Invoice_Item__c createEnhancedInstallmentInvoiceItem(Invoice__c invoice, Payment_Line_Item__c pli, Customer_Unit__c customerUnit, Map<Id, String> transactionTypeSFNameMap) {
        return new Invoice_Item__c(
            Invoice__c = invoice.Id,
            Due_Amount_Number__c = pli.Total_Amount_Incl_VAT__c != null ? pli.Total_Amount_Incl_VAT__c : pli.Balance_to_Pay__c,
            Paid_Amount__c = pli.Paid_Amount_Number__c != null ? pli.Paid_Amount_Number__c : 0,
            Description__c = pli.Payment_Milestone_Name__c,
            Item_Type__c = transactionTypeSFNameMap.containsKey(invoice.Transaction_Type__c) ? 
            transactionTypeSFNameMap.get(invoice.Transaction_Type__c) : 'Installment',
            Currency__c = invoice.Currency__c,
            VAT__c = pli.VAT__c,
            Discount_Number__c = 0
        );
    }
    */
    /*
    @TestVisible
    private static Invoice__c createEnhancedOtherChargeInvoice(Customer_Unit_Other_Charges__c cuoc, Customer_Unit__c customerUnit, Sales_Booking__c salesBooking, Map<String, Transaction_Type__c> transactionTypeMap, Map<Id, String> transactionTypeSFNameMap) {
        Transaction_Type__c tt = null;
        
        if(transactionTypeMap != null) {
            if(cuoc.Charges_Name__c == 'Registration Fees' || cuoc.Charges_Name__c == 'Oqood Transaction Fee') {
                tt = transactionTypeMap.get('Oqood Invoice');
            } else {
                tt = transactionTypeMap.get(Samana_Constants.getTransactionTypeFromChargeName(cuoc.Charges_Name__c));
            }
            
            if(tt == null) {
                tt = transactionTypeMap.get('Other Charges Invoice (If any)');
            }
            
            if(tt != null) {
                transactionTypeSFNameMap.put(tt.Id, tt.Oracle_Transaction_Type_Name__c);
            }
        }
        
        return new Invoice__c(
            Invoice_Type__c = 'Invoice',
            Sales_Booking__c = salesBooking.Id,
            Currency__c = customerUnit.Project__r.Project_Currency__c,
            Invoice_Description__c = cuoc.Charges_Name__c,
            Customer_Unit__c = customerUnit.Id,
            Validated__c = true,
            Invoice_Category__c = 'Actual',
            Invoice_Due_Date__c = System.today(),
            GL_Date__c = System.today(),
            Billing_Date__c = System.today(),
            Transaction_Type_Id__c = tt != null ? tt.Transaction_Type_ID__c : '',
            Transaction_Type__c = tt != null ? tt.Id : null,
            Synched__c = false,
            Sync_Invoice_to_Oracle__c = true
        );
    }
    
    
    
    @TestVisible
    private static Invoice_Item__c createEnhancedOtherChargeInvoiceItem(Invoice__c invoice, List<Customer_Unit_Other_Charges__c> customerUnitOtherCharges,  Sales_Booking__c salesBooking, Map<Id, String> transactionTypeSFNameMap) {
        // First check customer unit other charges
        for(Customer_Unit_Other_Charges__c cuoc : customerUnitOtherCharges) {
            if(cuoc.Charges_Name__c == invoice.Invoice_Description__c) {
                return new Invoice_Item__c(
                    Invoice__c = invoice.Id,
                    Due_Amount_Number__c = cuoc.Amount__c?.setScale(2, RoundingMode.HALF_UP),
                    Description__c = cuoc.Charges_Name__c,
                    Item_Type__c = transactionTypeSFNameMap.containsKey(invoice.Transaction_Type__c) ? 
                    transactionTypeSFNameMap.get(invoice.Transaction_Type__c) : cuoc.Charges_Name__c,
                    Currency__c = invoice.Currency__c,
                    VAT__c = cuoc.VAT_Rate__c,
                    Paid_Amount__c = 0,
                    Discount_Number__c = 0
                );
            }
        }
        
        
        return null;
    }
    */
    
    
    // Helper method to convert List<Map<String, Object>> to List<Map<String, String>>
    @TestVisible
    private static List<Map<String, String>> convertFileData(List<Map<String, Object>> fileData) {
        List<Map<String, String>> convertedData = new List<Map<String, String>>();
        
        for(Map<String, Object> objMap : fileData){
            Map<String, String> strMap = new Map<String, String>();
            for (String key : objMap.keySet()) {
                Object value = objMap.get(key);
                if (value instanceof String) {
                    strMap.put(key, (String)value);
                }
            }
            convertedData.add(strMap);
        }
        return convertedData;
    }
    
    @TestVisible
    private static void processFilesWithUploadController(String salesBookingId, List<Map<String, String>> fileData) {
        try {
            System.debug('=== Starting processFilesWithUploadController ===');
            System.debug('salesBookingId: ' + salesBookingId);
            System.debug('fileData size: ' + fileData.size());
            List<String> uploadedDocumentIds = new List<String>();
            
            for(Map<String, String> file : fileData) {
                String filename = file.get('filename');
                String base64Data = file.get('base64Data');
                
                if (String.isBlank(filename) || String.isBlank(base64Data)) {
                    continue;
                }
                String documentId = UploadFileswithStandardDocuController.uploadFile(
                    base64Data,
                    filename,
                    salesBookingId,
                    'Reinstatement Document' // Document type
                );
                if (documentId == null) {
                    throw new AuraHandledException('Failed to upload file: ' + filename);
                }
                uploadedDocumentIds.add(documentId);
            }
            
            if (!uploadedDocumentIds.isEmpty()) {
                List<Document__c> documentsToInsert = new List<Document__c>();
                for (String docId : uploadedDocumentIds) {
                    ContentVersion cv = [SELECT Id, Title, FileType FROM ContentVersion 
                                         WHERE ContentDocumentId = :docId AND IsLatest = true LIMIT 1];
                    
                    Document__c doc = new Document__c();
                    doc.Document_Type__c = 'Reinstatement Document';
                    doc.Sales_Booking__c = salesBookingId;
                    doc.File_Name__c = cv.Title;
                    
                    try {
                        String[] parts = cv.Title.split('\\.');
                        if(parts != null && parts.size() > 1) {
                            doc.FileExtension__c = parts[parts.size() - 1];
                        } else {
                            doc.FileExtension__c = cv.FileType;
                        }
                    } catch(Exception e) {
                        System.debug('Error extracting file extension: ' + e.getMessage());
                    }
                    documentsToInsert.add(doc);
                }
                
                if (!documentsToInsert.isEmpty()) {
                    insert documentsToInsert;
                }
            }
        } catch(Exception e) {
            System.debug('Error processing reinstatement documents: ' + e.getMessage());
            System.debug('Stack trace: ' + e.getStackTraceString());
            throw new AuraHandledException('Failed to process documents: ' + e.getMessage());
        }
    }
    
    @TestVisible
    private static void restoreCustomerUnits(Id bookingId) {
        
        List<Customer_Unit__c> units = [
            SELECT Id, Status__c, Prior_Status__c 
            FROM Customer_Unit__c 
            WHERE Sales_Booking__r.Id = :bookingId 
            AND Status__c = 'Cancelled'
        ];
        
        if (units != null && !units.isEmpty()) {
            Set<Id> unitIds = new Set<Id>();
            for (Customer_Unit__c unit : units) {
                unitIds.add(unit.Id);
            }
            
            List<Selected_Payment_Plan__c> unitPaymentPlans = [
                SELECT Id, Is_Active__c, Payment_Plan__c, Customer_Unit__c 
                FROM Selected_Payment_Plan__c 
                WHERE Customer_Unit__c IN :unitIds
            ];
            
            for (Customer_Unit__c unit : units) {
                if (unit.Prior_Status__c != null && unit.Prior_Status__c != '') {
                    unit.Status__c = unit.Prior_Status__c;
                } else {
                    unit.Status__c = 'active';
                }
            }
            update units;
            
        }
        List<Selected_Payment_Plan__c> allPaymentPlans = [SELECT Id, Is_Active__c, Customer_Unit__c  FROM Selected_Payment_Plan__c WHERE Customer_Unit__c IN (SELECT Id FROM Customer_Unit__c WHERE Sales_Booking__r.Id = :bookingId)  AND Payment_Plan__r.DP_Plan__c = false];
        if (!allPaymentPlans.isEmpty()) {
            for (Selected_Payment_Plan__c plan : allPaymentPlans) {
                plan.Is_Active__c = true;
            }
            update allPaymentPlans;
            System.debug('All Payment Plans updated.');
        }
    }
    @TestVisible
    private static void restoreDebitMemos(Id bookingId) {
        List<Debit_Memo__c> debitMemoList = [SELECT Id, canceled_on_SB_cancellation__c FROM Debit_Memo__c WHERE (Customer_Unit__r.Sales_Booking__c =: bookingId OR Sales_Booking__c =: bookingId) AND canceled_on_SB_cancellation__c = true AND Debit_Memo_Type__c != 'Penalty On Late Payment'];
        if(!debitMemoList.isEmpty()){
            for(Debit_Memo__c db : debitMemoList){
                db.canceled_on_SB_cancellation__c = false;
            }
            UPDATE debitMemoList;
        }
    }

    @TestVisible
    private static void restoreCarParkings(Id bookingId) {
        if (bookingId == null) {
            return;
        }

        List<Car_Parking__c> parkingSlots = [
            SELECT Id, Parking_Status__c, Sales_Booking__c 
            FROM Car_Parking__c 
            WHERE (Sales_Booking__c = :bookingId OR Customer_Unit__r.Sales_Booking__c = :bookingId)
            AND Parking_Status__c = 'Cancelled Bin'
        ];

        if (!parkingSlots.isEmpty()) {
            for (Car_Parking__c cp : parkingSlots) {
                cp.Parking_Status__c = 'Sold';
                if (cp.Sales_Booking__c == null) {
                    cp.Sales_Booking__c = bookingId;
                }
            }
            update parkingSlots;
        }
    }
}