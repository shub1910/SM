public with sharing class CommissionSummaryViewController {
    @AuraEnabled
    public static Map<String, Object> getCommissionDetails(String recordId) {
        Map<String, Object> result = new Map<String, Object>();
        try {
            // Query Commission Detail record with all necessary related records and commission fields
            Commission_Detail__c commissionDetail = [
                SELECT Id, Name, Type__c, Agency_Commission__c,  
                DP_Paid_Date__c, Deal_Date__c, Eligible_for_Payment__c, 
                Payment_Status__c, Sync_Commission_To_Oracle__c, CreatedDate, LastModifiedDate, Supplier_Invoice_Date__c,
                
                // Internal Commission Details - CORRECTED FIELD NAMES
                Prop_Consultant__c, Prop_Consultant__r.Name, 
                Prop_Consultant__r.Resignation_Date__c, Prop_Consultant__r.Notification_Date__c,    //K1 -LWD
                Prop_Consultant__r.Termination_Date__c, Prop_Consultant__r.Resignation_Notification_Date__c,  //K1 -LWD
                PC_Commission__c, Property_Consultant__c,
                
                Sales_VP__c, Sales_VP__r.Name,
                Sales_VP__r.Resignation_Date__c, Sales_VP__r.Notification_Date__c,    //K1 -LWD
                Sales_VP__r.Termination_Date__c, Sales_VP__r.Resignation_Notification_Date__c,  //K1 -LWD
                VP_of_Sales_Amount__c, VP_of_Sales__c,

                
                Property_Consultant_2__c,Property_Consultant_2__r.Name,
                Property_Consultant_2__r.Resignation_Date__c, Property_Consultant_2__r.Notification_Date__c,    //K1 -LWD
                Property_Consultant_2__r.Termination_Date__c, Property_Consultant_2__r.Resignation_Notification_Date__c,  //K1 -LWD
                Property_Consultant_2_Amount__c,
                
                Sales_Director_2__c,Sales_Director_2__r.Name,
                Sales_Director_2__r.Resignation_Date__c, Sales_Director_2__r.Notification_Date__c,    //K1 -LWD
                Sales_Director_2__r.Termination_Date__c, Sales_Director_2__r.Resignation_Notification_Date__c,  //K1 -LWD
                Sales_Director_2_Amount__c,
                
                VP_of_Sales_2__c,VP_of_Sales_2__r.Name,
                VP_of_Sales_2__r.Resignation_Date__c, VP_of_Sales_2__r.Notification_Date__c,    //K1 -LWD
                VP_of_Sales_2__r.Termination_Date__c, VP_of_Sales_2__r.Resignation_Notification_Date__c,  //K1 -LWD
                VP_of_Sales2_Amount__c,
                
                Property_Consultant_3__c,Property_Consultant_3__r.Name,
                Property_Consultant_3__r.Resignation_Date__c, Property_Consultant_3__r.Notification_Date__c,    //K1 -LWD
                Property_Consultant_3__r.Termination_Date__c, Property_Consultant_3__r.Resignation_Notification_Date__c,  //K1 -LWD
                Property_Consultant_3_Amount__c,
                
                Sales_Director_3__c,Sales_Director_3__r.Name,
                Sales_Director_3__r.Resignation_Date__c, Sales_Director_3__r.Notification_Date__c,    //K1 -LWD
                Sales_Director_3__r.Termination_Date__c, Sales_Director_3__r.Resignation_Notification_Date__c,  //K1 -LWD
                Sales_Director_3_Amount__c,
                
                Sales_VP_3__c,Sales_VP_3__r.Name,
                Sales_VP_3__r.Resignation_Date__c, Sales_VP_3__r.Notification_Date__c,    //K1 -LWD
                Sales_VP_3__r.Termination_Date__c, Sales_VP_3__r.Resignation_Notification_Date__c,  //K1 -LWD
                VP_of_Sales3_Amount__c,
                
                Sales_Director_User__c, Sales_Director_User__r.Name,
                Sales_Director_User__r.Resignation_Date__c, Sales_Director_User__r.Notification_Date__c,    //K1 -LWD
                Sales_Director_User__r.Termination_Date__c, Sales_Director_User__r.Resignation_Notification_Date__c,  //K1 -LWD
                Sales_Director_Amount__c, Sales_Director__c,
                
                Chief_Sales_Officer__c,Chief_Sales_Officer__r.Name,CSO_Commission__c,CSO_Commission_Amount__c, //adarsh | 28-11-2025
                Chief_Sales_Officer__r.Resignation_Date__c, Chief_Sales_Officer__r.Notification_Date__c,    //K1 -LWD
                Chief_Sales_Officer__r.Termination_Date__c, Chief_Sales_Officer__r.Resignation_Notification_Date__c,  //K1 -LWD
                
                // Broker Commission Details
                Is_Broker_Sale__c, Unregistered_Agency__c,
                Agency__c, Agency__r.Name, Agency__r.Agency_SubType__c,
                /*Broker_Commission_Amount__c*/ Broker_Commission_Amount_Formula__c, Broker_Commission_Percent__c,
                Total_Broker_Commission_Amount__c,
                
                // VAT Details
                VAT_Amount__c, VAT_Percentage__c,
                
                // Sales Booking related fields - ADD MISSING FIELD
                Sales_Booking__r.Id, Sales_Booking__r.Name, Sales_Booking__r.Booking_Type__c,
                Sales_Booking__r.Deal_Status__c, Sales_Booking__r.SPA_Status__c, Sales_Booking__r.Premium_Category__c,
                Sales_Booking__r.Deal_Submission_Date__c, Sales_Booking__r.CreatedDate,
                Sales_Booking__r.LastModifiedDate, Sales_Booking__r.DP_Paid_Date__c,
                Sales_Booking__r.Account__c, Sales_Booking__r.SPA_Signed_By_Buyer__c,Sales_Booking__r.SPA_Signed_by_Buyer_Date__c,
                Sales_Booking__r.Account__r.Id, Sales_Booking__r.Account__r.Name,
                Sales_Booking__r.Deal_Exception_Request__r.Commission_as_Discount_Percentage__c,
                Sales_Booking__r.Account__r.UAE_Residence__c,
                Sales_Booking__r.Account__r.Nationality__c,
                Sales_Booking__r.Account__r.Country_of_Residence__c, //added by namira for US-29968
                Sales_Booking__r.OQOOD__c,Sales_Booking__r.Oqood_Status__c,Sales_Booking__r.OQOOD_Registration_Date__c,
                Sales_Booking__r.SPA_Signed_by_Final_Authority_Date__c, 
                
                // Project related fields
                Sales_Booking__r.Project__r.Id, Sales_Booking__r.Project__r.Name,
                Sales_Booking__r.Project__r.Project_Code__c, Sales_Booking__r.Project__r.Master_Community__c,
                
                // Customer Unit related fields
                Customer_Unit__c,
                Customer_Unit__r.Id, Customer_Unit__r.Name, Customer_Unit__r.Inventory__c, Customer_Unit__r.Apartment_Type__c,Customer_Unit__r.Realise_Collection__c,
                Customer_Unit__r.Unit_Type__c, Customer_Unit__r.OQOOD__c, Customer_Unit__r.Selling_Price_Inclusive_VAT__c,
                Customer_Unit__r.Selling_Price_Number__c, Customer_Unit__r.Status__c,
                Customer_Unit__r.Net_Amount_Number__c, Customer_Unit__r.Down_payment_amount__c,
                Customer_Unit__r.Paid_Amount_Include_Other_Charges__c, Customer_Unit__r.VAT_Amount__c,
                Customer_Unit__r.Collected_Amount__c, Customer_Unit__r.Gross_Area_Sq_Ft__c 
                
                FROM Commission_Detail__c
                WHERE Id = :recordId
                LIMIT 1
            ];
            
            result.put('commission', commissionDetail);
            //added by namira for US-29968
            // Extract buyer fields as plain Strings to bypass FLS stripping on SObject serialization
            // This ensures all profiles (CCO, Agency HOD, Audit Team etc.) can see these fields - US-29968
            //result.put('buyerNationality', commissionDetail.Sales_Booking__r.Account__r.Nationality__c);
            //result.put('buyerCountryOfResidence', commissionDetail.Sales_Booking__r.Account__r.Country_of_Residence__c);
            

            // Query Commission Payable records for this Commission Detail
            List<CommissionPayable__c> commissionPayables = [
                SELECT Id, Name, Agency__c, User__c, Commission_Amount__c, Commission_Paid__c,
                VAT_Amount__c, Tax_Classification_Codes__c, Status__c, Broker_Commission_Amount_With_VAT__c,
                Agency__r.Name, User__r.Name, CreatedDate
                FROM CommissionPayable__c
                WHERE CommissionDetail__c = :recordId
                ORDER BY CreatedDate DESC
            ];
            result.put('commissionPayables', commissionPayables);
            
            List<Receipt__c> receipts = [SELECT Id,Receipt_Amount_Number__c,Oracle_Receipt_Status__c,Mode_of_Payment__c,Cheque_Type__c
                                         FROM Receipt__c where Customer_Unit__c = :commissionDetail.Customer_Unit__c];
            result.put('receipts', receipts);
            List<Credit_Memo__c>creditMemoLst = new List<Credit_Memo__c>();
            creditMemoLst =[select id, Customer_Unit__c,Receipt__c,Credit_Amount_inclusive_vat__c  from Credit_Memo__c Where RecordType.name='Applicable' 
                            and Customer_Unit__c= :commissionDetail.Customer_Unit__c and Credit_Memo_Type__c !='Early settlement Discount JV'];
            result.put('creditMemoLst', creditMemoLst);
            List<Debit_Memo__c>debitMemoLst = new List<Debit_Memo__c>();
            debitMemoLst=[select id, Customer_Unit__c,Receipt__c,Debit_Amount_Number__c  from Debit_Memo__c   Where  Customer_Unit__c= :commissionDetail.Customer_Unit__c
                          and Debit_Memo_Type__c IN ('Fund Transfer' ,'Customer Refund')];
            result.put('debitMemoLst', debitMemoLst);
            
            // Organize commission payables by role based on User__c and Agency__c
            Map<String, CommissionPayable__c> payableByUserIdMap = new Map<String, CommissionPayable__c>();
            Map<String, CommissionPayable__c> payableByAgencyIdMap = new Map<String, CommissionPayable__c>();
            Map<String, Decimal> paidByUserIdMap = new Map<String, Decimal>();
            Map<String, Decimal> paidByAgencyIdMap = new Map<String, Decimal>();
            
            Decimal totalPaid = 0;
            DateTime latestInvoiceDate;
            String latestCommissionPayableNumber;
            
            if (!commissionPayables.isEmpty()) {
                for (CommissionPayable__c payable : commissionPayables) {
                    Decimal paidAmount = payable.Commission_Paid__c != null ? payable.Commission_Paid__c : 0;
                    totalPaid += paidAmount;
                    
                    // Track payments by User ID
                    if (payable.User__c != null) {
                        String userId = payable.User__c;
                        Decimal userTotal = paidByUserIdMap.containsKey(userId) ? paidByUserIdMap.get(userId) : 0;
                        userTotal += paidAmount;
                        paidByUserIdMap.put(userId, userTotal);
                        
                        // Store the most recent payable for each User
                        if (!payableByUserIdMap.containsKey(userId)) {
                            payableByUserIdMap.put(userId, payable);
                        }
                    }
                    
                    // Track payments by Agency ID
                    if (payable.Agency__c != null) {
                        String agencyId = payable.Agency__c;
                        Decimal agencyTotal = paidByAgencyIdMap.containsKey(agencyId) ? paidByAgencyIdMap.get(agencyId) : 0;
                        agencyTotal += paidAmount;
                        paidByAgencyIdMap.put(agencyId, agencyTotal);
                        
                        // Store the most recent payable for each Agency
                        if (!payableByAgencyIdMap.containsKey(agencyId)) {
                            payableByAgencyIdMap.put(agencyId, payable);
                        }
                    }
                }
                
                // Get the latest invoice date and number
                latestInvoiceDate = commissionPayables[0].CreatedDate;
                latestCommissionPayableNumber = commissionPayables[0].Name;
            }
            
            result.put('totalCommissionPaid', totalPaid);
            result.put('paidByUserIdMap', paidByUserIdMap);
            result.put('paidByAgencyIdMap', paidByAgencyIdMap);
            result.put('payableByUserIdMap', payableByUserIdMap);
            result.put('payableByAgencyIdMap', payableByAgencyIdMap);
            result.put('latestInvoiceDate', latestInvoiceDate);
            result.put('latestCommissionPayableNumber', latestCommissionPayableNumber);
            
            // Keep existing approval logic...
            Id currentUserId = UserInfo.getUserId();
            Boolean isCurrentUserApprover = false;
            String approverRole = '';
            
            List<ProcessInstanceWorkitem> workItems = [
                SELECT Id, ProcessInstanceId, ActorId, ProcessInstance.TargetObjectId, 
                ProcessInstance.Status, ProcessInstance.ProcessDefinitionId
                FROM ProcessInstanceWorkitem 
                WHERE ActorId = :currentUserId 
                AND ProcessInstance.TargetObjectId = :recordId
                AND ProcessInstance.Status = 'Pending'
            ];
            
            if (!workItems.isEmpty()) {
                isCurrentUserApprover = true;
                
                Id processDefinitionId = workItems[0].ProcessInstance.ProcessDefinitionId;
                List<ProcessDefinition> processDefinitions = [
                    SELECT Id, Name, TableEnumOrId, State
                    FROM ProcessDefinition 
                    WHERE Id = :processDefinitionId
                ];
                
                if (!processDefinitions.isEmpty()) {
                    String processName = processDefinitions[0].Name.toLowerCase();
                    if (processName.contains('ceo')) {
                        approverRole = 'CEO';
                    } else if (processName.contains('coo')) {
                        approverRole = 'COO';
                    } else {
                        approverRole = 'Approver';
                    }
                }
            }
            result.put('isCurrentUserApprover', isCurrentUserApprover);
            result.put('approverRole', approverRole);
            result.put('workItemId', !workItems.isEmpty() ? workItems[0].Id : null);
            
            return result;
        } catch (Exception e) {
            throw new AuraHandledException('Error retrieving commission details: ' + e.getMessage());
        }
    }
    
    /**
* Gets all commission records related to a specific Sales Booking
* @param salesBookingId The ID of the Sales Booking
* @return List of Commission Detail records
*/
    @AuraEnabled
    public static List<Map<String, Object>> getCommissionsForSalesBooking(Id salesBookingId) {
        try {
            List<Commission_Detail__c> commissions= [
                SELECT Id, Name, CreatedDate, Payment_Status__c, Agency_Commission__c, Commission_Amount1__c,
                Sales_Booking__c,Status__c,Commission_Category__c,Sales_Booking__r.Name,
                Sales_Booking__r.Account__c, Sales_Booking__r.Account__r.Name,
                Sales_Booking__r.Project__r.Name, Customer_Unit__r.Name,
                Agency__c, Agency__r.Name, Total_Broker_Commission_Amount__c,
                Prop_Consultant__c, Prop_Consultant__r.Name, PC_Commission__c,
                Sales_VP__c, Sales_VP__r.Name, VP_of_Sales_Amount__c,
                Sales_Director_User__c, Sales_Director_User__r.Name, Sales_Director_Amount__c,
                Property_Consultant_2__c, Property_Consultant_2__r.Name, Property_Consultant_2_Amount__c,
                Sales_Director_2__c, Sales_Director_2__r.Name, Sales_Director_2_Amount__c,
                VP_of_Sales_2__c, VP_of_Sales_2__r.Name, VP_of_Sales2_Amount__c,
                Property_Consultant_3__c, Property_Consultant_3__r.Name, Property_Consultant_3_Amount__c,
                Sales_Director_3__c, Sales_Director_3__r.Name, Sales_Director_3_Amount__c,
                Sales_VP_3__c, Sales_VP_3__r.Name, VP_of_Sales3_Amount__c,
                Chief_Sales_Officer__c, Chief_Sales_Officer__r.Name, CSO_Commission_Amount__c //adarsh - 28-11-2025
                FROM Commission_Detail__c
                WHERE Sales_Booking__c = :salesBookingId
                ORDER BY CreatedDate DESC
            ];
            
            List<Map<String, Object>> result = new List<Map<String, Object>>();
            
            for(Commission_Detail__c itr : commissions){
                result.addAll(createCommisionData(itr));
            }
            return result;
        } catch (Exception e) {
            throw new AuraHandledException('Error retrieving sales booking commissions: ' + e.getMessage());
        }
    }
    //Wrapper Object
    private static List<Map<String, Object>> createCommisionData(Commission_Detail__c itr){
        List<Map<String, Object>> results = new List<Map<String, Object>>();
        if(itr.Prop_Consultant__c == null && itr.Sales_VP__c == null && itr.Sales_Director_User__c == null
           && itr.Property_Consultant_2__c == null && itr.VP_of_Sales_2__c == null && itr.Sales_Director_2__c == null
           && itr.Property_Consultant_3__c == null && itr.Sales_VP_3__c == null && itr.Sales_Director_3__c == null && itr.Chief_Sales_Officer__c == null){ //Prepare default maponly if values are null
               results.add(generateCommisionRecordToMap(itr));
           }
        //results.add(generateCommisionRecordToMap(itr));
        if(itr.Prop_Consultant__c != null){
            Map<String, Object> defaultCommision = generateCommisionRecordToMap(itr);
            
            defaultCommision.put('Agent', new Map<String, Object>{
                'Name' => itr.Prop_Consultant__r.Name,
                    'Id' => itr.Prop_Consultant__c
                    });
            defaultCommision.put('Total', itr.PC_Commission__c);
            results.add(defaultCommision);
        }
        if(itr.Sales_VP__c != null){
            Map<String, Object> defaultCommision = generateCommisionRecordToMap(itr);
            defaultCommision.put('Agent', new Map<String, Object>{
                'Name' => itr.Sales_VP__r.Name,
                    'Id' => itr.Sales_VP__c
                    });
            defaultCommision.put('Total', itr.VP_of_Sales_Amount__c);
            results.add(defaultCommision);
        }
        if(itr.Sales_Director_User__c != null){
            Map<String, Object> defaultCommision = generateCommisionRecordToMap(itr);
            defaultCommision.put('Agent', new Map<String, Object>{
                'Name' => itr.Sales_Director_User__r.Name,
                    'Id' => itr.Sales_Director_User__c
                    });
            defaultCommision.put('Total', itr.Sales_Director_Amount__c);
            results.add(defaultCommision);
        }
        if(itr.Property_Consultant_2__c != null){
            Map<String, Object> defaultCommision = generateCommisionRecordToMap(itr);
            defaultCommision.put('Agent', new Map<String, Object>{
                'Name' => itr.Property_Consultant_2__r.Name,
                    'Id' => itr.Property_Consultant_2__c
                    });
            defaultCommision.put('Total', itr.Property_Consultant_2_Amount__c);
            results.add(defaultCommision);
        }
        if(itr.Sales_Director_2__c != null){
            Map<String, Object> defaultCommision = generateCommisionRecordToMap(itr);
            defaultCommision.put('Agent', new Map<String, Object>{
                'Name' => itr.Sales_Director_2__r.Name,
                    'Id' => itr.Sales_Director_2__c
                    });
            defaultCommision.put('Total', itr.Sales_Director_2_Amount__c);
            results.add(defaultCommision);
        }
        if(itr.VP_of_Sales_2__c != null){
            Map<String, Object> defaultCommision = generateCommisionRecordToMap(itr);
            defaultCommision.put('Agent', new Map<String, Object>{
                'Name' => itr.VP_of_Sales_2__r.Name,
                    'Id' => itr.VP_of_Sales_2__c
                    });
            defaultCommision.put('Total', itr.VP_of_Sales2_Amount__c);
            results.add(defaultCommision);
        }
        if(itr.Property_Consultant_3__c != null){
            Map<String, Object> defaultCommision = generateCommisionRecordToMap(itr);
            defaultCommision.put('Agent', new Map<String, Object>{
                'Name' => itr.Property_Consultant_3__r.Name,
                    'Id' => itr.Property_Consultant_3__c
                    });
            defaultCommision.put('Total', itr.Property_Consultant_3_Amount__c);
            results.add(defaultCommision);
        }
        if(itr.Sales_Director_3__c != null){
            Map<String, Object> defaultCommision = generateCommisionRecordToMap(itr);
            defaultCommision.put('Agent', new Map<String, Object>{
                'Name' => itr.Sales_Director_3__r.Name,
                    'Id' => itr.Sales_Director_3__c
                    });
            defaultCommision.put('Total', itr.Sales_Director_3_Amount__c);
            results.add(defaultCommision);
        }
        if(itr.Sales_VP_3__c != null){
            Map<String, Object> defaultCommision = generateCommisionRecordToMap(itr);
            defaultCommision.put('Agent', new Map<String, Object>{
                'Name' => itr.Sales_VP_3__r.Name,
                    'Id' => itr.Sales_VP_3__c
                    });
            defaultCommision.put('Total', itr.VP_of_Sales3_Amount__c);
            results.add(defaultCommision);
        }
        
        //adarsh | 28-11-2025 | start
        if(itr.Chief_Sales_Officer__c != null){
            Map<String, Object> defaultCommision = generateCommisionRecordToMap(itr);
            defaultCommision.put('Agent', new Map<String, Object>{
                'Name' => itr.Chief_Sales_Officer__r.Name,
                    'Id' => itr.Chief_Sales_Officer__c
                    });
            defaultCommision.put('Total', itr.CSO_Commission_Amount__c);
            results.add(defaultCommision);
        }
        //adarsh | 28-11-2025 | end
        
        //For Broker Commission
        if(itr.Commission_Category__c == null && itr.Agency__c !=null ){
            Map<String, Object> defaultCommision = generateCommisionRecordToMap(itr);
            defaultCommision.put('Agent', new Map<String, Object>{
                'Name' => itr.Agency__r.Name,
                    'Id' => itr.Agency__c
                    });
            defaultCommision.put('Total', itr.Total_Broker_Commission_Amount__c);
            results.add(defaultCommision);
        }
        
        
        return results;
    }
    
    private static Map<String, Object> generateCommisionRecordToMap(Commission_Detail__c commission){
        Map<String, Object> result = new Map<String, Object>{
            'Name' => commission.Name,
                'CommissionCategory' => commission.Commission_Category__c,
                'SalesBookingId' =>commission.Sales_Booking__r.Id,
                'SalesBookingName' =>commission.Sales_Booking__r.Name,
                'Id' => commission.Id,
                'CreatedDate' => commission.CreatedDate,
                'State' => ((commission.Status__c =='Paid' || commission.Status__c =='Approved')?'Paid':(commission.Status__c =='Rejected'? 'Rejected':'In Progress')),
                'Total' => commission.Total_Broker_Commission_Amount__c
                };
                    if(commission.Agency__c  != null){
                        result.put('Agent', new Map<String, Object>{
                            'Name' => commission.Agency__r.Name,
                                'Id' => commission.Agency__c
                                });
                    }
        if(commission.Sales_Booking__c != null){
            if(commission.Sales_Booking__r.Account__c  != null){
                result.put('Customer', new Map<String, Object>{
                    'Name' => commission.Sales_Booking__r.Account__r.Name,
                        'Id' => commission.Sales_Booking__r.Account__c
                        });
            }
            if(commission.Sales_Booking__r.Project__c  != null){
                result.put('Project', new Map<String, Object>{
                    'Name' => commission.Sales_Booking__r.Project__r.Name,
                        'Id' => commission.Sales_Booking__r.Project__c
                        });
            }
        }
        if(commission.Customer_Unit__c  != null){
            result.put('Property', new Map<String, Object>{
                'Name' => commission.Customer_Unit__r.Name,
                    'Id' => commission.Customer_Unit__c
                    });
        }
        system.debug('result=='+result);
        return result;
    }
    
    /**
* Gets all commission records related to a specific  sales Booking Customer
* @param customerId The ID of the Customer
* @return List of Commission Detail records for the customer
*/
    @AuraEnabled
    public static List<Map<String, Object>> getcustomerCommissions(Id inventoryId) {
        try {
            List<Commission_Detail__c> commissions= [
                SELECT Id, Name, CreatedDate, Payment_Status__c, Agency_Commission__c, Commission_Amount1__c,
                Sales_Booking__c,Commission_Category__c,Status__c,Sales_Booking__r.Name,
                Sales_Booking__r.Account__c, Sales_Booking__r.Account__r.Name,
                Sales_Booking__r.Project__r.Name, Customer_Unit__r.Name,
                Agency__c, Agency__r.Name, Total_Broker_Commission_Amount__c,
                Prop_Consultant__c, Prop_Consultant__r.Name, PC_Commission__c,
                Sales_VP__c, Sales_VP__r.Name, VP_of_Sales_Amount__c,
                Sales_Director_User__c, Sales_Director_User__r.Name, Sales_Director_Amount__c,
                Property_Consultant_2__c, Property_Consultant_2__r.Name, Property_Consultant_2_Amount__c,
                Sales_Director_2__c, Sales_Director_2__r.Name, Sales_Director_2_Amount__c,
                VP_of_Sales_2__c, VP_of_Sales_2__r.Name, VP_of_Sales2_Amount__c,
                Property_Consultant_3__c, Property_Consultant_3__r.Name, Property_Consultant_3_Amount__c,
                Sales_Director_3__c, Sales_Director_3__r.Name, Sales_Director_3_Amount__c,
                Sales_VP_3__c, Sales_VP_3__r.Name, VP_of_Sales3_Amount__c, 
                Chief_Sales_Officer__c, Chief_Sales_Officer__r.Name, CSO_Commission_Amount__c //adarsh | 28-11-2025
                FROM Commission_Detail__c
                WHERE Customer_Unit__r.Inventory__c = :inventoryId
                ORDER BY CreatedDate DESC
            ];
            List<Map<String, Object>> result = new List<Map<String, Object>>();
            for(Commission_Detail__c itr : commissions){
                result.addAll(createCommisionData(itr));
            }
            return result;
        } catch (Exception e) {
            throw new AuraHandledException('Error retrieving getcustomerCommissions: ' + e.getMessage() +'=='+e.getLineNumber());
        }
    }
    
    /**
* Gets all commission records related to a specific  sales Booking Customer
* @param customerId The ID of the Customer
* @return List of Payment_Line_Item__c first 4 records for the Customer unit
*/
    @AuraEnabled
    public static List<Payment_Line_Item__c> getPaymentTermsTop(Id customerId) {
        system.debug('***customerId : ' +customerId);
        try {
            List<Payment_Line_Item__c> paymentTerms= [
                SELECT Id, Name, Installment__c, Percent__c, Due_Type__c, Payment_Date__c, Active__c, Final_Amount__c, 
                VAT_Rate__c, VAT_Amount__c, Invoice_Generated__c 
                FROM Payment_Line_Item__c 
                WHERE Selected_Payment_Plan__r.Customer_Unit__c = :customerId AND  Selected_Payment_Plan__r.Is_Active__c = true
                AND (NOT (Selected_Payment_Plan__r.Payment_Plan__r.is_FGR__c = true OR Selected_Payment_Plan__r.Payment_Plan__r.DP_Plan__c = true))
                ORDER BY Payment_Date__c limit 4
            ];
            system.debug('***paymentTerms : ' +paymentTerms);
            
            return paymentTerms;
        } catch (Exception e) {
            throw new AuraHandledException('Error retrieving getcustomerCommissions: ' + e.getMessage() +'=='+e.getLineNumber());
        }
    }
    
    /**
* Gets all commission records related to a specific  sales Booking Customer
* @param customerId The ID of the Customer
* @return List of Payment_Line_Item__c last 4 records for the Customer unit
*/
    @AuraEnabled
    public static List<Payment_Line_Item__c> getPaymentTermsBottom(Id customerId) {
        
        List<Payment_Line_Item__c> paymentTerms = [
            SELECT Id, Name, Installment__c, Percent__c, Due_Type__c, Payment_Date__c, Active__c, Final_Amount__c, 
            VAT_Rate__c, VAT_Amount__c, Invoice_Generated__c 
            FROM Payment_Line_Item__c 
            WHERE Selected_Payment_Plan__r.Customer_Unit__c = :customerId AND  Selected_Payment_Plan__r.Is_Active__c = true
            AND (NOT (Selected_Payment_Plan__r.Payment_Plan__r.is_FGR__c = true OR Selected_Payment_Plan__r.Payment_Plan__r.DP_Plan__c = true))
            ORDER BY Payment_Date__c 
        ];
        
        Integer GetOffset = 4;
        Integer GetLimit = 4;
        
        if(paymentTerms.size() > 4 && paymentTerms.size() < 9) {
            GetOffset = 4;
            GetLimit = paymentTerms.size() - GetOffset;
        }
        if(paymentTerms.size() > 8) {
            GetOffset = paymentTerms.size() - 4;
            GetLimit = 4;
        }
        if(paymentTerms.size() > 4)
        {
            system.debug('***customerId : ' +customerId);
            try{
                paymentTerms = new list<Payment_line_item__c>();
                
                string PTQuery = 'SELECT Id, Name, Installment__c, Percent__c, Due_Type__c, Payment_Date__c, Active__c, Final_Amount__c, ' + 
                    ' VAT_Rate__c, VAT_Amount__c, Invoice_Generated__c  ' +
                    ' FROM Payment_Line_Item__c  ' +
                    ' WHERE Selected_Payment_Plan__r.Customer_Unit__c = \'' +customerId + '\' ' + 'AND  Selected_Payment_Plan__r.Is_Active__c = true' +
                    ' AND (NOT (Selected_Payment_Plan__r.Payment_Plan__r.is_FGR__c = true OR Selected_Payment_Plan__r.Payment_Plan__r.DP_Plan__c = true))' +
                    ' ORDER BY Payment_Date__c limit '+GetLimit+ ' offset '+GetOffset;
                
                system.debug('***PTQuery : ' +PTQuery);
                paymentTerms = Database.query(PTQuery);
                system.debug('***paymentTermsBottom : ' +paymentTerms);
                return paymentTerms;
            }
            catch (Exception e) {
                throw new AuraHandledException('Error retrieving getcustomerCommissions: ' + e.getMessage() +'=='+e.getLineNumber());
            }
        }
        paymentTerms = new list<Payment_line_item__c>();
        return paymentTerms;
    }
    
    /**
* Gets all commission records related to a specific Agency
* @param agencyId The ID of the Agency
* @return List of Commission Detail records
*/
    @AuraEnabled
    public static List<Map<String, Object>> getCommissionsForAgency(Id agencyId) {
        try {
            List<Commission_Detail__c> commissions= [
                SELECT Id, Name, CreatedDate, Payment_Status__c, Agency_Commission__c, Commission_Amount1__c,
                Sales_Booking__c,
                Sales_Booking__r.Account__c, Sales_Booking__r.Account__r.Name,
                Sales_Booking__r.Project__r.Name, Customer_Unit__r.Name,
                Agency__c, Agency__r.Name, Total_Broker_Commission_Amount__c,
                Prop_Consultant__c, Prop_Consultant__r.Name, PC_Commission__c,
                Sales_VP__c, Sales_VP__r.Name, VP_of_Sales_Amount__c,
                Sales_Director_User__c, Sales_Director_User__r.Name, Sales_Director_Amount__c,
                Property_Consultant_2__c, Property_Consultant_2__r.Name, Property_Consultant_2_Amount__c,
                Sales_Director_2__c, Sales_Director_2__r.Name, Sales_Director_2_Amount__c,
                VP_of_Sales_2__c, VP_of_Sales_2__r.Name, VP_of_Sales2_Amount__c,
                Property_Consultant_3__c, Property_Consultant_3__r.Name, Property_Consultant_3_Amount__c,
                Sales_Director_3__c, Sales_Director_3__r.Name, Sales_Director_3_Amount__c,
                Sales_VP_3__c, Sales_VP_3__r.Name, VP_of_Sales3_Amount__c
                FROM Commission_Detail__c
                WHERE Agency__c = :agencyId
                ORDER BY CreatedDate DESC
            ];
            List<Map<String, Object>> result = new List<Map<String, Object>>();
            for(Commission_Detail__c itr : commissions){
                result.addAll(createCommisionData(itr));
            }
            return result;
        } catch (Exception e) {
            throw new AuraHandledException('Error retrieving agency commissions: ' + e.getMessage());
        }
    }
}