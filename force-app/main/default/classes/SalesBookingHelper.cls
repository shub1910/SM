public with sharing class SalesBookingHelper {
    public static void updateSalesBookingFields(List<Sales_Booking__c> sbList) {
        Set<Id> salesExec2Ids = new Set<Id>();
        Set<Id> salesExec3Ids = new Set<Id>();
        
        for (Sales_Booking__c sb : sbList) {
            if (sb.Sales_Executive_2__c != null) {
                salesExec2Ids.add(sb.Sales_Executive_2__c);
            }
            if (sb.Sales_Executive_3__c != null) {
                salesExec3Ids.add(sb.Sales_Executive_3__c);
            }
        }
        
        Map<Id, User> userMap = new Map<Id, User>();
        if (!salesExec2Ids.isEmpty() || !salesExec3Ids.isEmpty()) {
            for (User u : [SELECT Id, ManagerId, Manager.ManagerId FROM User WHERE Id IN :salesExec2Ids OR Id IN :salesExec3Ids]) {
                userMap.put(u.Id, u);
            }
        }
        List<Sales_Booking__c> updateSBList=new List<Sales_Booking__c>();
        for (Sales_Booking__c sb : sbList) {
            if (sb.Sales_Executive_2__c != null && userMap.containsKey(sb.Sales_Executive_2__c)) {
                User salesExec2 = userMap.get(sb.Sales_Executive_2__c);
                sb.Head_of_Sales_2__c = (salesExec2.ManagerId != null && salesExec2.Manager.ManagerId != null) ? salesExec2.Manager.ManagerId : null;
            }
            if (sb.Sales_Executive_3__c != null && userMap.containsKey(sb.Sales_Executive_3__c)) {
                User salesExec3 = userMap.get(sb.Sales_Executive_3__c);
                sb.Head_of_Sales_3__c = (salesExec3.ManagerId != null && salesExec3.Manager.ManagerId != null) ? salesExec3.Manager.ManagerId : null;
            }
        }
    }
    public static void populateSalesBookingDetails(List<Sales_Booking__c> salesBookings, Boolean isBefore) {
        // Create a set to hold the Deal_Exception_Request__c Ids
        Set<Id> dealExceptionRequestIds = new Set<Id>();
        List<Fixed_Guaranteed_Returns__c> fgrRecordsUpdate = new List<Fixed_Guaranteed_Returns__c>();
        // Loop through the records and extract the Deal_Exception_Request__c Ids
        for (Sales_Booking__c salesBooking : salesBookings) { 
            if (salesBooking.Deal_Exception_Request__c != null) {
                dealExceptionRequestIds.add(salesBooking.Deal_Exception_Request__c);
            }
        }
        
        // Query related FGR records based on Deal_Exception_Request__c
        List<Fixed_Guaranteed_Returns__c> fgrRecords = [SELECT Id, Sales_Booking__c, Deal_Exception_Request__c FROM Fixed_Guaranteed_Returns__c WHERE Deal_Exception_Request__c IN :dealExceptionRequestIds];
        
        // Create a map of Deal_Exception_Request__c Id to Fixed_Guaranteed_Returns__c
        Map<Id, Fixed_Guaranteed_Returns__c> fgrMap = new Map<Id, Fixed_Guaranteed_Returns__c>();
        for (Fixed_Guaranteed_Returns__c fgr : fgrRecords) {
            fgrMap.put(fgr.Deal_Exception_Request__c, fgr);
        }
        
        // Loop through the Sales_Booking__c records to populate FGR lookup, FGR checkbox, and status
        for (Sales_Booking__c salesBooking : salesBookings) {
            // Set the FGR checkbox and status on the Sales Booking
            if(isBefore){
                salesBooking.FGR__c = true;
            }
            else if (!isBefore && salesBooking.Deal_Exception_Request__c != null && fgrMap.containsKey(salesBooking.Deal_Exception_Request__c)) {
                Fixed_Guaranteed_Returns__c fgr = fgrMap.get(salesBooking.Deal_Exception_Request__c);
                fgr.Account__c=salesBooking.Account__c;
                fgr.Sales_Booking__c = salesBooking.Id;
                fgr.Status__c = 'Submitted';
                fgrRecordsUpdate.add(fgr);
            }  
        }
        
        if(!isBefore && !fgrRecordsUpdate.isEmpty()) {
            update fgrRecordsUpdate;
        }
    }   
    /*Method Name: createTASFundAllocTask      //K1
    * Description: Method to create the TAS Fund Allocation
    */ 
    public static void createTASFundAllocTask(Map<Id, Sales_Booking__c> salesBookingNewMap) {
        try{
            List<Task> taskLst = new List<Task>();
            Task newTask;  
            Map<id,Decimal> invoiceVsPaidPercentMap = new Map<id,Decimal>();    
            Id task_SB_RecordTypeId =  Schema.SObjectType.Task.getRecordTypeInfosByDeveloperName().get('Sales_Booking').getRecordTypeId();
            Id taskOwnerId =[SELECT Id FROM Group WHERE Type = 'Queue' and DeveloperName =:SalesBookingConstants.TAS_fund_allocation_Team_Queue LIMIT 1].id;
            set<string> transactionTypeSet = new set<string> {SalesBookingConstants.PAYMENT_PLAN_INVOICE , SalesBookingConstants.ADMIN_FEE_INVOICE, SalesBookingConstants.OQOOD_INVOICE};
                set<string> oqoodStatusSet = new set<string> {SalesBookingConstants.COMPLETED , SalesBookingConstants.ON_HOLD};
                    set<string> sbBookingTypeSet = new set<string> {SalesBookingConstants.RESALE , SalesBookingConstants.INVESTOR_DEAL};
                        set<string> invoiceStatusSet = new set<string> {SalesBookingConstants.PAID , SalesBookingConstants.PARTIALLY_PAID};
                            for (AggregateResult eachRslt : [SELECT Sales_Booking__r.Id, SUM(Amount_Paid__c) paidAmt,
                                                             MIN(Customer_Unit__r.Selling_Price_Number__c) sellingPrice  FROM Invoice__c 
                                                             WHERE TransactionType_Name__c IN:transactionTypeSet and Invoice_Status__c IN:invoiceStatusSet
                                                             and Sales_Booking__c IN:salesBookingNewMap.KeySet() 
                                                             GROUP BY Sales_Booking__r.Id])
                        {
                            invoiceVsPaidPercentMap.put((id)eachRslt.get('id'),((decimal)eachRslt.get('paidAmt')/(decimal)eachRslt.get('sellingPrice') )*100 );
                        }
            system.debug('invoiceVsPaidPercentMap=='+invoiceVsPaidPercentMap);
            for (Sales_Booking__c eachSB : [SELECT Executed_SPA_Send_to_Buyer__c,Oqood_Status__c,
                                            (SELECT id,WhatId from Tasks where Subject =:SalesBookingConstants.TASK_TAS_Fund_Alloc LIMIT 1), Booking_Type__c
                                            from Sales_Booking__c Where Id IN:salesBookingNewMap.Values() and  SPA_Send_To_buyer__c =true
                                            and Oqood_Status__c NOT IN: oqoodStatusSet and Booking_Type__c NOT IN: sbBookingTypeSet
                                            and Deal_Status__c NOT IN : SalesBookingConstants.SBCancellationStatusSet])
            {
                system.debug(invoiceVsPaidPercentMap.get(eachSB.Id) +'=='+eachSB.Tasks.size());
                if(invoiceVsPaidPercentMap.containsKey(eachSB.Id) && invoiceVsPaidPercentMap.get(eachSB.Id)  > SalesBookingConstants.PAID_PERCENTAGE &&  eachSB.Tasks.size() ==0 ){ 
                    newTask= new Task();
                    newTask.ActivityDate = Date.Today().addDays(1);
                    newTask.Assigned_Department__c = SalesBookingConstants.FINANACE;
                    newTask.OwnerId = taskOwnerId;
                    newTask.Subject = SalesBookingConstants.TASK_TAS_Fund_Alloc;
                    newTask.RecordTypeId = task_SB_RecordTypeId;
                    newTask.Task_Owner__c = SalesBookingConstants.TSA_Finance_Team;
                    newTask.Task_Type__c = SalesBookingConstants.SALES_BOOKING;
                    newTask.WhatId = eachSB.Id;
                    taskLst.add(newTask);
                }
            }
            system.debug('taskLst=='+taskLst);
            if(!taskLst.IsEmpty()){
                insert taskLst;
            }
        }catch(exception ex){
            string error ='Error in SalesBookingHelper.createTASFundAllocTask=='+ex.getMessage()+'==ON LINE=='+ex.getLineNumber();
            system.debug(LOGGINGLEVEL.DEBUG,error);
            throw new AuraHandledException(error);
        }
    }  //K1
    
}