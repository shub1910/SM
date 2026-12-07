public class assignmentQueueableHandler implements Queueable {
    private List<Invoice__c> invoices;
    private Case cs;

    public assignmentQueueableHandler(Case cs) {
        this.cs = cs;
    }

    public void execute(QueueableContext context) {
        createResaleFTCase(cs);
    }
    
    public static void createResaleFTCase(Case cs) {
        List<Receipt__c> receipts = [SELECT Id, Name, Receipt_Amount_Number__c, Sales_Booking__c, Unapplied_Amount__c, Customer_Unit__c,
                                     Applied_Amount_Number__c, Receipt_Amount_Project_Currency__c, Requested_Refund_Amount__c FROM Receipt__c WHERE Sales_Booking__c =: cs.Sales_Booking__c AND Unapplied_Amount__c > 0 AND Oracle_Receipt_Status__c = 'CLEARED' AND Receipt_Status__c != 'Cancelled'];
        
        List<Credit_Memo__c> creditMemos = [SELECT Id, Name, Applied_Amount_Number__c, Sales_Booking__c, Unapplied_Amount__c, Customer_Unit__c, Credit_Amount_Number__c, Requested_Hold_Amount__c
                                            FROM Credit_Memo__c WHERE Sales_Booking__c =: cs.Sales_Booking__c AND Unapplied_Amount__c > 0 AND RecordType.DeveloperName = 'Applicable' AND cancelled__c = false];
        List<Map<String, Object>> jsonList = new List<Map<String, Object>>();
        Decimal totalAmount = 0;
        
        List<Receipt__c> receiptsToUpdate = new List<Receipt__c>();        
        // Process Receipt__c records
        for(Receipt__c rc : receipts) {
            totalAmount += rc.Unapplied_Amount__c;
            Map<String, Object> receiptMap = new Map<String, Object>();
            receiptMap.put('Id', rc.Id);
            receiptMap.put('Name', rc.Name);
            receiptMap.put('Applied_Amount_Number__c', rc.Applied_Amount_Number__c);
            receiptMap.put('Receipt_Amount_Number__c', rc.Receipt_Amount_Project_Currency__c);
            receiptMap.put('Unapplied_Amount__c', rc.Unapplied_Amount__c);
            receiptMap.put('amountToTransfer', rc.Unapplied_Amount__c);
            receiptMap.put('Sales_Booking__c', rc.Sales_Booking__c);
            receiptMap.put('Customer_Unit__c', rc.Customer_Unit__c);
            receiptMap.put('Requested_Refund_Amount__c', rc.Unapplied_Amount__c);
            
            jsonList.add(receiptMap);
          //Added by vikas (Update DML) 
          
            Receipt__c r = new Receipt__c();
            r.Id = rc.Id;
            r.Requested_Refund_Amount__c = (Decimal)rc.Unapplied_Amount__c;   
            receiptsToUpdate.add(r);
        }
        
        if (!receiptsToUpdate.isEmpty()) {
            update receiptsToUpdate;
            System.debug('Receipts updated successfully: ' + receiptsToUpdate.size());
        }
        
        List<Credit_Memo__c> creditMemosToUpdate = new List<Credit_Memo__c>();
        for(Credit_Memo__c cm : creditMemos) {
            totalAmount += cm.Unapplied_Amount__c;
            Map<String, Object> creditMemoMap = new Map<String, Object>();
            creditMemoMap.put('CreditMemoId', cm.Id);
            creditMemoMap.put('Name', cm.Name);
            creditMemoMap.put('Applied_Amount_Number__c', cm.Applied_Amount_Number__c);
            creditMemoMap.put('Credit_Amount_Number__c', cm.Credit_Amount_Number__c);
            creditMemoMap.put('Unapplied_Amount__c', cm.Unapplied_Amount__c);
            creditMemoMap.put('amountToTransfer', cm.Unapplied_Amount__c);
            creditMemoMap.put('Sales_Booking__c', cm.Sales_Booking__c);
            creditMemoMap.put('Customer_Unit__c', cm.Customer_Unit__c);
            creditMemoMap.put('Requested_Hold_Amount__c', cm.Unapplied_Amount__c);
            jsonList.add(creditMemoMap);
            
            Credit_Memo__c cmUpdate = new Credit_Memo__c();
            cmUpdate.Id = cm.Id;
            cmUpdate.Requested_Hold_Amount__c = (Decimal)cm.Unapplied_Amount__c;
            creditMemosToUpdate.add(cmUpdate);
        }

        if (!creditMemosToUpdate.isEmpty()) {
            update creditMemosToUpdate;
            System.debug('Credit Memos updated successfully: ' + creditMemosToUpdate.size());
        }
        
        // Added by Akshay — STEP 1: Calculate excess fund BEFORE JSON is built.
        // Excess_Fund__c is the amount Finance wants to retain on the Old CU for
        // tail-end/ES settlement. It must be deducted from what we transfer.
        Decimal excessFund = (cs.Excess_Fund__c != null && cs.Excess_Fund__c > 0) ? cs.Excess_Fund__c : 0;
        Decimal ftAmount = totalAmount - excessFund;
        if (ftAmount < 0) ftAmount = 0; // safety guard — never go negative
        System.debug('[assignmentQueueableHandler] totalAmount=' + totalAmount + ', excessFund=' + excessFund + ', ftAmount=' + ftAmount);

        // Added by Akshay — STEP 2: Distribute the excess deduction across jsonList entries (first → last).
        Decimal remainingExcess = excessFund;
        List<Receipt__c> receiptsToAdjust = new List<Receipt__c>();
        List<Credit_Memo__c> creditMemosToAdjust = new List<Credit_Memo__c>();
        
        List<Map<String, Object>> filteredJsonList = new List<Map<String, Object>>();
        
        for (Integer i = 0; i < jsonList.size(); i++) {
            Map<String, Object> entry = jsonList[i];
            Decimal currentAmt = (Decimal) entry.get('amountToTransfer');
            Decimal adjustedAmt = currentAmt;
            
            if (remainingExcess > 0) {
                Decimal deduction  = Math.min(currentAmt, remainingExcess);
                adjustedAmt = currentAmt - deduction;
                entry.put('amountToTransfer', adjustedAmt);
                
                if (entry.containsKey('Id')) {
                    // Receipt — correct the Requested_Refund_Amount__c
                    entry.put('Requested_Refund_Amount__c', adjustedAmt);
                    receiptsToAdjust.add(new Receipt__c(Id = (String) entry.get('Id'), Requested_Refund_Amount__c = adjustedAmt));
                } else if (entry.containsKey('CreditMemoId')) {
                    // Credit Memo — correct the Requested_Hold_Amount__c
                    entry.put('Requested_Hold_Amount__c', adjustedAmt);
                    creditMemosToAdjust.add(new Credit_Memo__c(Id = (String) entry.get('CreditMemoId'), Requested_Hold_Amount__c = adjustedAmt));
                }
                remainingExcess -= deduction;
            }
            
            // Only add to final JSON if amount is greater than 0
            if (adjustedAmt > 0) {
                filteredJsonList.add(entry);
            }
        }
        if (!receiptsToAdjust.isEmpty())   update receiptsToAdjust;
        if (!creditMemosToAdjust.isEmpty()) update creditMemosToAdjust;

        // Added by Akshay — STEP 3: Serialize AFTER adjustment — JSON now has correct per-entry amounts and excludes 0s
        String finalJson = JSON.serialize(filteredJsonList);
        
        // Create and insert Case record
        Case resaleFTCase = new Case(
            Origin = 'Salesforce',
            Status = 'Submitted',
            Is_Customer_POA__c = False,
            New_Sales_Booking__c = cs.New_Sales_Booking__c,
            Sales_Booking__c = cs.Sales_Booking__c,
            New_Customer_Unit__c = cs.New_Customer_Unit__c,
            Existing_Customer_Unit__c = cs.Existing_Customer_Unit__c,
            RecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByName().get('Fund Transfer').getRecordTypeId(),
            //Amount__c = totalAmount, // Old code - Commented by Akshay
            //Fund_To_Allocate__c = totalAmount, // Old code - Commented by Akshay
            Amount__c = ftAmount, // Added by Akshay - uses totalAmount minus Excess_Fund__c
            Fund_To_Allocate__c = ftAmount, // Added by Akshay
            JSON_Data__c = finalJson,
            Parent_Case__c = cs.Id,
            ParentId = cs.Id, // Added standard ParentId field to correctly link and display the FT Case under the Assignment Case related list
            FT_for_Resale__c = true,
            Subject = 'SR-Assignment-Fund Transfer: ',
            //Comments__c = 'Resale Fund Transfer for Booking: ' + cs.Sales_Booking__r.Name + ' with total amount: ' + totalAmount // Old code - Commented by Akshay
            Comments__c = 'Resale Fund Transfer for Booking: ' + cs.Sales_Booking__r.Name + ' with total amount: ' + ftAmount // Added by Akshay
        );
        
        //if(String.isNotBlank(finalJson) && totalAmount > 0) { // Old code - Commented by Akshay
        if(String.isNotBlank(finalJson) && ftAmount > 0) { // Added by Akshay
            insert resaleFTCase;      
            if(resaleFTCase.Id != null) {           
                Case insertedCase = [SELECT Id, Subject, CaseNumber FROM Case WHERE Id =: resaleFTCase.Id];                
                Case caseToUpdate = new Case();                
                caseToUpdate.Id = insertedCase.Id;                
                caseToUpdate.Subject = insertedCase.Subject + insertedCase.CaseNumber;               
                update caseToUpdate;            
            }      
            List<Object> rawList = (List<Object>) JSON.deserializeUntyped(resaleFTCase.JSON_Data__c);
            List<Case_Unit__c> caseUnitsToInsert = new List<Case_Unit__c>();
            Set<Id> receiptIds = new Set<Id>();
            for (Object rawEntry : rawList) {
                Map<String, Object> entry = (Map<String, Object>) rawEntry;
                Case_Unit__c cu = new Case_Unit__c();
                cu.Case__c = resaleFTCase.Id;
                cu.Amount__c = (Decimal) entry.get('amountToTransfer');
                if (entry.containsKey('Id')) {
                    cu.Receipt__c = (String) entry.get('Id');
                }
                String cuId = (String) entry.get('Customer_Unit__c');
                if (String.isNotBlank(cuId)) {
                    cu.Customer_Unit__c = cuId;
                }
                if (entry.containsKey('CreditMemoId')) {
                    cu.Credit_Memo__c = (String) entry.get('CreditMemoId');
                }
                caseUnitsToInsert.add(cu);
            }
            if(!caseUnitsToInsert.isEmpty()) {
                insert caseUnitsToInsert;
            }
        }
    }
}