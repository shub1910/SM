public class InvoiceItemTriggerHelper { 
    
    public static void invokeInviceSync(List<Invoice_Item__c> newList){
        list<ID> invoiceId = new List<Id>();
        for(Invoice_Item__c item: newList){
            invoiceId.add(item.Invoice__c);
        }
        List<Invoice__c> invLst  = [Select Id, Sync_Invoice_to_Oracle__c   from Invoice__c where Id IN:invoiceId AND (Invoice_Category__c = 'Advance' OR Invoice_Category__c = 'Actual')];
        if(invLst!=null && invLst.size()>0){
            for(Invoice__c inv: invLst){
                inv.Sync_Invoice_to_Oracle__c=true;
            }
            update invLst;
        }
        
    }
    
    public static void  updateParentInvoice(Map<Id, Invoice_Item__c> invoiceItems){
        
        List<Invoice__c> invoicesToUpdate = new List<Invoice__c>();
        Set<Id> invoiceIds = new Set<Id>();
        for (Invoice_Item__c invoiceItem : invoiceItems.values()) {
            if (invoiceItem.Invoice__c != null) {
                invoiceIds.add(invoiceItem.Invoice__c);
            }
        }
        
        Map<Id, Invoice__c> invoiceMap = new Map<Id, Invoice__c>([SELECT Id, Project_Name__c, Customer_Unit__r.Project__c,Customer_Unit__r.Project__r.Project_Code__c,Sales_Booking__r.Project__r.Project_Code__c,Transaction_Type__c,Transaction_Type_Id__c FROM Invoice__c WHERE Id IN :invoiceIds]);
        
        for (Invoice_Item__c invoiceItem : invoiceItems.values()) {

            Invoice__c relatedInvoice = invoiceMap.get(invoiceItem.Invoice__c);
            if(invoiceItem.VAT__c==5){
                relatedInvoice.Tax_Classification_Code__c = 'AE_STD_5%';
            }else{
                relatedInvoice.Tax_Classification_Code__c = 'AE_ZERO';
            }
            invoicesToUpdate.add(relatedInvoice);
        }
        
        if (!invoicesToUpdate.isEmpty()) {
            try {
                update invoicesToUpdate;
            } catch (DmlException e) {
                System.debug('Error updating Invoice__c records: ' + e.getMessage());
                throw e;
            }
        }

    }
    
    public static void updateInvoiceTransactionType(Map<Id, Invoice_Item__c> invoiceItems) {
        if (invoiceItems == null || invoiceItems.isEmpty()) {
            return;
        }
        // Collect unique Invoice__c IDs and valid Item_Type__c values
        Set<Id> invoiceIds = new Set<Id>();
        Map<id,string> invItemTransactionTypeMAp= new map<id,string>();
        Set<Id> invoiceIdsList = new Set<Id>();
        for (Invoice_Item__c invoiceItem : invoiceItems.values()) {
            if (invoiceItem.Invoice__c != null) {
                invoiceIds.add(invoiceItem.Invoice__c);
            }
            if(invoiceItem.Item_Type__c != null && invoiceItem.Item_Type__c == 'Oqood Invoice' && invoiceItem.Status__c == 'Paid'  && invoiceItem.Due_Amount_Number__c > 0 && invoiceItem.BalanceToPay__c < = 0){
                invoiceIdsList.add(invoiceItem.Invoice__c);
            }
            System.debug('invoiceIds ' + invoiceIds);
        }
        if(!invoiceIdsList.isEmpty()){
            
            List<Invoice__c> invoiceRecordsList = [SELECT Id,Sales_Booking__c from Invoice__c   WHERE Id IN :invoiceIdsList];
            set<Sales_Booking__c> recordsToUpdate=new set<Sales_Booking__c>();
            if (!invoiceRecordsList.isEmpty()) {
                for (Invoice__c record : invoiceRecordsList) {
                    if(record.Sales_Booking__c != null){
                        Sales_Booking__c sb=new Sales_Booking__c();
                        sb.id=record.Sales_Booking__c;
                        sb.OQOOD_Paid__c=true;
                        recordsToUpdate.add(sb);
                    }
                }
                update new List<Sales_Booking__c>(recordsToUpdate);
            }
        }
        
        // Query related Invoice__c records
        Map<Id, Invoice__c> invoiceMap = new Map<Id, Invoice__c>([SELECT Id,Invoice_Category__c,overdued__c,BalanceToPay__c,Invoice_Due_Date__c,Project_Name__c, Customer_Unit__r.Project__c,Customer_Unit__r.Project__r.Project_Code__c,Sales_Booking__r.Project__r.Project_Code__c,Transaction_Type__c,Transaction_Type_Id__c,Transaction_Type2__c FROM Invoice__c WHERE Id IN :invoiceIds]);
        System.debug('invoiceMap >>' + invoiceMap);
        System.debug('invoiceIds >>' + invoiceIds);
           
        //get project
        List<id> projectIdLst = new List<ID>();
        for(Invoice__c inv:invoiceMap.values()){
            projectIdLst.add(inv.Customer_Unit__r.Project__c);
        }
        
        /*Map<String, Transaction_Type__c> transactionTypeMap = new Map<String, Transaction_Type__c> ();
        List<Transaction_Type__c> transactionTypeList = [SELECT Id, AR_Transaction_Type_Name__c, Transaction_Type_ID__c, Project__c, Project__r.Name,Oracle_Transaction_Type_Name__c, SF_Transaction_Type_Name__c FROM Transaction_Type__c WHERE Project__c IN :projectIdLst AND Transaction_Category__c = 'Invoice'];
        for(Transaction_Type__c transacType :transactionTypeList) {
            transactionTypeMap.put(transacType.Oracle_Transaction_Type_Name__c, transacType);
            if(transacType.Oracle_Transaction_Type_Name__c=='Payment plan Invoices'){
                transactionTypeMap.put('Installment', transacType);
            }
        }*/

        // Added by Komal S
        List<Transaction_Type__c> transactionTypeList = [SELECT Id, AR_Transaction_Type_Name__c, Transaction_Type_ID__c, Project__c, Project__r.Name,Oracle_Transaction_Type_Name__c, SF_Transaction_Type_Name__c,Transaction_Type_Description__c FROM Transaction_Type__c WHERE Project__c IN :projectIdLst AND Transaction_Category__c = 'Invoice'];
        /*Map<String, List<Transaction_Type__c>> transactionTypeMap = new Map<String, List<Transaction_Type__c>>();
        for (Transaction_Type__c transacType : transactionTypeList) {
            String key = transacType.Oracle_Transaction_Type_Name__c;

            if (String.isNotBlank(key)) {
                if (!transactionTypeMap.containsKey(key)) {
                    transactionTypeMap.put(key, new List<Transaction_Type__c>());
                }
                transactionTypeMap.get(key).add(transacType);
                if (key == 'Payment plan Invoices') {
                    if (!transactionTypeMap.containsKey('Installment')) {
                        transactionTypeMap.put('Installment', new List<Transaction_Type__c>());
                    }
                    transactionTypeMap.get('Installment').add(transacType);
                }
            }
        }*/
        Map<String, Map<String, List<Transaction_Type__c>>> transactionProjectTypeMap = new Map<String, Map<String, List<Transaction_Type__c>>>();
        for (Transaction_Type__c transacType : transactionTypeList) {
            String projectName = transacType.Project__r.Name;
            String oracleName = transacType.Oracle_Transaction_Type_Name__c;

            if (!transactionProjectTypeMap.containsKey(projectName)) {
                transactionProjectTypeMap.put(projectName, new Map<String, List<Transaction_Type__c>>());
            }

            Map<String, List<Transaction_Type__c>> typeMap = transactionProjectTypeMap.get(projectName);

            // Add entry for actual Oracle name
            if (!typeMap.containsKey(oracleName)) {
                typeMap.put(oracleName, new List<Transaction_Type__c>());
            }
            typeMap.get(oracleName).add(transacType);

            // Add special alias for "Installment" if name matches
            if (oracleName == 'Payment plan Invoices') {
                if (!typeMap.containsKey('Installment')) {
                    typeMap.put('Installment', new List<Transaction_Type__c>());
                }
                typeMap.get('Installment').add(transacType);
            }
        }
        // Added by Komal S End
        
        //System.debug('transactionTypeMap ==>'+ JSON.serialize(transactionTypeMap));
        
        
        set<Invoice__c> invoicesToUpdate = new set<Invoice__c>();
        for (Invoice_Item__c invoiceItem : invoiceItems.values()) {
                Invoice__c relatedInvoice = invoiceMap.get(invoiceItem.Invoice__c);
                String projectName = relatedInvoice?.Project_Name__c;
                //List<Transaction_Type__c> ttObjList = transactionTypeMap.get(invoiceItem.Item_Type__c);
                Boolean isInvoiceUpdated = false;
                 // for overdue false
                if(relatedInvoice.Invoice_Category__c != 'Proforma' && relatedInvoice.overdued__c ==true && relatedInvoice.BalanceToPay__c<=0){
                    relatedInvoice.overdued__c = false; 
                    isInvoiceUpdated = true;              
                }
                else if(relatedInvoice.Invoice_Category__c != 'Proforma' && relatedInvoice.overdued__c ==false && relatedInvoice.BalanceToPay__c >0 && relatedInvoice.Invoice_Due_Date__c< System.Today()){
                    relatedInvoice.overdued__c = true;
                    isInvoiceUpdated = true; 
                }
                if(String.isNotEmpty(projectName) && transactionProjectTypeMap.containskey(projectName) && 
                transactionProjectTypeMap.get(projectName) != null) {
                  Map<String, List<Transaction_Type__c>> mapOfTrasactionNameToListOfTrasaction = transactionProjectTypeMap.get(projectName);
                   String itemType = invoiceItem.Item_Type__c;
                   List<Transaction_Type__c> ttObjList = mapOfTrasactionNameToListOfTrasaction.get(itemType);  
                  /*  if(invoiceItem.Item_Type__c != null && invoiceItem.Item_Type__c.containsIgnoreCase('Admin fee Invoice')) {
                        if(ttObjList != null && ttObjList.size() > 0) {
                            for(Transaction_Type__c ttObj : ttObjList) {
                                if(ttObj.Transaction_Type_Description__c != null) {
                                    if(ttObj.Transaction_Type_Description__c.containsIgnoreCase('Admin fee Invoice Revenue')) {
                                        relatedInvoice.Transaction_Type__c = relatedInvoice.Transaction_Type__c == null ? ttObj.Id : relatedInvoice.Transaction_Type__c;
                                        relatedInvoice.Transaction_Type_Id__c = relatedInvoice.Transaction_Type_Id__c == null ? ttObj.Transaction_Type_ID__c : relatedInvoice.Transaction_Type_Id__c;
                                    }
                                    else if(ttObj.Transaction_Type_Description__c.containsIgnoreCase('Admin fee Invoice Payable') && invoiceItem.Immediate_Registration_fees__c != null) {
                                        relatedInvoice.Transaction_Type2__c = relatedInvoice.Transaction_Type2__c == null ? ttObj.Id : relatedInvoice.Transaction_Type2__c;
                                    }
                                }
                            }
          
                        }
                    }
                    else {
                        if(ttObjList != null && ttObjList.size() > 0) {
                            relatedInvoice.Transaction_Type__c = relatedInvoice.Transaction_Type__c == null ? ttObjList[0].Id : relatedInvoice.Transaction_Type__c;
                            relatedInvoice.Transaction_Type_Id__c = relatedInvoice.Transaction_Type_Id__c == null ? ttObjList[0].Transaction_Type_ID__c : relatedInvoice.Transaction_Type_Id__c;  
                        }                 
                    }
                    */ //Commented by vikas -31/03 to stop populating transaction type on invoice manually
                    if(invoiceItem.VAT__c>=5){
                        relatedInvoice.Tax_Classification_Code__c = 'AE_STD_5%';
                    }else{
                        relatedInvoice.Tax_Classification_Code__c = 'AE_ZERO';
                    }
                    isInvoiceUpdated = true;
                }  
                 if(isInvoiceUpdated == true) {

                    invoicesToUpdate.add(relatedInvoice);

                }        
        }
        
        
        // Update Invoice__c records in bulk
        if (!invoicesToUpdate.isEmpty()) {
            try {
                update new list<Invoice__c>(invoicesToUpdate);
            } catch (DmlException e) {
                System.debug('Error updating Invoice__c records: ' + e.getMessage());
                throw e;
            }
        }
    }

    /**
     * Check if payments have been updated and process fee payment status
     * @param newItems New version of Invoice Items
     * @param oldItems Old version of Invoice Items
     * @return Set of customer unit IDs that were affected
     */
    public static Set<Id> processFeePayments(List<Invoice_Item__c> newItems, Map<Id, Invoice_Item__c> oldItemsMap) {
        System.debug('START processFeePayments - newItems size: ' + newItems.size() + ', oldItemsMap is null? ' + (oldItemsMap == null));
        
        // Set to track Invoice Items that had Paid_Amount__c updated
        Set<Id> invoiceItemsWithUpdatedPayment = new Set<Id>();
        Set<Id> affectedCustomerUnitIds = new Set<Id>();
        
        // Check if Paid_Amount__c field was updated
        for (Invoice_Item__c newItem : newItems) {
            System.debug('Processing item: ' + newItem.Id + ', Paid Amount: ' + newItem.Paid_Amount__c);
            
            if (oldItemsMap != null) {
                Invoice_Item__c oldItem = oldItemsMap.get(newItem.Id);
                System.debug('Old Paid Amount: ' + oldItem.Paid_Amount__c + ', New Paid Amount: ' + newItem.Paid_Amount__c);
                
                // If Paid_Amount__c changed, add the Invoice Item ID to our tracking set
                if (newItem.Paid_Amount__c != oldItem.Paid_Amount__c) {
                    System.debug('Paid amount changed for item: ' + newItem.Id);
                    invoiceItemsWithUpdatedPayment.add(newItem.Id);
                }
            } else {
                // For insert operations, check if there's a payment amount
                System.debug('Insert operation for item: ' + newItem.Id + ', Paid Amount: ' + newItem.Paid_Amount__c);
                if (newItem.Paid_Amount__c != null && newItem.Paid_Amount__c > 0) {
                    System.debug('Adding new item with payment: ' + newItem.Id);
                    invoiceItemsWithUpdatedPayment.add(newItem.Id);
                }
            }
        }
        
        System.debug('Items with updated payments: ' + invoiceItemsWithUpdatedPayment.size() + ' - ' + invoiceItemsWithUpdatedPayment);
        
        // Only proceed if we have invoice items to check
        if (!invoiceItemsWithUpdatedPayment.isEmpty()) {
            System.debug('Querying updated invoice items');
            // Query updated invoice items with their parent invoices
            List<Invoice_Item__c> updatedItems = [
                SELECT Id, Name, Invoice__c, Invoice__r.Customer_Unit__c, 
                       Invoice__r.Invoice_Description__c, Due_Amount_Number__c, Paid_Amount__c,
                       BalanceToPay__c, Status__c
                FROM Invoice_Item__c 
                WHERE Id IN :invoiceItemsWithUpdatedPayment
            ];
            
            System.debug('Found ' + updatedItems.size() + ' items to process');
            
            // Update status of these invoice items based on payment
            List<Invoice_Item__c> itemsToUpdate = new List<Invoice_Item__c>();
            
            for (Invoice_Item__c item : updatedItems) {
                System.debug('Processing updated item: ' + item.Id + ', Due: ' + item.Due_Amount_Number__c + ', Paid: ' + item.Paid_Amount__c + ', Current Balance: ' + item.BalanceToPay__c + ', Status: ' + item.Status__c);
                
                // Calculate remaining balance
                Decimal balanceToPay = (item.Due_Amount_Number__c != null && item.Paid_Amount__c != null) 
                    ? item.Due_Amount_Number__c - item.Paid_Amount__c 
                    : (item.Due_Amount_Number__c != null ? item.Due_Amount_Number__c : 0);
                
                System.debug('Calculated balance to pay: ' + balanceToPay);
                
                // Update the item if necessary
                String newStatus = calculateItemStatus(balanceToPay, item.Due_Amount_Number__c);
                System.debug('Current status: ' + item.Status__c + ', New calculated status: ' + newStatus);
                
                if (balanceToPay != item.BalanceToPay__c || updateItemStatus(item, balanceToPay)) {
                    System.debug('Item needs status update');
                    /* Invoice_Item__c updatedItem = new Invoice_Item__c(
                        Id = item.Id,
                        BalanceToPay__c = balanceToPay,
                        Status__c = calculateItemStatus(balanceToPay, item.Due_Amount_Number__c)
                    );
                    itemsToUpdate.add(updatedItem);*/
                } else {
                    System.debug('No status update needed for item');
                }
                
                // Track Customer Units for fee payment verification
                if (item.Invoice__r.Customer_Unit__c != null) {
                    System.debug('Adding customer unit to affected list: ' + item.Invoice__r.Customer_Unit__c);
                    affectedCustomerUnitIds.add(item.Invoice__r.Customer_Unit__c);
                } else {
                    System.debug('Item has no associated Customer Unit');
                }
            }
            
            // Update the invoice items if needed
            if (!itemsToUpdate.isEmpty()) {
                try {
                    System.debug('Updating ' + itemsToUpdate.size() + ' invoice items');
                    update itemsToUpdate;
                    System.debug('Successfully updated invoice items');
                } catch (Exception e) {
                    System.debug('ERROR updating invoice items: ' + e.getMessage() + ', Stack trace: ' + e.getStackTraceString());
                }
            } else {
                System.debug('No invoice items need updating');
            }
            
            // Now check if any of the customer units have all their required fees paid
            if (!affectedCustomerUnitIds.isEmpty()) {
                System.debug('Checking fee status for ' + affectedCustomerUnitIds.size() + ' customer units: ' + affectedCustomerUnitIds);
                checkCustomerUnitFeeStatus(affectedCustomerUnitIds);
            } else {
                System.debug('No customer units to check for fee status');
            }
        } else {
            System.debug('No invoice items with updated payments to process');
        }
        
        System.debug('END processFeePayments - returning ' + affectedCustomerUnitIds.size() + ' affected customer units');
        return affectedCustomerUnitIds;
    }
    
    /**
     * Determine if the item status needs to be updated based on payment
     * @param item Invoice item to check
     * @param balanceToPay Calculated balance to pay
     * @return True if status needs to be updated
     */
    private static Boolean updateItemStatus(Invoice_Item__c item, Decimal balanceToPay) {
        System.debug('START updateItemStatus - Item: ' + item.Id + ', Balance: ' + balanceToPay);
        
        String currentStatus = item.Status__c;
        String newStatus = calculateItemStatus(balanceToPay, item.Due_Amount_Number__c);
        
        System.debug('Current status: ' + currentStatus + ', New status: ' + newStatus);
        Boolean needsUpdate = currentStatus != newStatus;
        
        System.debug('END updateItemStatus - Needs update? ' + needsUpdate);
        return needsUpdate;
    }
    
    /**
     * Calculate the appropriate status for an invoice item based on balance
     * @param balanceToPay Remaining balance
     * @param dueAmount Original due amount
     * @return Status string
     */
    private static String calculateItemStatus(Decimal balanceToPay, Decimal dueAmount) {
        System.debug('START calculateItemStatus - Balance: ' + balanceToPay + ', Due Amount: ' + dueAmount);
        
        // Define a small tolerance for comparison to handle rounding errors
        Decimal tolerance = 0.01;
        
        String status;
        if (balanceToPay <= tolerance) {
            status = 'Paid';
        } else if (balanceToPay < dueAmount - tolerance) {
            status = 'Partially Paid';
        } else {
            status = 'Open';
        }
        
        System.debug('END calculateItemStatus - Determined status: ' + status);
        return status;
    }
    
    /**
     * Check if all required fees are paid for the customer units
     * @param customerUnitIds Set of Customer Unit IDs to check
     */
    private static void checkCustomerUnitFeeStatus(Set<Id> customerUnitIds) {
        System.debug('START checkCustomerUnitFeeStatus - Units to check: ' + customerUnitIds.size());
        
        // Fee type constants
        String FEE_TYPE_DP = 'DP';
        String FEE_TYPE_REGISTRATION = 'Registration Fees';
        String FEE_TYPE_ADMINISTRATION = 'Administration Fees';
        
        System.debug('Checking fee types: ' + FEE_TYPE_DP + ', ' + FEE_TYPE_REGISTRATION + ', ' + FEE_TYPE_ADMINISTRATION);
        
        // First get all invoice items for these customer units grouped by fee type
        List<Invoice_Item__c> allFeeItems = [
            SELECT Id, Invoice__c, Invoice__r.Customer_Unit__c, Invoice__r.Invoice_Description__c,
                   Due_Amount_Number__c, Paid_Amount__c, Status__c
            FROM Invoice_Item__c
            WHERE Invoice__r.Customer_Unit__c IN :customerUnitIds
            AND Invoice__r.Invoice_Description__c IN (:FEE_TYPE_DP, :FEE_TYPE_REGISTRATION, :FEE_TYPE_ADMINISTRATION)
        ];
        
        System.debug('Found ' + allFeeItems.size() + ' fee items to process');
        
        // Maps to track payment status by customer unit and fee type
        Map<Id, Map<String, Boolean>> customerFeeStatus = new Map<Id, Map<String, Boolean>>();
        
        // Maps to track aggregated DP amounts by customer unit
        /*Map<Id, Decimal> customerTotalDPDue = new Map<Id, Decimal>();
        Map<Id, Decimal> customerTotalDPPaid = new Map<Id, Decimal>();*/ //Commented by Komal s as code is not present in prod
        
        // Process all fee items
        for (Invoice_Item__c item : allFeeItems) {
            Id customerId = item.Invoice__r.Customer_Unit__c;
            String feeType = item.Invoice__r.Invoice_Description__c;
            
            // Special handling for DP fee type - aggregate amounts
            /*if (feeType == FEE_TYPE_DP) {
                // Initialize DP totals for this customer if needed
                if (!customerTotalDPDue.containsKey(customerId)) {
                    customerTotalDPDue.put(customerId, 0);
                    customerTotalDPPaid.put(customerId, 0);
                }
                
                // Add to the aggregated totals
                Decimal dueTotalAmount = customerTotalDPDue.get(customerId);
                Decimal paidTotalAmount = customerTotalDPPaid.get(customerId);
                
                customerTotalDPDue.put(customerId, dueTotalAmount + (item.Due_Amount_Number__c != null ? item.Due_Amount_Number__c : 0));
                customerTotalDPPaid.put(customerId, paidTotalAmount + (item.Paid_Amount__c != null ? item.Paid_Amount__c : 0));
                
                System.debug('Aggregating DP for customer ' + customerId + 
                            ' - Due amount: ' + item.Due_Amount_Number__c + 
                            ', Paid amount: ' + item.Paid_Amount__c + 
                            ', Running totals: Due=' + customerTotalDPDue.get(customerId) + 
                            ', Paid=' + customerTotalDPPaid.get(customerId));
            } else {*/////Commented by Komal s as code is not present in prod
                // For non-DP fees, check if fully paid as before
                Boolean isPaid = isItemFullyPaid(item, feeType);
                System.debug('Processing fee item - Customer: ' + customerId + ', Fee Type: ' + feeType + ', Is Paid: ' + isPaid +
                ', Due: ' + item.Due_Amount_Number__c + ', Paid: ' + item.Paid_Amount__c);
                /*System.debug('Processing non-DP fee item - Customer: ' + customerId + 
                            ', Fee Type: ' + feeType + 
                            ', Is Paid: ' + isPaid + 
                            ', Due: ' + item.Due_Amount_Number__c + 
                            ', Paid: ' + item.Paid_Amount__c);*/ ////Commented by Komal s as code is not present in prod
                
                // Initialize map for this customer if needed
                if (!customerFeeStatus.containsKey(customerId)) {
                    System.debug('Initializing fee status map for customer: ' + customerId);
                    customerFeeStatus.put(customerId, new Map<String, Boolean>());
                }
                
                // Store payment status (true if paid, false if not)
                Map<String, Boolean> feeMap = customerFeeStatus.get(customerId);
                
                // If we already have a status for this fee type, only update if the new status is paid
                // This handles cases where there might be multiple invoice items for the same fee type
                if (!feeMap.containsKey(feeType) || isPaid) {
                    System.debug('Setting fee status for customer ' + customerId + ' and fee type ' + feeType + ' to ' + isPaid);
                    feeMap.put(feeType, isPaid);
                } else {
                    System.debug('Keeping existing fee status for customer ' + customerId + ' and fee type ' + feeType);
                }
            //}
        }
        
        // Now handle the aggregated DP payments
        /*for (Id customerId : customerTotalDPDue.keySet()) {
            // Initialize fee status map for this customer if needed
            if (!customerFeeStatus.containsKey(customerId)) {
                System.debug('Initializing fee status map for customer (DP processing): ' + customerId);
                customerFeeStatus.put(customerId, new Map<String, Boolean>());
            }
            
            Decimal totalDPDue = customerTotalDPDue.get(customerId);
            Decimal totalDPPaid = customerTotalDPPaid.get(customerId);
            
            // Calculate DP payment percentage across all DP invoices
            Boolean isDPFullyPaid = false;
            if (totalDPDue > 0) {
                Decimal paymentPercentage = (totalDPPaid / totalDPDue) * 100;
                isDPFullyPaid = (paymentPercentage >= 95);
                
                System.debug('Customer ' + customerId + 
                            ' - Total DP Due: ' + totalDPDue + 
                            ', Total DP Paid: ' + totalDPPaid + 
                            ', Payment Percentage: ' + paymentPercentage + 
                            '%, Is DP Fully Paid? ' + isDPFullyPaid);
            }
            
            // Store the aggregate DP payment status
            customerFeeStatus.get(customerId).put(FEE_TYPE_DP, isDPFullyPaid);
        }*/ //Commented by Komal S as code is not present in production
        
        // Print overall status for debugging
        for (Id customerId : customerFeeStatus.keySet()) {
            System.debug('Final fee status for customer ' + customerId + ': ' + customerFeeStatus.get(customerId));
        }
        
        // Now update customer units based on fee payment status
        System.debug('Updating customer units based on fee payment status');
        updateCustomerUnits(customerFeeStatus, FEE_TYPE_DP, FEE_TYPE_REGISTRATION, FEE_TYPE_ADMINISTRATION);
        
        System.debug('END checkCustomerUnitFeeStatus');
    }
    
    /**
     * Check if an invoice item is fully paid
     * @param item Invoice item to check
     * @return True if fully paid, false otherwise
     */
    private static Boolean isItemFullyPaid(Invoice_Item__c item, String feeType) {
        System.debug('START isItemFullyPaid - Item: ' + item.Id + ', Fee Type: ' + feeType + 
                    ', Due: ' + item.Due_Amount_Number__c + ', Paid: ' + item.Paid_Amount__c);
        
        if (item.Due_Amount_Number__c == null || item.Paid_Amount__c == null) {
            System.debug('END isItemFullyPaid - Missing due amount or paid amount, returning false');
            return false;
        }
        
        // We no longer need special DP handling here since DP is handled via aggregation
        // in the checkCustomerUnitFeeStatus method
        
        // Check if paid amount equals or exceeds due amount (with tolerance for rounding)
        // For DP, consider it paid if 95% or more has been paid
        if (feeType == 'DP') {
            // Calculate payment percentage       
            Decimal paymentPercentage = (item.Paid_Amount__c / item.Due_Amount_Number__c) * 100;       
            Boolean isDpPaid = (paymentPercentage >= 95);       
            System.debug('DP payment percentage: ' + paymentPercentage + '%, Is considered paid? ' + isDpPaid);       
            return isDpPaid;
        
        } else {       
            // For other fee types, check if paid amount equals or exceeds due amount (with tolerance for rounding)
            Decimal tolerance = 0.01;
            Boolean isPaid = (item.Paid_Amount__c >= item.Due_Amount_Number__c - tolerance);
            
            System.debug('END isItemFullyPaid - Is fully paid? ' + isPaid);
            return isPaid;
        }
    }
    
    /**
     * Update customer units based on their fee payment status
     * @param customerFeeStatus Map of customer ID to fee payment status
     * @param feeTypeDP DP fee type string
     * @param feeTypeReg Registration fee type string
     * @param feeTypeAdmin Administration fee type string
     */
    private static void updateCustomerUnits(Map<Id, Map<String, Boolean>> customerFeeStatus, 
                                       String feeTypeDP, String feeTypeReg, String feeTypeAdmin) {
        System.debug('START updateCustomerUnits - Customers to update: ' + customerFeeStatus.size());
        
        // Collect customer units to update
        List<Customer_Unit__c> unitsToUpdate = new List<Customer_Unit__c>();
        
        for (Id customerId : customerFeeStatus.keySet()) {
            Map<String, Boolean> feeMap = customerFeeStatus.get(customerId);
            
            // Check status for each fee type
            Boolean isDpPaid = feeMap.containsKey(feeTypeDP) ? feeMap.get(feeTypeDP) : false;
            Boolean isRegistrationPaid = feeMap.containsKey(feeTypeReg) ? feeMap.get(feeTypeReg) : false;
            Boolean isAdminPaid = feeMap.containsKey(feeTypeAdmin) ? feeMap.get(feeTypeAdmin) : false;
            
            System.debug('Customer ' + customerId + ' fee status - DP Paid: ' + isDpPaid + 
                        ', Registration Paid: ' + isRegistrationPaid + ', Admin Paid: ' + isAdminPaid);
            
            // Calculate overall status
            String overallStatus = calculateFeePaymentStatus(isDpPaid, isRegistrationPaid, isAdminPaid);
            System.debug('Calculated overall fee status: ' + overallStatus);
            
            // Set DP_OK__c to true when all checkboxes are true
            Boolean allFeesPaid = isDpPaid && isRegistrationPaid && isAdminPaid;
            
            // Create appropriate customer unit update
            Customer_Unit__c unitUpdate = new Customer_Unit__c(
                Id = customerId,
              //  DP_Paid__c = isDpPaid,
                Registration_Fees_Paid__c = isRegistrationPaid,
                Administration_Fees_Paid__c = isAdminPaid
              //  DP_OK__c = allFeesPaid
                //Fee_Payment_Status__c = overallStatus
            );
            
            System.debug('Adding customer unit to update: ' + customerId);
            unitsToUpdate.add(unitUpdate);
        }
        
        // Update customer units if needed
        if (!unitsToUpdate.isEmpty()) {
            try {
                System.debug('Updating ' + unitsToUpdate.size() + ' customer units');
                update unitsToUpdate;
                System.debug('Successfully updated customer units with fee payment status');
            } catch(Exception e) {
                System.debug('ERROR updating customer units: ' + e.getMessage() + ', Stack trace: ' + e.getStackTraceString());
            }
        } else {
            System.debug('No customer units to update');
        }
        
        System.debug('END updateCustomerUnits');
    }
    
    /**
     * Calculate fee payment status string based on which fees are paid
     * @param isDpPaid Is Down Payment fully paid
     * @param isRegistrationPaid Is Registration Fee fully paid
     * @param isAdministrationPaid Is Administration Fee fully paid
     * @return Status string
     */
    private static String calculateFeePaymentStatus(Boolean isDpPaid, Boolean isRegistrationPaid, Boolean isAdministrationPaid) {
        System.debug('START calculateFeePaymentStatus - DP Paid: ' + isDpPaid + 
                    ', Registration Paid: ' + isRegistrationPaid + ', Admin Paid: ' + isAdministrationPaid);
        
        String status;
        
        // All fees paid
        if (isDpPaid && isRegistrationPaid && isAdministrationPaid) {
            status = 'All Fees Paid';
        } else {
            // Calculate partial payment status
            List<String> paidFees = new List<String>();
            
            if (isDpPaid) paidFees.add('DP');
            if (isRegistrationPaid) paidFees.add('Registration');
            if (isAdministrationPaid) paidFees.add('Administration');
            
            if (!paidFees.isEmpty()) {
                status = String.join(paidFees, ', ') + ' Paid';
            } else {
                // No fees paid
                status = 'No Fees Paid';
            }
        }
        
        System.debug('END calculateFeePaymentStatus - Determined status: ' + status);
        return status;
    }
    
    /*public static void updateCustomerUnitFields(Map<Id, Invoice_Item__c> recordOldMap, Map<Id, Invoice_Item__c> recordNewMap)
    {
        system.debug('*****updateCustomerUnitFields method ');
        map<Id, Date> mapCuInvoiceDate = new map<Id, Date>();
        for(Invoice_Item__c loopInvoiceItem :recordNewMap.values())
        { 
            if(loopInvoiceItem.Paid_Amount__c > 0 && loopInvoiceItem.Paid_Amount__c != recordOldMap.get(loopInvoiceItem.Id).Paid_Amount__c ) 
            {   mapCuInvoiceDate.put(loopInvoiceItem.Customer_Unit_Id__c, loopInvoiceItem.Invoice_Due_Date__c); }
        }
        
        list<Customer_Unit__c> LstCu = new list<Customer_Unit__c>();
        LstCu = [SELECT Id, First_Installment_Paid_date__c, Latest_Installment_Paid_date__c FROM Customer_Unit__c WHERE Id IN :mapCuInvoiceDate.keyset()];
        
        list<Customer_Unit__c> LstCuUpdate = new list<Customer_Unit__c>();
        for(Customer_Unit__c loopcu :LstCu)
        {
            if(mapCuInvoiceDate.get(loopcu.Id) != null)
            {
                 if(loopCu.First_Installment_Paid_date__c == null) 
                  loopCu.First_Installment_Paid_date__c = mapCuInvoiceDate.get(loopcu.Id);
                else
                  loopCu.Latest_Installment_Paid_date__c = mapCuInvoiceDate.get(loopcu.Id);
            }
            LstCuUpdate.add(loopcu);            
            system.debug('*****LstCuUpdate : ' +LstCuUpdate);
        }
        if(LstCuUpdate.size() > 0) update LstCuUpdate;
    }*/
    
    public static void updateInvoiceItemFieldsFromParent(List<Invoice_Item__c> newList)
    {
        //Updating Transction Type vat 
        Set<Id> txTypeIds = new Set<Id>();
        map<string, decimal> vatType = new map<string, decimal>{
            'Standard Vat' => 5,
            'N/A'  => 0,
            'Out of Scope'   => 0, 
            'Zero Rated' => 0
        };
    
        for (Invoice_Item__c loopInvItem : newList) {
            if (loopInvItem.Invoice__r.Transaction_Type__c != null) {
                txTypeIds.add(loopInvItem.Invoice__r.Transaction_Type__c);
            }
        }
        if (txTypeIds.isEmpty()) return;
    
        // Step 2: Query all relevant parent records
        Map<Id, Transaction_Type__c> maptxTypeById = new Map<Id, Transaction_Type__c>(
            [SELECT Id, VAT_Type__c 
             FROM Transaction_Type__c 
             WHERE Id IN :txTypeIds]
        );
    
        // Step 3: Populate child fields using parent data
        for (Invoice_Item__c loopInvItem : newList) {
            Transaction_Type__c transTypeRec = maptxTypeById.get(loopInvItem.Invoice__r.Transaction_Type__c);
            if (transTypeRec != null) {
                loopInvItem.VAT__c = vatType.get(transTypeRec.VAT_Type__c);
            }
        }
    }
    

    /*public static void updateSyncToOracleOnInvoice(List<Invoice_Item__c> newItemList, Map<Id, Invoice_Item__c> oldItemsMap) {
        Set<Id> invoiceIdsToUpdate = new Set<Id>();
        for (Invoice_Item__c objInvoiceItem : newItemList) {
            if (objInvoiceItem.Invoice__c != null) {
                invoiceIdsToUpdate.add(objInvoiceItem.Invoice__c);
            }
        }
        if (!invoiceIdsToUpdate.isEmpty()) {
            List<Invoice__c> invoiceList = [Select Id,Sync_Invoice_to_Oracle__c,Invoice_Category__c 
                                            From Invoice__c
                                            Where Id IN:invoiceIdsToUpdate];
            List<Invoice__c> invoicesToUpdate = new List<Invoice__c>();
            for (Invoice__c objInv : invoiceList) {
                if(objInv.Sync_Invoice_to_Oracle__c == false && objInv.Invoice_Category__c=='Actual') {
                    invoicesToUpdate.add(new Invoice__c(
                        Id = objInv.Id,
                        Sync_Invoice_to_Oracle__c = true
                    ));
                }
    
            }
            
            update invoicesToUpdate;
        }
    }*/
}