public with sharing class CreateFTHomePageController {

    @auraEnabled
    public static Boolean checkForActiveCases(String salesBookingId, String targetSB){
        String statusLabel = System.Label.Closing_Values_For_Case;
        List<String> statusValues = statusLabel.split(',');
        List<Case> caseList = [SELECT Id, CaseNumber, Status FROM Case WHERE Sales_Booking__c =: salesBookingId AND  New_Sales_Booking__c=:targetSB AND Status NOT IN: statusValues AND RecordType.Name =: 'Fund Transfer'];
        Boolean activeCasesFound = caseList.size() > 0 ? true : false;
        String bypass = System.Label.bypass_active_case_validation;
        activeCasesFound = bypass == 'true' ? false : activeCasesFound;
        return activeCasesFound;
    }
    @AuraEnabled
    public static Boolean getUnitActiveStatus(String salesBookingId){
        Boolean isInactive = false;
        Customer_Unit__c cu = [SELECT Id, Unit_Active__c FROM Customer_Unit__c WHERE Sales_Booking__c =: salesBookingId LIMIT 1];
        if(cu!=null){
            isInactive = cu.Unit_Active__c != 'Yes' ? true : false;
        }
        return isInactive;
    }
    @AuraEnabled
    public static List<DocList> getDocuments(){
        List<CRM_MANDatory_Document__mdt> myMetadataRecords = [SELECT Id, Document_Type__c, Is_Required__c,Buyer_Type__c,Support_Process__c FROM CRM_MANDatory_Document__mdt WHERE Support_Process__c IN ('Fund Transfer', 'FGR Fund Transfer')];
        List<DocList> dcList = new List<DocList>();
        for(CRM_MANDatory_Document__mdt record : myMetadataRecords) {
            DocList tempDoc = new DocList();
            tempDoc.docName = record.Document_Type__c;
            tempDoc.required = record.Is_Required__c;
            tempDoc.supportProcess = record.Support_Process__c;
            dcList.add(tempDoc);
        }
        return dcList;
    }
    // @AuraEnabled(cacheable=true)
    // public static Case getCaseJSONData(Id caseId) {
        //     Case caseRecord = null;
        //     if(!String.isBlank(caseId)){
            //         caseRecord = [SELECT Id, RecordTypeId, RecordType.DeveloperName, JSON_Data__c FROM Case WHERE Id = :caseId LIMIT 1];
        //     }
        //      return caseRecord;
    // }

    @AuraEnabled(cacheable=true)
    public static List<jsonWrapper> getCaseJSONData(Id caseId) {
        List<jsonWrapper> result = new List<jsonWrapper>();

        if (String.isBlank(caseId)) {
            return result;
        }

        Case caseRecord = [
            SELECT Id, JSON_Data__c, Recordtype.DeveloperName,Receipt__r.Name,Receipt__c,Receipt__r.Unapplied_Amount__c
            FROM Case
            WHERE Id = :caseId
            LIMIT 1
        ];

        Set<Id> receiptIds = new Set<Id>();
        Set<Id> creditMemoIds = new Set<Id>();

        if (!String.isBlank(caseRecord.JSON_Data__c)) {
            List<Object> rawList = (List<Object>) JSON.deserializeUntyped(caseRecord.JSON_Data__c);

            for (Object obj : rawList) {
                Map<String, Object> entry = (Map<String, Object>) obj;

                Boolean isAPInvoice = entry.containsKey('isAPInvoice') ? (Boolean) entry.get('isAPInvoice') : false;

                if (!isAPInvoice && entry.containsKey('Id')) {
                    receiptIds.add((String)entry.get('Id'));
                } else if (entry.containsKey('CreditMemoId')) {
                    creditMemoIds.add((String)entry.get('CreditMemoId'));
                }
            }
        }

        Map<Id, Receipt__c> receiptsMap = new Map<Id, Receipt__c>(
            [SELECT Id, Name, Applied_Amount_Number__c, Unapplied_Amount__c, Receipt_Amount_Number__c
            FROM Receipt__c
            WHERE Id IN :receiptIds]
            );

        Map<Id, Credit_Memo__c> creditMemosMap = new Map<Id, Credit_Memo__c>(
            [SELECT Id, Name, Applied_Amount_Number__c, Unapplied_Amount__c, Credit_Amount_Number__c
            FROM Credit_Memo__c
            WHERE Id IN :creditMemoIds]
            );

        // Use JSON_Data__c only to get "amountToTransfer" and preserve original order
        List<Object> originalList = (List<Object>) JSON.deserializeUntyped(caseRecord.JSON_Data__c);

        for (Object obj : originalList) {
            Map<String, Object> entry = (Map<String, Object>) obj;
            jsonWrapper wrapper = new jsonWrapper();
            Object amountObj;

            if (caseRecord.RecordType.DeveloperName == 'Fund_Transfer') {
                amountObj = entry.containsKey('amountToTransfer') ? entry.get('amountToTransfer') : null;
            } else if (caseRecord.RecordType.DeveloperName == 'Refund') {
                amountObj = entry.containsKey('refundAmount') ? entry.get('refundAmount') : null;
            }
            else if(caseRecord.RecordType.DeveloperName == 'Receipt_Multi_Allocation') {
                amountObj = entry.containsKey('amountToTransfer') ? entry.get('amountToTransfer') : null;
            }
            else if(caseRecord.RecordType.DeveloperName == 'POP') {
                amountObj = entry.containsKey('amountToTransfer') ? entry.get('amountToTransfer') : null;
            } else if(caseRecord.RecordType.DeveloperName == 'FGR_Fund_Transfer') {
                amountObj = entry.containsKey('amountToTransfer') ? entry.get('amountToTransfer') : null;
            }

            if (amountObj instanceof Decimal) {
                wrapper.amountToTransfer = String.valueOf((Decimal) amountObj);
            } else if (amountObj instanceof Integer) {
                wrapper.amountToTransfer = String.valueOf((Integer) amountObj);
            } else if (amountObj instanceof Long) {
                wrapper.amountToTransfer = String.valueOf((Long) amountObj);
            } else if (amountObj instanceof String) {
                wrapper.amountToTransfer = (String) amountObj;
            } else {
                wrapper.amountToTransfer = '0';
            }
            
            Boolean isAPInvoice = entry.containsKey('isAPInvoice') ? (Boolean) entry.get('isAPInvoice') : false;
            if(caseRecord.RecordType.DeveloperName == 'Receipt_Multi_Allocation') {
                 if (entry.containsKey('Id')) {
                     Id recId = (String) entry.get('Id');
                     Receipt__c r = receiptsMap.get(recId);
                     wrapper.Id = r.Id;
                     wrapper.Name = r.Name;
                     wrapper.SalesBookingId = String.valueOf(entry.get('Sales_Booking__c'));
                     wrapper.CustomerUnitId = String.valueOf(entry.get('Customer_Unit__c'));
                     wrapper.SalesBookingName = String.valueOf(entry.get('SalesBookingName'));
                     wrapper.UnappliedAmount =  r.Unapplied_Amount__c;
                     wrapper.RecType = caseRecord.Recordtype.DeveloperName;
                 }
            }
            else if(caseRecord.RecordType.DeveloperName == 'POP') {
                 //if (entry.containsKey('Id')) {
                     //Id recId = (String) entry.get('Id');
                     //Receipt__c r = receiptsMap.get(caseRecord.Receipt__c);
                     wrapper.Id = caseRecord.Receipt__r.Id;
                     wrapper.Name = caseRecord.Receipt__r.Name;
                     wrapper.SalesBookingId = String.valueOf(entry.get('Sales_Booking__c'));
                     wrapper.CustomerUnitId = String.valueOf(entry.get('Customer_Unit__c'));
                     wrapper.SalesBookingName = String.valueOf(entry.get('SalesBookingName'));
                     wrapper.UnappliedAmount =  caseRecord.Receipt__r.Unapplied_Amount__c;
                     wrapper.RecType = caseRecord.Recordtype.DeveloperName;
                // }
            } 
            else if(isAPInvoice) {
                wrapper.Id = (String) entry.get('Id');
                wrapper.Name = String.valueOf(entry.get('Name'));
                wrapper.UnappliedAmount = (entry.get('Due_Amount__c') != null) ? 
                                                Decimal.valueOf(String.valueOf(entry.get('Due_Amount__c'))) : 0;

                wrapper.ReceiptAmount = entry.containsKey('Amount_Paid__c') && entry.get('Amount_Paid__c') != null
                                                ? Decimal.valueOf(String.valueOf(entry.get('Amount_Paid__c')))
                                                : 0;

                wrapper.CustomerUnitId = String.valueOf(entry.get('Customer_Unit__c'));
                wrapper.AppliedAmount = entry.containsKey('Balance_To_Pay__c')
                                                ? Decimal.valueOf(String.valueOf(entry.get('Balance_To_Pay__c')))
                                                : 0;
                wrapper.fgrPaymentScheduleId = entry.containsKey('FGR_Payment_Schedule__c') 
                                                ? String.valueOf(entry.get('FGR_Payment_Schedule__c')) : null;
                wrapper.fgrPSName = entry.containsKey('FGR_Payment_Schedule_Name') 
                                        ? String.valueOf(entry.get('FGR_Payment_Schedule_Name')) : null;
                wrapper.RecType = caseRecord.RecordType.DeveloperName;
                wrapper.isAPInvoice = true;
            }
            else {
                if (entry.containsKey('Id')) {
                    Id recId = (String) entry.get('Id');
                    if (receiptsMap.containsKey(recId)) {
                        Receipt__c r = receiptsMap.get(recId);
                        wrapper.Id = r.Id;
                        wrapper.Name = r.Name;
                        wrapper.AppliedAmount = r.Applied_Amount_Number__c;
                        wrapper.UnappliedAmount = r.Unapplied_Amount__c;
                        wrapper.ReceiptAmount = r.Receipt_Amount_Number__c;
                        wrapper.RecType = caseRecord.Recordtype.DeveloperName;
                    }
                } else if (entry.containsKey('CreditMemoId')) {
                    Id cmId = (String) entry.get('CreditMemoId');
                    if (creditMemosMap.containsKey(cmId)) {
                        Credit_Memo__c cm = creditMemosMap.get(cmId);
                        wrapper.CreditMemoId = cm.Id;
                        wrapper.Name = cm.Name;
                        wrapper.AppliedAmount = cm.Applied_Amount_Number__c;
                        wrapper.UnappliedAmount = cm.Unapplied_Amount__c;
                        wrapper.CreditAmount = cm.Credit_Amount_Number__c;
                        wrapper.RecType = caseRecord.Recordtype.DeveloperName;
                    }
                }
            }
            result.add(wrapper);
        }
        return result;
    }
    @AuraEnabled
    public static Boolean checkHeadOfSales(String bookiId){
        Boolean result = false;
        if(!String.isBlank(bookiId)){
            List<Sales_Booking__c> bookiList = [SELECT Id,Head_of_Sales__c FROM Sales_Booking__c WHERE Id = :bookiId];
            result = (!bookiList.isEmpty() && bookiList[0]?.Head_of_Sales__c != null) ? true : false;
        }
        return result;
    }

    @InvocableMethod(label='Create Transactions' description='Create Transactions')
    public static List<String> createTransactions(List<String> jsonData) {
        List<String> messages = new List<String>();
        Set<Id> recursiveIds = new Set<Id>();
        String message = 'Success';
        
        if (jsonData != null && !jsonData.isEmpty()) {
            try {
                System.debug('jsonData==>' + jsonData);
                Map<String, Object> dataMap = (Map<String, Object>) JSON.deserializeUntyped(jsonData[0]);
                String caseId = (String) dataMap.get('case');
                
                if (!String.isBlank(caseId)) {
                    Case caseObj = [SELECT Id, JSON_Data__c FROM Case WHERE Id = :caseId LIMIT 1];
                    
                    if (!String.isBlank(caseObj.JSON_Data__c)) {
                        System.debug('caseObj.JSON_Data__c ==> ' + caseObj.JSON_Data__c);
                        List<Object> rawList = (List<Object>) JSON.deserializeUntyped(caseObj.JSON_Data__c);
                        Set<Id> receiptIds = new Set<Id>();
                        Set<Id> cmIds = new Set<Id>();
                        List<Receipt__c> receiptsList = new List<Receipt__c>();
                        List<Credit_Memo__c> cmList = new List<Credit_Memo__c>();
                        List<Transaction__c> transactionRecords = new List<Transaction__c>();
                        
                        for (Object item : rawList) {
                            Map<String, Object> receipt = (Map<String, Object>) item;
                            
                            if ((receipt.containsKey('Id') || receipt.containsKey('CreditMemoId')) && receipt.containsKey('amountToTransfer')) {
                                String rcId = (String) receipt.get('Id') != null ? (String) receipt.get('Id') : '';
                                String cmId = (String) receipt.get('CreditMemoId') != null ? (String) receipt.get('CreditMemoId') : '';
                                Transaction__c tc = new Transaction__c();
                                
                               
                                String rcType = String.isNotBlank(rcId)?String.valueOf(Id.valueOf(rcId).getSObjectType()):'';
                                String cmType = String.isNotBlank(cmId)?String.valueOf(Id.valueOf(cmId).getSObjectType()):'';
                                system.debug('rcType>>'+rcType);
                                system.debug('cmType>>'+cmType);
                                
                                if (receipt.containsKey('Id') && String.isNotBlank(rcId) && rcType.contains('Receipt__c')){
                                    tc.Receipt__c = rcId;
                                    receiptIds.add(rcId);
                                }
                                if (receipt.containsKey('CreditMemoId') && String.isNotBlank(cmId) && cmType.contains('Credit_Memo__c')) {
                                    tc.Credit_Memo__c = cmId;
                                    cmIds.add(cmId);
                                }
                                Object amount = receipt.get('amountToTransfer');
                                if (amount != null) {
                                    tc.Amount_Number__c = Decimal.valueOf(String.valueOf(amount));
                                }
                                tc.Debit_Memo__c = (String) dataMap.get('Debit_Memo__c');
                                tc.GL_Date__c = System.today();
                                tc.Trnasaction_Date__c = System.today();
                                tc.Type__c = 'Fund Transfer';
                                transactionRecords.add(tc);
                            }
                        }
                        
                        Map<Id, Receipt__c> receiptsMap = new Map<Id, Receipt__c>([SELECT Id, Name, Unapplied_Amount__c, Fund_Transfer_Amount__c FROM Receipt__c WHERE Id IN :receiptIds]);
                        Map<Id, Credit_Memo__c> cmMap = new Map<Id, Credit_Memo__c>([SELECT Id, Name, Unapplied_Amount__c, Fund_Transfer_Amount__c FROM Credit_Memo__c WHERE Id IN :cmIds]);
                        
                        for (Object item2 : rawList) {
                            Map<String, Object> receipt2 = (Map<String, Object>) item2;
                            String rcId = (String) receipt2.get('Id') != null ? (String) receipt2.get('Id') : '';
                            String cmId = (String) receipt2.get('CreditMemoId') != null ? (String) receipt2.get('CreditMemoId') : '';
                            
                            
                            String rcType = String.isNotBlank(rcId)?String.valueOf(Id.valueOf(rcId).getSObjectType()):'';
                            String cmType = String.isNotBlank(cmId)?String.valueOf(Id.valueOf(cmId).getSObjectType()):'';
                            system.debug('rcType>>'+rcType);
                            system.debug('cmType>>'+cmType);
                            
                            if (receipt2.containsKey('Id') && receipt2.containsKey('amountToTransfer') && String.isNotBlank(rcId) && rcType.contains('Receipt__c')) {
                                Receipt__c rcpt = new Receipt__c();
                                rcpt.Id = rcId;
                                Object amount = receipt2.get('amountToTransfer');
                                if (amount != null) {
                                    Decimal refundAmount = receiptsMap.containsKey(rcId) && receiptsMap.get(rcId)?.Fund_Transfer_Amount__c != null
                                        ? receiptsMap.get(rcId).Fund_Transfer_Amount__c : 0;
                                    
                                    if (Decimal.valueOf(String.valueOf(amount)) > receiptsMap.get(rcId).Unapplied_Amount__c) {
                                        message = 'Insufficient Funds for Receipt ' + receiptsMap.get(rcId).Name;
                                        messages.add(message);
                                        return messages;
                                    }
                                    rcpt.Fund_Transfer_Amount__c = refundAmount + Decimal.valueOf(String.valueOf(amount));
                                }
                                receiptsList.add(rcpt);
                            }
                            
                            if (receipt2.containsKey('CreditMemoId') && receipt2.containsKey('amountToTransfer') && String.isNotBlank(cmId) && cmType.contains('Credit_Memo__c')) {
                                Credit_Memo__c cmObj = new Credit_Memo__c();
                                cmObj.Id = cmId;
                                Object cmAmount = receipt2.get('amountToTransfer');
                                if (cmAmount != null) {
                                    Decimal holdAmount = cmMap.containsKey(cmId) && cmMap.get(cmId)?.Fund_Transfer_Amount__c != null
                                        ? cmMap.get(cmId).Fund_Transfer_Amount__c : 0;
                                    
                                    System.debug(Decimal.valueOf(String.valueOf(cmAmount)) + '====' + cmMap.get(cmId).Unapplied_Amount__c);
                                    if (Decimal.valueOf(String.valueOf(cmAmount)) > cmMap.get(cmId).Unapplied_Amount__c) {
                                        message = 'Insufficient Funds for Credit Memo ' + cmMap.get(cmId).Name;
                                        messages.add(message);
                                        return messages;
                                    }
                                    cmObj.Fund_Transfer_Amount__c = holdAmount + Decimal.valueOf(String.valueOf(cmAmount));
                                }
                                cmList.add(cmObj);
                            }
                        }
                        
                        if (!transactionRecords.isEmpty()) {
                            insert transactionRecords;
                            System.debug('Inserted ' + transactionRecords.size() + ' transactions.');
                        } else {
                            System.debug('No valid receipt records found in JSON.');
                        }
                        
                        if (!receiptsList.isEmpty()) {
                            update receiptsList;
                            System.debug('Updated ' + receiptsList.size() + ' receiptsList.');
                        }
                        
                        if (!cmList.isEmpty()) {
                            update cmList;
                            System.debug('Updated ' + cmList.size() + ' cmList.');
                        }
                    }
                }
                messages.add(message);
                return messages;

            } catch (Exception ex) {
                System.debug('Error while creating transactions: ' + ex.getMessage());
                messages.add('Error: ' + ex.getMessage());
                return messages;
            }
        }
        // if jsonData is null or empty
        messages.add('No data provided');
        return messages;
    }


    @AuraEnabled(cacheable=true)
    public static List<Payment_Line_Item__c> getUninvoicedPaymentLines(Id caseId) {
        // Step 1: Retrieve the Case record
        Case caseRecord = [SELECT Id, Existing_Customer_Unit__c FROM Case WHERE Id = :caseId LIMIT 1];

        if (caseRecord == null || caseRecord.Existing_Customer_Unit__c == null) {
            throw new AuraHandledException('No associated Customer Unit found for the case.');
        }

        // Step 2: Get Existing Customer Unit
        Customer_Unit__c customerUnit = [SELECT Id FROM Customer_Unit__c 
                                                  WHERE Id = :caseRecord.Existing_Customer_Unit__c LIMIT 1];

        if (customerUnit == null || customerUnit.Id == null) {
            throw new AuraHandledException('No selected payment plan found for the customer unit.');
        }

        // Step 3: Get Active Selected Payment Plan (ensure it is active)
        Selected_Payment_Plan__c paymentPlan = [SELECT Id, Name FROM Selected_Payment_Plan__c 
                                                 WHERE Customer_Unit__c = :customerUnit.Id AND Is_Active__c = true LIMIT 1];

        if (paymentPlan == null) {
            throw new AuraHandledException('No active payment plan found for the selected customer unit.');
        }

        // Step 4: Retrieve Payment Line Items for the selected active Payment Plan where Invoice_Generated__c = false
        List<Payment_Line_Item__c> uninvoicedPaymentLines = [
            SELECT Id, Name, Payment_Date__c, Total_Amount_Incl_VAT__c, Selected_Payment_Plan__c
            FROM Payment_Line_Item__c 
            WHERE Selected_Payment_Plan__c = :paymentPlan.Id AND Invoice_Generated__c = false
        ];

        // Return the filtered list of uninvoiced payment lines
        return uninvoicedPaymentLines;
    }

    @AuraEnabled
    public static void submitInvoices(List<Id> paymentLineItemIds) {
        // Implement logic to generate invoices
    }

    @AuraEnabled
    public static List<ReceiptWrapper> getFilteredReceiptRecords(Filter obj){
        System.debug('Filter obj '+obj);
        String query = 'SELECT Id,Name,Customer_Unit__c,Customer_Name__c,Sales_Booking__c,Customer_Unit__r.Name,Unapplied_Amount__c,Applied_Amount_Number__c,Receipt_Amount_Number__c,Receipt_Date__c, Fund_available_for_FT_Refund__c FROM Receipt__c';
        String creditMemoQuery = 'SELECT Id,Name,Customer_Unit__c,Customer_Name__c,Sales_Booking__c,Customer_Unit__r.Name,Unapplied_Amount__c,Applied_Amount_Number__c,Credit_Amount_Number__c, Credit_Memo_Date__c,Fund_available_for_FT_Refund__c FROM Credit_Memo__c';
        String apInvoiceQuery = 'SELECT Id, Name, Amount_Paid__c, Customer_Unit__c, Customer_Unit__r.Name, Due_Amount__c, Invoice_Date__c, Balance_To_Pay__c, Funds_On_Hold__c, FGR_Payment_Schedule__c, FGR_Payment_Schedule__r.Name from AP_Invoice__c';

        List<String> conditions = new List<String>();
        List<ReceiptWrapper> results = new List<ReceiptWrapper>();
        Boolean bothDate =false;
        if (obj.cuId != null) {
            Id cuId = obj.cuId;
            conditions.add('Sales_Booking__c = :cuId');
        }
        if (obj.custName != null) {
            String custName = obj.custName;
            String searchTerm = '%'+custName+'%';
            conditions.add('Customer_Name__c LIKE : searchTerm ');
        }
        if (!conditions.isEmpty()) {
            query += ' WHERE ' + String.join(conditions, ' AND ');
            creditMemoQuery += ' WHERE ' + String.join(conditions, ' AND ');
            apInvoiceQuery += ' WHERE ' + String.join(conditions, ' AND ');
        }
        query += ' AND Unapplied_Amount__c > 0 AND Receipt_Status__c != \'Cancelled\' AND Is_Receipt_Reversed__c = false and Oracle_Receipt_Status__c = \'CLEARED\' ORDER BY createdDate DESC LIMIT 100 ';
        creditMemoQuery += ' AND Unapplied_Amount__c > 0 and cancelled__c=false ORDER BY createdDate DESC LIMIT 100 ';
        apInvoiceQuery += ' AND Cancelled__c = false and Balance_To_Pay__c > 0 AND Invoice_Type__c = \'FGR\' ';
        System.debug('query: ' + query);
        System.debug('creditMemoQuery: ' + creditMemoQuery);
        List<Receipt__c> receipts = Database.query(query);
        List<Credit_Memo__c> creditMemos = Database.query(creditMemoQuery);
        List<AP_Invoice__c> apInvoices = Database.query(apInvoiceQuery);
        Set<Id> receiptIds = new Set<Id>();
        Set<Id> creditIds = new Set<Id>();
        Set<Id> apInvoiceIds = new Set<Id>();
        for (Receipt__c r : receipts) {
            receiptIds.add(r.Id);
        }
        for (Credit_Memo__c c : creditMemos) {
            creditIds.add(c.Id);
        }
        for (AP_Invoice__c c : apInvoices) {
            apInvoiceIds.add(c.Id);
        }

        // Fetch open Case_Units__c related to those receipts
        Map<Id, Decimal> receiptToCaseUnitsMap = new Map<Id, Decimal>();
        if (!receiptIds.isEmpty() || !creditIds.isEmpty()) {
            List<Case_Unit__c> caseUnits = [
                SELECT Id, Amount__c, Receipt__c, Case__r.Status, Credit_Memo__c
                FROM Case_Unit__c
                WHERE (Receipt__c IN :receiptIds OR Credit_Memo__c IN :creditIds)
                AND Case__r.Status NOT IN ('Closed', 'Rejected')
            ];

            for (Case_Unit__c cu : caseUnits) {
                if (!receiptToCaseUnitsMap.containsKey(cu.Receipt__c) && cu.Receipt__c != null) {
                    receiptToCaseUnitsMap.put(cu.Receipt__c, 0);
                } else if (!receiptToCaseUnitsMap.containsKey(cu.Credit_Memo__c) && cu.Credit_Memo__c != null){
                    receiptToCaseUnitsMap.put(cu.Credit_Memo__c, 0);
                }
                decimal amt = receiptToCaseUnitsMap.containsKey(cu.Receipt__c) ? receiptToCaseUnitsMap.get(cu.Receipt__c) : (receiptToCaseUnitsMap.containsKey(cu.Credit_Memo__c) ? receiptToCaseUnitsMap.get(cu.Credit_Memo__c) : 0);
                Id parentid = receiptToCaseUnitsMap.containsKey(cu.Receipt__c) ? cu.Receipt__c : cu.Credit_Memo__c;
                receiptToCaseUnitsMap.put(parentid, cu.Amount__c+amt);
            }
            for (Receipt__c rec : receipts) {
                ReceiptWrapper wrap = new ReceiptWrapper();
                wrap.receipt = rec;
                wrap.receiptId = receiptToCaseUnitsMap.containsKey(rec.Id) ? rec.Id : null;
                wrap.totalCaseUnitAmount = receiptToCaseUnitsMap.containsKey(rec.Id) ? receiptToCaseUnitsMap.get(rec.Id) : 0;
                results.add(wrap);
            }
            for (Credit_Memo__c cm : creditMemos) {
                ReceiptWrapper wrap = new ReceiptWrapper();
                wrap.creditMemo = cm;
                wrap.receiptId = receiptToCaseUnitsMap.containsKey(cm.Id) ? cm.Id : null;
                wrap.totalCaseUnitAmount = receiptToCaseUnitsMap.containsKey(cm.Id) ? receiptToCaseUnitsMap.get(cm.Id) : 0;
                results.add(wrap);
            }
        }

        for (AP_Invoice__c ap : apInvoices) {
            ReceiptWrapper wrap = new ReceiptWrapper();
            wrap.apInvoice = ap;
            wrap.receiptId = ap.Id;
            wrap.totalCaseUnitAmount = 0;
            results.add(wrap);
        }
        System.System.debug('*****result : ' +results);
        System.System.debug('*****result size : ' +results.size());
        return results;
    }
    @AuraEnabled
    public static Case createFundTransferCase(Case jsonData, Boolean isCustomerPOA, Id targetCustomerUnit, Id selectedCU) {
        Case c = jsonData;        
        // Sales_Booking__c sourceBooking = [SELECT ID, DP_OK__c FROM Sales_Booking__c WHERE ID =: selectedCU LIMIT 1];
        // if(sourceBooking.DP_OK__c = true){
        //     c.Status = 'Pending for Collection Head Approval';
        // }
        
        if(targetCustomerUnit != null){
            Customer_Unit__c newCU = [SELECT Id FROM Customer_Unit__c WHERE Sales_Booking__c = :targetCustomerUnit LIMIT 1];
            c.New_Customer_Unit__c = newCU.Id;
        }
        
        if(selectedCU != null){
            Customer_Unit__c existingCU = [SELECT Id, Account__c FROM Customer_Unit__c WHERE Sales_Booking__c = :selectedCU LIMIT 1];
            c.Existing_Customer_Unit__c = existingCU.Id;
            if(existingCU.Account__c != null){
                c.AccountId = existingCU.Account__c;
            } else {
                Sales_Booking__c booking = [SELECT Account__c FROM Sales_Booking__c WHERE Id = :selectedCU LIMIT 1];
                c.AccountId = booking.Account__c;
            }
            List<Buyer__c> primaryBuyers = [SELECT Id FROM Buyer__c WHERE Sales_Booking__c = :selectedCU AND Primary_Party__c = true LIMIT 1];
            if(!primaryBuyers.isEmpty()){
                c.Buyer__c = primaryBuyers[0].Id;
            }
        }
        c.Status = 'New';
        insert c;
        System.System.debug('Case Id  : ' +c.Id);

        // Parse JSON into a list of wrapper objects
        List<Object> rawList = (List<Object>) JSON.deserializeUntyped(c.JSON_Data__c);
        List<Case_Unit__c> caseUnitsToInsert = new List<Case_Unit__c>();
        Set<Id> receiptIds = new Set<Id>();
        Set<Id> creditIds = new Set<Id>();
        Set<Id> apInvoiceIds = new Set<Id>();

        Set<Id> fgrPaymentScheduleIds = new Set<Id>();
        Map<Case_Unit__c, Id> caseUnitToScheduleMap = new Map<Case_Unit__c, Id>();
        for (Object rawEntry : rawList) {
            Map<String, Object> entry = (Map<String, Object>) rawEntry;
            Case_Unit__c cu = new Case_Unit__c();
            cu.Case__c = c.Id;
            if (entry.containsKey('Customer_Unit__c')) {
                String cuId = (String) entry.get('Customer_Unit__c');
                if (String.isNotBlank(cuId)) {
                    cu.Customer_Unit__c = cuId;
                }
            }
            cu.Amount__c = (Decimal) entry.get('amountToTransfer');
            String rcId =  String.ValueOf(entry.get('Id')) != null ? String.ValueOf(entry.get('Id')) : '';
            String cmId =  String.ValueOf(entry.get('CreditMemoId')) != null ? String.ValueOf(entry.get('CreditMemoId')) : '';
            Boolean isAPInv = false; //entry.containsKey('isAPInvoice') ? (Boolean) entry.get('isAPInvoice') : false; 
            
            String rcType = String.isNotBlank(rcId)?String.valueOf(Id.valueOf(rcId).getSObjectType()):'';
            String cmType = String.isNotBlank(cmId)?String.valueOf(Id.valueOf(cmId).getSObjectType()):'';
            String apType = String.isNotBlank(rcId)?String.valueOf(Id.valueOf(rcId).getSObjectType()):'';
            system.debug('rcType>>'+rcType);
            system.debug('cmType>>'+cmType);
                    
            if(isAPInv || apType.contains('AP_Invoice__c')) {
                //cu.AP_Invoice__c = rcId;
                apInvoiceIds.add(rcId);
            }
               
            if(String.isNotBlank(rcId) &&  rcType.contains('Receipt__c')){
                cu.Receipt__c = (String) entry.get('Id');
                receiptIds.add((String) entry.get('Id'));
            }
                
            if(String.isNotBlank((String) entry.get('CreditMemoId')) && cmType.contains('Credit_Memo__c')){
                cu.Credit_Memo__c = (String) entry.get('CreditMemoId');
                creditIds.add((String) entry.get('CreditMemoId'));
            }

            if(String.isNotBlank(rcId) &&  rcType.contains('AP_Invoice__c')){
                cu.AP_Invoice__c = (String) entry.get('Id');
                cu.FGR_Payment_Schedule__c = (String) entry.get('FGR_Payment_Schedule__c');

                if (String.isNotBlank(cu.FGR_Payment_Schedule__c)) {
                    try {
                        Id scheduleId = (Id)cu.FGR_Payment_Schedule__c;
                        fgrPaymentScheduleIds.add(scheduleId);
                        caseUnitToScheduleMap.put(cu, scheduleId);
                    } catch (Exception e) {
                        // Ignore invalid Ids
                    }
                }
                receiptIds.add((String) entry.get('Id'));
            }
            caseUnitsToInsert.add(cu);
        }
        Map<Id,Receipt__c> receiptMap = new Map<Id,Receipt__c>([SELECT Id, Requested_Refund_Amount__c FROM Receipt__c WHERE Id IN: receiptIds]);
        Map<Id,Credit_Memo__c> creditMemoMap = new Map<Id,Credit_Memo__c>([SELECT Id, Requested_Hold_Amount__c FROM Credit_Memo__c WHERE Id IN: creditIds]);
        Map<Id, AP_Invoice__c> apInvoiceMap = new Map<Id, AP_Invoice__c>([SELECT Id, Funds_On_Hold__c FROM AP_Invoice__c WHERE Id IN :apInvoiceIds]);
        
        List<Receipt__c> receiptsList = new List<Receipt__c>();
        List<Credit_Memo__c> CreditMemoList = new List<Credit_Memo__c>();
        List<AP_Invoice__c> apInvoicesToUpdate = new List<AP_Invoice__c>();
        for (Object rawEntry2 : rawList) {
            Map<String, Object> entry2 = (Map<String, Object>) rawEntry2;
            String recId = (String) entry2.get('Id');

            String creditMemoId = (String) entry2.get('CreditMemoId');
            if(!String.isBlank(recId) && receiptMap.containsKey(recId)){
                Receipt__c rc = new Receipt__c();
                rc.Id = recId;
                Decimal receiptReqAmount = receiptMap.get(recId).Requested_Refund_Amount__c != null ? receiptMap.get(recId).Requested_Refund_Amount__c : 0;
                Decimal FTReqAmount = (Decimal) entry2.get('amountToTransfer') != null ? (Decimal) entry2.get('amountToTransfer') : 0;
                rc.Requested_Refund_Amount__c = receiptReqAmount + FTReqAmount;
                receiptsList.add(rc);
            }
            if(!String.isBlank(creditMemoId) && creditMemoMap.containsKey(creditMemoId)){
                Credit_Memo__c cm = new Credit_Memo__c();
                cm.Id = creditMemoId;
                Decimal cmReqAmount = creditMemoMap.get(creditMemoId).Requested_Hold_Amount__c != null ? creditMemoMap.get(creditMemoId).Requested_Hold_Amount__c : 0;
                Decimal ReqAmount = (Decimal) entry2.get('amountToTransfer') != null ? (Decimal) entry2.get('amountToTransfer') : 0;
                cm.Requested_Hold_Amount__c = cmReqAmount + ReqAmount;
                CreditMemoList.add(cm);
            }

            if(apInvoiceMap.containsKey(recId)) {
                AP_Invoice__c api = apInvoiceMap.get(recId);
                api.Funds_On_Hold__c = (api.Funds_On_Hold__c != null ? api.Funds_On_Hold__c : 0) + (Decimal) entry2.get('amountToTransfer');
                apInvoicesToUpdate.add(api);
            }
        }

        if (!fgrPaymentScheduleIds.isEmpty()) {
            Map<Id, FGR_Payment_Schedule__c> scheduleMap = new Map<Id, FGR_Payment_Schedule__c>([
                    SELECT Id, Fixed_Guaranteed_Returns__c
                    FROM FGR_Payment_Schedule__c
                    WHERE Id IN :fgrPaymentScheduleIds
                ]);

            for (Case_Unit__c cu : caseUnitToScheduleMap.keySet()) {

                Id scheduleId = caseUnitToScheduleMap.get(cu);

                if (scheduleMap.containsKey(scheduleId)) {
                    cu.Fixed_Guaranteed_Returns__c = scheduleMap.get(scheduleId).Fixed_Guaranteed_Returns__c;
                }
            }
        }

        if (!caseUnitsToInsert.isEmpty()) {
            INSERT caseUnitsToInsert;
        }
        if (!receiptsList.isEmpty()) {
            UPDATE receiptsList;
        }
        if (!CreditMemoList.isEmpty()) {
            UPDATE CreditMemoList;
        }
        if (!apInvoicesToUpdate.isEmpty()) {
            update apInvoicesToUpdate;
        }

        return c;
    }
    
    @AuraEnabled (cacheable=true)
    public static Customer_Unit__c getCustomerUnit(String salesBookingId){
        List<Customer_Unit__c> cuRec = [SELECT Id, Name, Account__r.Name,Account__r.AccountNumber, Inventory__r.Unit_Code__c, Account__c,
                                        Customer_Code__c, Sales_Booking__c, Sales_Booking__r.Name, Sales_Booking__r.Project__c,
                                        Sales_Booking__r.Account__c, Sales_Booking__r.Account__r.Name,Sent__c,Block_Financial_Transactions__c   
                                        FROM Customer_Unit__c WHERE Sales_Booking__c = :salesBookingId ];
        
        if(cuRec != NULL && cuRec.size() > 0){
            return cuRec[0];
        }
        return new Customer_Unit__c();
    }

    public class Filter{
        @AuraEnabled
        public Id cuId {get;set;}
        @AuraEnabled
        public String fromDate {get;set;}
        @AuraEnabled
        public String toDate{get;set;}
        @AuraEnabled
        public String status{get;set;}
        @AuraEnabled
        public Id recMethodId {get;set;}
        @AuraEnabled
        public String custName{get;set;}
    }
    public class DocList{
        @auraEnabled
        public String docName;
        @auraEnabled
        public Boolean required;
        @AuraEnabled public String supportProcess;
    }
    public class ReceiptWrapper {
        @auraEnabled
        public Receipt__c receipt;
        @auraEnabled
        public Credit_Memo__c creditMemo;
        @auraEnabled
        public Decimal totalCaseUnitAmount;
        @auraEnabled
        public String receiptId;
        @auraEnabled
        public AP_Invoice__c apInvoice;
        @AuraEnabled 
        public Decimal calculatedAvailableFund;
    }
    public class jsonWrapper {
        @AuraEnabled public String Name;
        @AuraEnabled public String Id;
        @AuraEnabled public String CreditMemoId;
        @AuraEnabled public String amountToTransfer;
        @AuraEnabled public Decimal AppliedAmount;
        @AuraEnabled public Decimal UnappliedAmount;
        @AuraEnabled public Decimal ReceiptAmount;
        @AuraEnabled public Decimal CreditAmount;
        @AuraEnabled public String RecType;
        @AuraEnabled public String SalesBookingId;
        @AuraEnabled public String SalesBookingName;
        @AuraEnabled public String CustomerUnitId;
        @AuraEnabled public String fgrPaymentScheduleId;
        @AuraEnabled public String fgrPSName;
        @AuraEnabled public Boolean isAPInvoice;
    }
}