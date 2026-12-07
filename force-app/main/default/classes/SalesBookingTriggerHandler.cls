public without sharing class SalesBookingTriggerHandler {
    List<Sales_Booking__c> recordNewList = new List<Sales_Booking__c>();
    List<Sales_Booking__c> recordOldList = new List<Sales_Booking__c>();
    Map<Id, Sales_Booking__c> recordNewMap = new Map<Id, Sales_Booking__c>();
    Map<Id, Sales_Booking__c> recordOldMap = new Map<Id,Sales_Booking__c>();
    Boolean isInsert, isUpdate, isDelete, isUndelete = false;
    public static boolean recursionController = false;
    
    public SalesBookingTriggerHandler(List<Sales_Booking__c> newList, List<Sales_Booking__c> oldList, Map<Id, Sales_Booking__c> newMap, Map<Id, Sales_Booking__c> oldMap, boolean isInsert, boolean isUpdate, Boolean isDelete, Boolean isUndelete) {
        this.recordNewList = newList;
        this.recordOldList = oldList;
        this.recordNewMap = newMap;
        this.recordOldMap = oldMap;
        this.isInsert = isInsert;
        this.isUpdate = isUpdate;
        this.isDelete = isDelete;
        this.isUndelete = isUndelete;
    }
    
    // public void BeforeInsertEvent() {
    //     updateTokenAcknowledgement();
    //     assignedSalesExecutiveAsOwner();
    // }
    
    // public void BeforeUpdateEvent() {
    //     updateDealStatus();
    //     updateDealStatusAndCreateTask();
    //     updateTokenAcknowledgement();
    //     assignedSalesExecutiveAsOwner();
    // }
    
    // public void BeforeDeleteEvent() {
    // }
    
    // public void AfterInsertEvent() {
    //     getConversionValueFromOracleIds();
    //     createTaskonCashSB();
    //     //afterInsertAndUpdateHandler();
    //     HandleHistoryTracking.afterInsertAndUpdateHandler(recordNewList, recordOldMap, isInsert, 'Sales booking created successfully');
    // }
    
    // public void AfterUpdateEvent() {
    //     updateDealStatusInBrokerPortal();
    //     updateKycStatusInBrokerPortal();
    //     //afterInsertAndUpdateHandler();
    //     HandleHistoryTracking.afterInsertAndUpdateHandler(recordNewList, recordOldMap, isInsert, 'Sales booking updated successfully');
    //     //updateInventoryStatus();
    //     createAccountRelationshipRecords();
    //     //updateSPAStatusOnCustomerUnit();
    //     updateCUStatusOnDealStatusChange();
    //     createInvoiceOnSPAGenerated();
    //     updateSyncToBrokerPortal();
    //     syncSalesBookingToBrokerPortal();
    //     updateLeadStatusToClosed();
    //     createTaskonCashSB();
    // }
    
    // public void AfterDeleteEvent(){
    // }
    
    // public void AfterUndeleteEvent(){
    // }

    // public void updateTokenAcknowledgement(){
    //     if(isInsert){
    //         for(Sales_Booking__c booking : recordNewList){
    //             if(booking.Mode_of_Payment__c == 'Cash'){
    //                 booking.Token_Acknowledgement__c = true;
    //                 booking.Token_Amount_Paid_Date__c = System.today();
    //             }
    //         }
    //     }
    //     if(isUpdate){
    //         for(Sales_Booking__c booking : recordNewList){
    //             if(booking.Mode_of_Payment__c == 'Cash' && recordOldMap.get(booking.Id).Mode_of_Payment__c != recordNewMap.get(booking.Id).Mode_of_Payment__c){
    //                 booking.Token_Acknowledgement__c = true;
    //                 booking.Token_Amount_Paid_Date__c = System.today();
    //                 //salesBookingIdSet.add(booking.Id);
    //             }
    //         }
    //     }      
    // }
    /* CreatedBy : Rahul Salunke
       CreatedDate : 24-6-24
       Description : this method is used to check if sales executive 1 is exist and it's not matched with logged in user 
                     we will assigned the owner of booking is sales executive 1
    */
    // public void assignedSalesExecutiveAsOwner(){
    //     if(isInsert){
    //         for(Sales_Booking__c booking : recordNewList){
    //             if(booking.Sales_Executive_1__c != null && (booking.Sales_Executive_1__c != booking.OwnerId)){
    //                 booking.OwnerId = booking.Sales_Executive_1__c;
    //             }
    //         }
    //     }
    //     if(isUpdate){
    //         for(Sales_Booking__c booking : recordNewList){
    //             if(booking.Sales_Executive_1__c != null && (recordOldMap.get(booking.Id).Sales_Executive_1__c != booking.Sales_Executive_1__c) && (booking.Sales_Executive_1__c != booking.OwnerId)){
    //                 booking.OwnerId = booking.Sales_Executive_1__c;
    //             }
    //         }
    //     }
    // }
    // public void createTaskonCashSB(){
    //     String commId;
    //     try{
    //         List<Task> lstTask = new List<Task>();
    //         Map<Id,Sales_Booking__c> salesBookingMap = new Map<Id,Sales_Booking__c>();
    //         for(Sales_Booking__c booking : recordNewList){
    //             if((isInsert && booking.Mode_of_Payment__c == 'Cash' && booking.Deal_Status__c == 'Under Verification' && booking.Booking_Type__c == 'Sale') || 
    //                                                         (isUpdate && booking.Mode_of_Payment__c == 'Cash' && booking.Booking_Type__c == 'Sale' && booking.Deal_Status__c == 'Under Verification'
    //                                                         && (recordOldMap.get(booking.Id).Mode_of_Payment__c != recordNewMap.get(booking.Id).Mode_of_Payment__c
    //                                                         || recordOldMap.get(booking.Id).Deal_Status__c != recordNewMap.get(booking.Id).Deal_Status__c))){
    //                 salesBookingMap.put(booking.Id,booking);
    //             }
    //         }
    //         if(salesBookingMap != NULL && salesBookingMap.size() > 0){
    //             Id taskOwnerId = [select id from group where type='Queue' AND Name='Finance Queue'].Id;
    //             for(Sales_Booking__c sb : salesBookingMap.values()){
    //                 commId = sb.Id;
    //                 Task tsk = new Task();
    //                 tsk.WhatId = sb.Id;
    //                 tsk.Subject = ConstantUtilityClass.TaskSubject + sb.Name;
    //                 tsk.Type = 'Other';
    //                 tsk.OwnerId = taskOwnerId;
    //                 tsk.Assigned_Department__c = ConstantUtilityClass.FINANCE_DEPARTMENT;
    //                 tsk.ActivityDate = System.today() + 7;
    //                 lstTask.add(tsk);
    //             }
                
    //             if(lstTask.size() > 0){
    //                 insert lstTask;
    //             }
    //         }
    //     }catch(exception e){
    //         Logger.exceptionSetup(e, commId,'Some exception occured in SalesBookingTriggerHandler.createTaskonCashSB', 'SalesBookingTriggerHandler','createTaskonCashSB');
    //     }
        
    // }


    // public void updateLeadStatusToClosed(){
    //     list<Lead> updateleads = new list<Lead>();
    //     for(Sales_Booking__c booking : recordNewList){
    //         if(booking.Deal_Status__c != recordOldMap.get(booking.Id).Deal_Status__c && booking.Deal_Status__c == 'Sold' && booking.Lead__c != null){
    //             Lead ld = new Lead(Id= booking.Lead__c);
    //             ld.Status = 'Qualified';
    //             ld.Lead_Sub_Status__c = 'Deal Won';
    //             updateleads.add(ld);
    //         }
    //     }
    //     if(!updateleads.isEmpty()){
    //         update updateleads;
    //     }
    // }
    
    // public void updateKycStatusInBrokerPortal(){
    //     for(Sales_Booking__c booking : recordNewList){
    //         if(booking.KYC_Done__c != recordOldMap.get(booking.Id).KYC_Done__c  && booking.KYC_Done__c  == true){
    //             KycStatus.SyncTeam(new list<Id>{booking.id});
    //         }
    //     }
    // }
    
    // public void updateDealStatusInBrokerPortal(){
    //     for(Sales_Booking__c booking : recordNewList){
    //         if(booking.Deal_Status__c  != recordOldMap.get(booking.Id).Deal_Status__c){
    //             //UpdateBookingStatus.SyncTeam(new list<Id>{booking.id});
    //         }
    //     }
    // }
    
    // public void getConversionValueFromOracleIds(){
    //     set<Id> salesBookingIds = new set<Id>();
    //     for(Sales_Booking__c booking : recordNewList){
    //         if(booking.Project__c != null){
    //             salesBookingIds.add(booking.Id);
    //         }
    //     }
    //     if(!salesBookingIds.isEmpty()){
    //         SalesBookingTriggerHandler.getConversionValueFromOracle(salesBookingIds);
    //     }
    // }

    // public void updateSyncToBrokerPortal(){
    //     list<Sales_Booking__c> updateSalesBooking = new list<Sales_Booking__c>();
    //      list<Sales_Booking__c> updateSalesBookings = new list<Sales_Booking__c>();
    //     for(Sales_Booking__c booking : recordNewList){
    //         if(booking.DP_OK__c != recordOldMap.get(booking.Id).DP_OK__c && booking.DP_OK__c == true){
    //             updateSalesBooking.add(booking);
    //         }
    //     }
        
    //     if(!updateSalesBooking.isEmpty()){
    //         list<Sales_Booking__c> bookings = getSalesBookings(updateSalesBooking);
    //         for(Sales_Booking__c sb : bookings){
    //             sb.Sync_to_Broker_Portal__c = true;
    //             updateSalesBookings.add(sb);
    //         }
    //         try{
    //             update updateSalesBookings;
    //         }
    //         catch(exception e){
    //             System.debug('ERROR UPDATING SYNC TO BROKER PORTAL -> '+e.getMessage());
    //         }
    //     }
    // }
    
    // public void syncSalesBookingToBrokerPortal(){
    //     set<Id> salesBookingIds = new set<Id>();
    //     for(Sales_Booking__c booking : recordNewList){
    //         if(booking.Sync_to_Broker_Portal__c != recordOldMap.get(booking.Id).Sync_to_Broker_Portal__c && booking.Sync_to_Broker_Portal__c == true){
    //             salesBookingIds.add(booking.Id);
    //         }
    //     }
    //     if(!salesBookingIds.isEmpty()){
    //         //SyncBooking.syncBookingToBrokerPortal(salesBookingIds);
    //     }
    // }
    
    // public list<Sales_Booking__c> getSalesBookings(list<Sales_Booking__c> bookings){
    //     return [SELECT Id,Sync_to_Broker_Portal__c,DP_OK__c 
    //             FROM Sales_Booking__c 
    //             WHERE Id IN :bookings];
    // }
    
    // @future(callout=true)
    // public static void getConversionValueFromOracle(set<Id> ids){
    //     list<Sales_Booking__c> lstSalesBookings = new list<Sales_Booking__c>();
    //     For(Sales_Booking__c booking : [SELECT Id,Project__c, Project__r.Project_Currency__c,Exchange_Rate__c,Exchange_Rate_BAM__c,
    //                                     Exchange_Rate_CNY__c,Exchange_Rate_EUR__c,Exchange_Rate_GBP__c,Exchange_Rate_INR__c,Exchange_Rate_OMR__c,
    //                                     Exchange_Rate_PKR__c,Exchange_Rate_QAR__c,Exchange_Rate_SAR__c,Exchange_Rate_USD__c,Deal_Submission_Date__c
    //                                     FROM Sales_Booking__c WHERE Id IN : ids]){
    //         if(booking.Project__r.Project_Currency__c != NULL && booking.Project__r.Project_Currency__c  != ''){
    //             httpResponse response = OracleCallouts.getConversion(booking.Project__r.Project_Currency__c,booking.Deal_Submission_Date__c);
    //             booking.Response_Message__c = response.getBody();
    //             booking.Response_status__c = string.valueOf(response.getStatusCode());
    //             if(response.getStatusCode() == 200){
    //                 list<object> parsedResponse = (list<object>)JSON.deserializeUntyped(response.getBody());                   	
    //                 if(parsedResponse != null){
    //                     for(object obj : parsedResponse){
    //                         map<string,object> obj1 = (map<string,object>)obj;
    //                         system.debug('obj1'+obj1.get('TO_CURRENCY'));
    //                         if(obj1.get('TO_CURRENCY') == 'AED'){
    //                             system.debug('decimal '+obj1.get('CONVERSION_RATE'));
    //                             booking.Exchange_Rate_AED__c = decimal.valueOf(string.valueOf(obj1.get('CONVERSION_RATE')));
    //                         }
    //                         if(obj1.get('TO_CURRENCY') == 'BAM'){
    //                             system.debug('decimal '+obj1.get('CONVERSION_RATE'));
    //                             booking.Exchange_Rate_BAM__c = decimal.valueOf(string.valueOf(obj1.get('CONVERSION_RATE')));
    //                         }
    //                         if(obj1.get('TO_CURRENCY') == 'CNY'){
    //                             booking.Exchange_Rate_CNY__c = decimal.valueOf(string.valueOf(obj1.get('CONVERSION_RATE')));
    //                         }
    //                         if(obj1.get('TO_CURRENCY') == 'EUR'){
    //                             booking.Exchange_Rate_EUR__c = decimal.valueOf(string.valueOf(obj1.get('CONVERSION_RATE')));
    //                         }
    //                         if(obj1.get('TO_CURRENCY') == 'GBP'){
    //                             booking.Exchange_Rate_GBP__c = decimal.valueOf(string.valueOf(obj1.get('CONVERSION_RATE')));
    //                         }
    //                         if(obj1.get('TO_CURRENCY') == 'INR'){
    //                             booking.Exchange_Rate_INR__c = decimal.valueOf(string.valueOf(obj1.get('CONVERSION_RATE')));
    //                         }
    //                         if(obj1.get('TO_CURRENCY') == 'OMR'){
    //                             booking.Exchange_Rate_OMR__c = decimal.valueOf(string.valueOf(obj1.get('CONVERSION_RATE')));
    //                         }
    //                         if(obj1.get('TO_CURRENCY') == 'PKR'){
    //                             booking.Exchange_Rate_PKR__c = decimal.valueOf(string.valueOf(obj1.get('CONVERSION_RATE')));
    //                         }
    //                         if(obj1.get('TO_CURRENCY') == 'QAR'){
    //                             booking.Exchange_Rate_QAR__c = decimal.valueOf(string.valueOf(obj1.get('CONVERSION_RATE')));
    //                         }
    //                         if(obj1.get('TO_CURRENCY') == 'SAR'){
    //                             booking.Exchange_Rate_SAR__c = decimal.valueOf(string.valueOf(obj1.get('CONVERSION_RATE')));
    //                         }
    //                         if(obj1.get('TO_CURRENCY') == 'USD'){
    //                             booking.Exchange_Rate_USD__c = decimal.valueOf(string.valueOf(obj1.get('CONVERSION_RATE')));
    //                         }
    //                     }
    //                     lstSalesBookings.add(booking);
    //                 }
    //             }
    //         }
    //     }
    //     if(!lstSalesBookings.isEmpty())
    //         update lstSalesBookings;
    // }

    // public void updateDealStatusAndCreateTask(){
    //     for(Sales_Booking__c booking : recordNewList){
    //         if(booking.Approval_Level__c == 'Level 2' && booking.Approval_Status__c == 'HOS Approved' 
    //                     && (recordOldMap.get(booking.Id).Approval_Level__c != booking.Approval_Level__c || recordOldMap.get(booking.Id).Approval_Status__c != booking.Approval_Status__c)){ //Level 1,	Level 2
    //             booking.Deal_Status__c = 'Booking Under Approval';
    //         } else if(booking.Approval_Level__c == 'Level 1' && booking.Approval_Status__c == 'HOS Approved'
    //                     && (recordOldMap.get(booking.Id).Approval_Level__c != booking.Approval_Level__c || recordOldMap.get(booking.Id).Approval_Status__c != booking.Approval_Status__c)){
    //             booking.Deal_Status__c = 'Under Verification';
    //         } else if(booking.Approval_Level__c == 'Level 2' && booking.Approval_Status__c == 'CEO approved'
    //                     && (recordOldMap.get(booking.Id).Approval_Level__c != booking.Approval_Level__c || recordOldMap.get(booking.Id).Approval_Status__c != booking.Approval_Status__c)){
    //             booking.Deal_Status__c = 'Under Verification';
    //         }
    //     }
    // }

    // public void updateDealStatus(){
    //     Map<Id, List<Customer_Unit__c>> salesbookingIdToCustomerUnitsMap = new Map<Id, List<Customer_Unit__c>>();
    //     List<Inventory__c> lstInventoryToUpdate = new List<Inventory__c>();
    //     List<Customer_Unit__c> customerUnitsToUpdate = new List<Customer_Unit__c>();
    //     Set<Id> setInventoryIds = new Set<Id>();
    //     List<Customer_Unit__c> customerUnitList = [SELECT Id, Inventory__c, Sales_Booking__c FROM Customer_Unit__c WHERE Sales_Booking__c IN :recordNewMap.values()];
    //     for(Customer_Unit__c cu : customerUnitList){
    //         if(salesbookingIdToCustomerUnitsMap.containsKey(cu.Sales_Booking__c)){
    //             salesbookingIdToCustomerUnitsMap.get(cu.Sales_Booking__c).add(cu);
    //         } else {
    //             salesbookingIdToCustomerUnitsMap.put(cu.Sales_Booking__c, new List<Customer_Unit__c>{cu});
    //         }
    //     }
    //     for(Sales_Booking__c booking : recordNewList){
    //         /*if((booking.DP_OK__c && booking.DP_OK__c != recordOldMap.get(booking.Id).DP_OK__c 
    //             && booking.SPA_Status__c == 'Signed SPA Received by Buyer') || 
    //             (booking.SPA_Status__c == 'Signed SPA Received by Buyer' && recordOldMap.get(booking.Id).SPA_Status__c != booking.SPA_Status__c 
    //             && booking.DP_OK__c) ){
    //                 booking.Deal_Status__c = 'SPA Executed';
    //         }*/
    //         if(booking.Grace_Period_Approval_Status__c == 'Approved' && recordOldMap.get(booking.Id).Grace_Period_Approval_Status__c != 'Approved'){
    //             //Down_Payment_Deposit_Grace_Period__c, Token_Deposit_Grace_Period__c, Downpayment_Due_Date__c, Token_deposit_due_date__c, DP_OK__c, Token_Acknowledgement__c
    //             if(booking.Token_deposit_due_date__c != NULL && booking.Token_Acknowledgement__c == false && booking.Token_Deposit_Grace_Period__c != NULL){
    //                 booking.Token_deposit_due_date__c = booking.Token_deposit_due_date__c.addHours((Integer)booking.Token_Deposit_Grace_Period__c);
    //             }
    //             if(booking.Downpayment_Due_Date__c != NULL && booking.DP_OK__c == false && booking.Down_Payment_Deposit_Grace_Period__c != NULL){
    //                 booking.Downpayment_Due_Date__c = booking.Downpayment_Due_Date__c.addDays((Integer)booking.Down_Payment_Deposit_Grace_Period__c);
    //             }
    //         }
            
    //         if(booking.Grace_Period_Approval_Status__c == 'Rejected' && recordOldMap.get(booking.Id).Grace_Period_Approval_Status__c != 'Rejected'){
    //             booking.Deal_Status__c = 'Rejected';
    //             if(salesbookingIdToCustomerUnitsMap.containsKey(booking.Id)){
    //                 for(Customer_Unit__c cu : salesbookingIdToCustomerUnitsMap.get(booking.Id)){
    //                     cu.Status__c = 'Expired';
    //                     customerUnitsToUpdate.add(cu);
    //                     setInventoryIds.add(cu.Inventory__c);
    //                 }
    //             }
    //         }
    //     }

    //     for(Id inventoryId : setInventoryIds){
    //         Inventory__c inventory = new Inventory__c(Id = inventoryId, Inventory_Status__c = 'Available');
    //         lstInventoryToUpdate.add(inventory);
    //     }
    //     if(lstInventoryToUpdate.size() > 0){
    //         Database.update(lstInventoryToUpdate);
    //     }
    //     if(customerUnitsToUpdate.size() > 0){
    //         Database.update(customerUnitsToUpdate);
    //     }
    // }

    /*public void updateInventoryStatus(){
        Set<Id> bookingIdSet = new Set<Id>();
        List<Inventory__c> inventoryList = new List<Inventory__c>();
        List<Task> taskList = new List<Task>();
        for(Sales_Booking__c booking : recordNewList){
            if(booking.Deal_Status__c == 'SPA Executed' && booking.Deal_Status__c != recordOldMap.get(booking.Id).Deal_Status__c){
                bookingIdSet.add(booking.Id);
            }
        }
        if(bookingIdSet.size() > 0){
            ID salesAdminQueueId = TaskService.getGroupId('Queue', 'Sales Admin Queue');
            List<Customer_Unit__c> customerUnits = [SELECT Id, Inventory__c FROM Customer_Unit__c 
                                WHERE Sales_Booking__c =: bookingIdSet];
            for(customer_Unit__c customerUnit : customerUnits){
                Inventory__c unit = new Inventory__c();
                unit.Inventory_Status__c = 'Sold';
                unit.Id = customerUnit.Inventory__c;
                inventoryList.add(unit);
            }
            if(!inventoryList.isEmpty()){
                update inventoryList;
            }

            for(Id salesBookingId : bookingIdSet){
                Task tsk = new Task();
                tsk.WhatId = salesBookingId;
                tsk.Subject = 'Dispatch Signed SPA to Customer for:  '+ recordNewMap.get(salesBookingId).Name;
                tsk.OwnerId =  salesAdminQueueId; //UserInfo.getUserId();
                tsk.Type = 'Other';
                tsk.ActivityDate = System.today() + 1; 
                tsk.Assigned_Department__c = ConstantUtilityClass.SALES_ADMIN_DEPARTMENT;
                taskList.add(tsk);
            }
        }

        if(!taskList.isEmpty()){
            insert taskList;
        }
        
    }*/

    // public void createAccountRelationshipRecords(){
    //     system.debug('method called');
    //     Set<Id> bookingIdSet = new Set<Id>();
    //     List<Account> accountList = new List<Account>();
    //     List<Relationship__c> relationList = new List<Relationship__c>();
    //     Map<Id,Id> bookingIdMappedToPrimaryBuyerId = new Map<Id,Id>();
    //     Map<Id,Account> accountMappedToBuyerId = new Map<Id,Account>();
    //     Map<Id,Set<Id>> buyerIdsMappedToSalesBooking = new Map<Id, Set<Id>>();
    //     List<Sales_Booking__c> accountUpdateOnSalesBooking = new List<Sales_Booking__c>();
    //     Map<Id,Set<Id>> unitIdsMappedToSalesBooking = new Map<Id, Set<Id>>();
    //     Map<Id,Id> salesBookingIdAccountId = new Map<Id,Id>();
    //     List<Customer_Unit__c> unitList = new List<Customer_Unit__c>();
    //     Id personRecordTypeId   = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('PersonAccount').getRecordTypeId();
    //     Id businessRecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByName().get('Business Account').getRecordTypeId();

    //     for(Sales_Booking__c booking : recordNewList){
    //         if(booking.KYC_Done__c && booking.KYC_Done__c != recordOldMap.get(booking.Id).KYC_Done__c){
    //             bookingIdSet.add(booking.Id);
    //         }
    //     }
    //     if(bookingIdSet.size() > 0){
    //         List<Buyer__c> buyerList = [SELECT Id, Buyer_Type__c, Company__c, Country_Code__c, Name,City__c ,
    //                                     Postal_Code__c,Sales_Booking__r.Project__r.Operating_Unit__c,Sales_Booking__r.OwnerId,
    //                                     Country_of_Residence__c, Date_of_Birth__c, Email__c, Emirates_Id__c,
    //                                     Emirates_Id_Expiry_Date__c, First_Name__c, Last_Name__c, Mobile__c,
    //                                     Nationality__c, Ownership_Percentage__c, Party_Type__c,
    //                                     Passport_Number__c, Primary_Party__c, Sales_Booking__c, UAE_Residence__c,
    //                                     Visa_Expiry_Date__c, Visa_Number__c,Passport_Expiry_Date__c
    //                                     FROM Buyer__c WHERE Sales_Booking__c =: bookingIdSet];
    //         List<Customer_Unit__c> units = [SELECT ID,Account__c, Inventory__c, Sales_Booking__c FROM Customer_Unit__c 
    //                                         WHERE Sales_Booking__c =: bookingIdSet];
    //         for(Customer_Unit__c unit : units){
    //             if(unitIdsMappedToSalesBooking.containsKey(unit.Sales_Booking__c)){
    //                 unitIdsMappedToSalesBooking.get(unit.Sales_Booking__c).add(unit.Id);
    //             }else{
    //                 unitIdsMappedToSalesBooking.put(unit.Sales_Booking__c, new Set<Id>{unit.Id});
    //             }
    //         }
    //         system.debug('unitIdsMappedToSalesBooking :'+unitIdsMappedToSalesBooking);
    //         Set<String> mobileSet = new Set<String>();
    //         for(Buyer__c buyer : buyerList){
    //             if(buyer.Mobile__c != null){
    //                 mobileSet.add(buyer.Mobile__c);
    //             }
    //         }
    //         system.debug('mobileSet' +mobileSet);
    //         List<AccountService.DuplicateAccountWrapper> duplicateWrapperList = checkForAccountDuplicates(mobileSet);
    //         Map<String, List<Account>> mobileMatchedAccounts = new Map<String, List<Account>>();
    //         Map<String, List<Account>> emailMatchedAccounts = new Map<String, List<Account>>();
    //         for(AccountService.DuplicateAccountWrapper wrapper : duplicateWrapperList){
    //             if(wrapper.attributeType == 'Mobile'){
    //                 mobileMatchedAccounts = wrapper.matchedAccountsMap;
    //             }else if(wrapper.attributeType == 'Email'){
    //                 emailMatchedAccounts = wrapper.matchedAccountsMap;
    //             }
    //         }
            
    //         for(Buyer__c buyer : buyerList){
    //             if(buyerIdsMappedToSalesBooking.containsKey(buyer.Sales_Booking__c)){
    //                 buyerIdsMappedToSalesBooking.get(buyer.Sales_Booking__c).add(buyer.Id);
    //             }else{
    //                 buyerIdsMappedToSalesBooking.put(buyer.Sales_Booking__c, new Set<Id>{buyer.Id});
    //             }
    //             if(buyer.Primary_Party__c){
    //                 bookingIdMappedToPrimaryBuyerId.put(buyer.Sales_Booking__c,buyer.Id);
    //             }
    //             Account acc = new Account();

    //             if(mobileMatchedAccounts != null && mobileMatchedAccounts.containsKey(buyer.Mobile__c)){
    //                 acc.Id = mobileMatchedAccounts.get(buyer.Mobile__c)[0].Id;
    //             }else if(emailMatchedAccounts != null && emailMatchedAccounts.containsKey(buyer.Email__c)){
    //             acc.Id = emailMatchedAccounts.get(buyer.Email__c)[0].Id;
    //             }else{ 
    //                 acc.RecordTypeID = buyer.Company__c != null ? businessRecordTypeId : personRecordTypeId;
    //                 if(buyer.Company__c != null){
    //                     acc.Name = buyer.Name;
    //                 }else{
    //                     acc.FirstName = buyer.First_Name__c;
    //                     acc.LastName = (buyer.Last_Name__c != null) ? buyer.Last_Name__c : buyer.First_Name__c;
    //                 }
    //                 acc.Mobile_Country_Code__c = buyer.Country_Code__c;
    //                 acc.Nationality__c = buyer.Nationality__c;
    //                 acc.Passport_Number__c = buyer.Passport_Number__c;
    //                 acc.Passport_Expiry_Date__c = buyer.Passport_Expiry_Date__c;
    //                 acc.Mobile_Number__c = buyer.Mobile__c;
    //                 acc.Email_Address__c = buyer.Email__c;
    //                 acc.type = buyer.Buyer_Type__c;
    //                 acc.Sync_Customer_to_Oracle__c = true;
    //                 acc.Country__c = buyer.Country_of_Residence__c;
    //                 acc.City__c = buyer.City__c;
    //                 acc.EID_Number__c = buyer.Emirates_ID__c;
    //                 acc.EID_Expiry_Date__c = buyer.Emirates_ID_Expiry_Date__c;
    //                 acc.Postal_Code__c = buyer.Postal_Code__c;
    //                 //acc.status__c = 'KYC Approved';
    //             }
    //             acc.Operating_Unit__c = buyer.Sales_Booking__r.Project__r.Operating_Unit__c;
    //             acc.Status__c = 'KYC Approved';
    //             acc.Country_of_Residence__c = buyer.Country_of_Residence__c;
    //             acc.Buyer__c = buyer.Id;
    //             acc.OwnerId = buyer.Sales_Booking__r.OwnerId;
    //             system.debug('acc.OwnerId '+acc.OwnerId);
    //             system.debug('buyer.OwnerId '+buyer.Sales_Booking__r.OwnerId);
    //             accountList.add(acc);
    //             //}
                
    //             Relationship__c relation = new Relationship__c();
    //             relation.First_Name__c = buyer.First_Name__c;
    //             relation.Last_Name__c = buyer.Last_Name__c;
    //             relation.Country_of_Residence__c = buyer.Country_of_Residence__c;
    //             relation.Country_Code__c = buyer.Country_Code__c;
    //             relation.Nationality__c = buyer.Nationality__c;
    //             relation.Passport_Number__c = buyer.Passport_Number__c;
    //             relation.Passport_Expiry_Date__c = buyer.Passport_Expiry_Date__c;
    //             relation.Buyer__c = buyer.Id;
    //             relation.Sales_Booking_Id__c = buyer.Sales_Booking__c;
    //             relation.Email__c = buyer.Email__c;
    //             relation.Mobile__c = buyer.Mobile__c;
    //             if(buyer.Primary_Party__c){
    //                 relation.Role__c  = 'Owner';
    //             }
    //             else{
    //                 relation.Role__c  = 'Joint Buyer';
    //             }
    //             relationList.add(relation);
    //         }
    //         if(!accountList.isEmpty()){
    //             upsert accountList;
    //             for(Account acc : accountList){
    //                 system.debug('acc.OwnerId aftewr '+acc.OwnerId);
    //                 accountMappedToBuyerId.put(acc.Buyer__c, acc);
    //             }
    //             //populating account on buyer
    //             list<Buyer__c> updateBuyers = new list<Buyer__c>();
    //             for(Id buyerId : accountMappedToBuyerId.keyset()){
    //                 Buyer__c buyer = new Buyer__c(Id=buyerId);
    //                 buyer.Account__c = accountMappedToBuyerId.get(buyerId).Id;
    //                 updateBuyers.add(buyer);
    //             }
    //             if(!updateBuyers.isEmpty()){
    //                 update updateBuyers;
    //             }
                
    //             for(Id bookingId : bookingIdSet){
    //                 Sales_Booking__c booking = new Sales_Booking__c();
    //                 booking.Id = bookingId;
    //                 booking.Account__c =  bookingIdMappedToPrimaryBuyerId != null && accountMappedToBuyerId != null ? accountMappedToBuyerId.get(bookingIdMappedToPrimaryBuyerId.get(bookingId)).Id : null;
    //                 booking.Account_Email__c = accountMappedToBuyerId.get(bookingIdMappedToPrimaryBuyerId.get(bookingId)).Email_Address__c;
    //                 accountUpdateOnSalesBooking.add(booking);
    //                 salesBookingIdAccountId.put(bookingId, booking.Account__c);
    //                 if(unitIdsMappedToSalesBooking.containsKey(bookingId)){
    //                     for(Id unitId : unitIdsMappedToSalesBooking.get(bookingId)){
    //                         Customer_Unit__c unit = new Customer_Unit__c();
    //                         unit.Id = unitId;
    //                         unit.Account__c = booking.Account__c;
    //                         unitList.add(unit);
    //                     }
    //                 }
    //             }
    //             system.debug('unitList :'+ unitList );
    //             if(!unitList.isEmpty()){
    //                 update unitList;
    //             }
    //             if(!relationList.isEmpty()){
    //                 for(Relationship__c rel : relationList){
    //                     if(salesBookingIdAccountId.containsKey(rel.Sales_Booking_Id__c)){
    //                         rel.Account__c = salesBookingIdAccountId.get(rel.Sales_Booking_Id__c);
    //                     }
    //                 }
    //                 insert relationList;
                    
    //             }
    //             if(!accountUpdateOnSalesBooking.isEmpty()){
    //                 update accountUpdateOnSalesBooking;
    //             }
    //         }
    //     }
    // }

    /*public void afterInsertAndUpdateHandler(){
        List<History_Tracker__mdt> mcs = [select DeveloperName,Field_Name__c,Object_Name__c,
                                          Track_changes_only__c,Track_old_and_new_values__c, Field_for_ID_fields__c
                                          from History_Tracker__mdt where Object_Name__c ='Sales_Booking__c'];
        List<History_Log__c> historyLogList = new List<History_Log__c>();
        Map<String, Schema.SObjectField> mapOfSalesBookingFields = getListOfSalesBookingFields();
        for(Sales_Booking__c salesBookingObj : recordNewList){
            Sales_Booking__c newSalesBooking = salesBookingObj;
            if (isInsert){
                History_Log__c historyLog = new History_Log__c();
                historyLog.Sales_Booking__c = salesBookingObj.id;
                historyLog.Description__c = 'Sales booking created successfully';
                historyLogList.add(historyLog);
            }
            if(!isInsert){
                for(History_Tracker__mdt htmd : mcs){
                    if(mapOfSalesBookingFields.containsKey(htmd.Field_Name__c)){
                        if(newSalesBooking.get(htmd.Field_Name__c) != null){
                            Sales_Booking__c oldMap = recordOldMap.get(salesBookingObj.Id);
                            if(newSalesBooking.get(htmd.Field_Name__c) != oldMap.get(htmd.Field_Name__c)){
                                History_Log__c historyLog2 = new History_Log__c();
                                historyLog2.New_Value__c = htmd.Field_for_ID_fields__c != null ? (String) newSalesBooking.get(htmd.Field_for_ID_fields__c) : (String) newSalesBooking.get(htmd.Field_Name__c);
                                historyLog2.Old_Value__c = htmd.Field_for_ID_fields__c != null ? (String) oldMap.get(htmd.Field_for_ID_fields__c) : (String) oldMap.get(htmd.Field_Name__c);
                                historyLog2.Sales_Booking__c = salesBookingObj.id;
                                historyLog2.Field_API_Name__c = htmd.Field_Name__c;
                                historyLog2.Field_Label__c = htmd.Field_Name__c;
                                historyLogList.add(historyLog2);
                            }
                        }
                    }
                }
            }
        }                      
        if(historyLogList.size() > 0){
            insert historyLogList;
        }
    }*/

    /*public void updateSPAStatusOnCustomerUnit(){
        Map<Id,Sales_Booking__c> salesBookingWithSPAStatusUpdatedMap = new Map<Id,Sales_Booking__c>();
        for(Sales_Booking__c salesBookingObj : recordNewList){
            if(salesBookingObj.SPA_Status__c != NULL && salesBookingObj.SPA_Status__c != recordOldMap.get(salesBookingObj.Id).SPA_Status__c){
                salesBookingWithSPAStatusUpdatedMap.put(salesBookingObj.Id, salesBookingObj);
            }
        }
        List<Customer_Unit__c> customerUnitList = [SELECT Id, Sales_Booking__c, SPA_Status__c FROM Customer_Unit__c 
                                                        WHERE Sales_Booking__c IN :salesBookingWithSPAStatusUpdatedMap.keySet()];

        //for(Sales_Booking__c salesBookingObj : salesBookingWithSPAStatusUpdatedMap.values()){
        for(Customer_Unit__c cu : customerUnitList){
            cu.SPA_Status__c = salesBookingWithSPAStatusUpdatedMap.get(cu.Sales_Booking__c).SPA_Status__c;
        }

        update customerUnitList;
    }*/

    // public void updateCUStatusOnDealStatusChange(){
    //     Map<Id,Sales_Booking__c> salesBookingWithDealStatusChangedMap = new Map<Id,Sales_Booking__c>();
    //     for(Sales_Booking__c salesBookingObj : recordNewList){
    //         if(salesBookingObj.Deal_Status__c != NULL //&& salesBookingObj.Deal_Status__c != 'Pending for HOS Approval' 
    //             //&& salesBookingObj.Deal_Status__c != 'Booking Under Approval' 
    //             && salesBookingObj.Deal_Status__c != recordOldMap.get(salesBookingObj.Id).Deal_Status__c){
    //             salesBookingWithDealStatusChangedMap.put(salesBookingObj.Id, salesBookingObj);
    //         }
    //     }
    //     IF(salesBookingWithDealStatusChangedMap.size() > 0 && salesBookingWithDealStatusChangedMap.keySet().size() > 0){
    //         List<Customer_Unit__c> customerUnitList = [SELECT Id, Sales_Booking__c, Status__c FROM Customer_Unit__c 
    //                                                     WHERE Sales_Booking__c IN :salesBookingWithDealStatusChangedMap.keySet()];

    //         for(Customer_Unit__c cu : customerUnitList){
    //             if(salesBookingWithDealStatusChangedMap.get(cu.Sales_Booking__c).Deal_Status__c == 'Sold'){
    //                 cu.Status__c = 'SPA Executed';
    //                 cu.SPA_Execution_Date__c = System.today();
    //             } else if(salesBookingWithDealStatusChangedMap.get(cu.Sales_Booking__c).Deal_Status__c == 'Rejected'){
    //                 cu.Status__c = 'Rejected During Booking';
    //             } else {
    //                 cu.Status__c = salesBookingWithDealStatusChangedMap.get(cu.Sales_Booking__c).Deal_Status__c;
    //             }
    //         }
    
    //         update customerUnitList;
    //     }    
    // }

    // public void createInvoiceOnSPAGenerated(){
    //     Map<Id, Sales_Booking__c> salesBookingsWithDealStatusSPAGeneratedMap = new Map<Id, Sales_Booking__c>();
    //     Set<Id> salesBookingProjectIdList = new Set<Id>();
    //     Map<Id,Bank_Master__c> projectIdToBankMasterMap = new Map<Id,Bank_Master__c>();
    //     Map<String, Transaction_Type__c> projectIdAndUsageTypeToTransactionTypeMap = new Map<String,Transaction_Type__c>();
    //     Map<String, Transaction_Type__c> projectIdAndUsageTypeToTransactionTypeMapForInstallment = new Map<String,Transaction_Type__c>();
    //     Map<String, Transaction_Type__c> projectIdAndMemoLineNameToTransactionTypeMapForUsageTypeAll = new Map<String,Transaction_Type__c>();
    //     Map<Id,Map<String,Other_Charges__c>> projectIdToChargeTypeToOtherChargesMap = new Map<Id,Map<String,Other_Charges__c>>();
    //     Map<Id,Set<Other_Charges__c>> projectIdToOtherChargesListMap = new Map<Id,Set<Other_Charges__c>>();
    //     //Map<Id,List<Invoice__c>> salesBookingIdToDPInvoiceMap = new Map<Id,List<Invoice__c>>();
    //     //Map<Id,List<Invoice__c>> salesBookingIdToOtherInvoiceMap = new Map<Id,List<Invoice__c>>();
    //     Set<Id> salesBookingListToGenerateDPInvoices = new Set<Id>();
    //     Set<Id> listOfSBIdtoCreateOtherInvoices = new Set<Id>();
    //     List<Bank_Master__c> bankMasterList = new List<Bank_Master__c>();
    //     List<Other_Charges__c> otherChargesList = new List<Other_Charges__c>();
    //     Map<Id,Customer_Unit__c> customerUnitMap = new Map<Id,Customer_Unit__c>();
    //     Map<Id,Payment_Line_Item__c> paymentTermRecordsMap = new Map<Id,Payment_Line_Item__c>();
    //     List<Transaction_Type__c> transactionTypeList  = new List<Transaction_Type__c>();

    //     for(Sales_Booking__c salesBookingObj : recordNewList){
    //         if(salesBookingObj.Booking_Type__c != 'Resale' && salesBookingObj.Deal_Status__c != NULL && salesBookingObj.Deal_Status__c == 'SPA Generated' 
    //                                                     && salesBookingObj.Deal_Status__c != recordOldMap.get(salesBookingObj.Id).Deal_Status__c){
    //             salesBookingsWithDealStatusSPAGeneratedMap.put(salesBookingObj.Id, salesBookingObj);
    //             salesBookingProjectIdList.add(salesBookingObj.Project__c);
    //         }
    //     }
    //     if(!salesBookingsWithDealStatusSPAGeneratedMap.isEmpty()){
    //         System.debug('::::: salesBookingsWithDealStatusSPAGeneratedMap is not empty :::::');
    //         if(salesBookingProjectIdList.size() > 0){
    //             System.debug('::::: salesBookingsWithDealStatusSPAGeneratedMap is not empty :::::');
    //             bankMasterList = [SELECT Id, Project__c, Project__r.Project_Currency__c, Account_Type__c FROM Bank_Master__c 
    //                                                     WHERE Account_Type__c= 'Corporate Account' 
    //                                                     AND Project__c IN :salesBookingProjectIdList];
    //             System.debug('After bankMasterList QUERY :::::');
    //             for(Bank_Master__c bnkMstr : bankMasterList){
    //                 projectIdToBankMasterMap.put(bnkMstr.Project__c, bnkMstr);
    //             }

    //             otherChargesList = [SELECT Id, Project__c, Project__r.Project_Currency__c, Charges_Name__c, Rate__c, 
    //                                                     Discount__c, Net_Price__c, Calculation_Type__c, Price_Number__c, Discount_Price_Number__c 
    //                                                     FROM Other_Charges__c 
    //                                                     WHERE Default_Flag__c= true AND Project__c IN :salesBookingProjectIdList];
    //             System.debug('After otherChargesList QUERY :::::');
    //             for(Other_Charges__c otherChrge : otherChargesList){
    //                 if(!projectIdToChargeTypeToOtherChargesMap.containsKey(otherChrge.Project__c)){
    //                     projectIdToChargeTypeToOtherChargesMap.put(otherChrge.Project__c, new Map<String, Other_Charges__c>());
    //                 }
    //                 projectIdToChargeTypeToOtherChargesMap.get(otherChrge.Project__c).put(otherChrge.Charges_Name__c, otherChrge);

    //                 if(!projectIdToOtherChargesListMap.containsKey(otherChrge.Project__c)){
    //                     projectIdToOtherChargesListMap.put(otherChrge.Project__c, new Set<Other_Charges__c>());
    //                 }
    //                 projectIdToOtherChargesListMap.get(otherChrge.Project__c).add(otherChrge);
    //             }

    //             //Query Transaction_Type__c
    //             transactionTypeList = [SELECT Id, Name, Project__c, Project__r.Country__c, Usage_Type__c, VAT_Code__c, VAT_Rate__c, Billing_Line__c, Memo_Line_Name__c 
    //                                         FROM Transaction_Type__c WHERE Project__c IN :salesBookingProjectIdList];
    //                                         //WHERE VAT_Rate__c = 0.00];

    //             System.debug('After transactionTypeList QUERY :::::');
    //             for(Transaction_Type__c transactionTypeRec : transactionTypeList){
    //                 if(transactionTypeRec.VAT_Rate__c == 0 && transactionTypeRec.Billing_Line__c.equalsIgnoreCase('Installment')){
    //                     projectIdAndUsageTypeToTransactionTypeMapForInstallment.put(transactionTypeRec.Project__c+transactionTypeRec.Usage_Type__c, transactionTypeRec);
    //                 }
    //                 if(transactionTypeRec.Usage_Type__c.equalsIgnoreCase('All') && transactionTypeRec.Project__r.Country__c.equalsIgnoreCase('United Arab Emirates')){
    //                     //For Residential
    //                     projectIdAndMemoLineNameToTransactionTypeMapForUsageTypeAll.put(transactionTypeRec.Project__c+transactionTypeRec.Memo_Line_Name__c+'UAE', transactionTypeRec);
    //                     //For Commercial
    //                     /*if(transactionTypeRec.VAT_Rate__c == 0){
    //                         projectIdAndMemoLineNameToTransactionTypeMapForUsageTypeAll.put(transactionTypeRec.Project__c+transactionTypeRec.Memo_Line_Name__c, transactionTypeRec);
    //                     }*/
                    
    //                 }/*else if(transactionTypeRec.Usage_Type__c.equalsIgnoreCase('All') && transactionTypeRec.VAT_Rate__c == 0.00){
    //                     projectIdAndMemoLineNameToTransactionTypeMapForUsageTypeAll.put(transactionTypeRec.Project__c+transactionTypeRec.Memo_Line_Name__c, transactionTypeRec);
    //                 }*/
    //             }
    //             System.debug('projectIdAndMemoLineNameToTransactionTypeMapForUsageTypeAll ::::: '+ projectIdAndMemoLineNameToTransactionTypeMapForUsageTypeAll);
    //         }
            
    //         List<Invoice__c> invoiceList = [SELECT Id, Amount_Paid__c, BalanceToPay__c, Due_Amount__c, Invoice_Description__c, Sales_Booking__c
    //                                                         FROM Invoice__c WHERE Sales_Booking__c IN :salesBookingsWithDealStatusSPAGeneratedMap.keySet()]; 
                                                            
    //         salesBookingListToGenerateDPInvoices = checkIfInvoiceAlreadyCreated(salesBookingsWithDealStatusSPAGeneratedMap.keySet(), invoiceList, 'DP');
    //         Set<Id> salesBookingIdsToCreateInvoicesAll = new Set<Id>();
    //         salesBookingIdsToCreateInvoicesAll.addAll(salesBookingListToGenerateDPInvoices);
    //         listOfSBIdtoCreateOtherInvoices = checkIfInvoiceAlreadyCreated(salesBookingsWithDealStatusSPAGeneratedMap.keySet(), invoiceList, 'Token Amount');
    //         salesBookingIdsToCreateInvoicesAll.addAll(listOfSBIdtoCreateOtherInvoices);

    //         System.debug('salesBookingIdsToCreateInvoicesAll ::::: '+ salesBookingIdsToCreateInvoicesAll);
    //         if(salesBookingIdsToCreateInvoicesAll.size() > 0){
    //             //Query Customer Unit
    //             for(Customer_Unit__c cuRec : [SELECT Id, Sales_Booking__c, Project__c, Project__r.Project_Currency__c, Project__r.Country__c,
    //                                                                                     Inventory__c, Inventory__r.Usage_Type__c, Token_Amount_Number__c, 
    //                                                                                     Token_Amount_Paid_Number__c, Discount_Amount_Number__c, Unit_Price_Number__c,
    //                                                                                     Registration_Fees_Number__c, Selling_Price_Number__c
    //                                                                                 FROM Customer_Unit__c
    //                                                                                 WHERE Sales_Booking__c IN :salesBookingIdsToCreateInvoicesAll]){
    //                 System.debug('After cuRec QUERY ::::: '+ cuRec);
    //                 customerUnitMap.put(cuRec.Id, cuRec);
    //             }
    //             System.debug('After cuRec QUERY :::::');
    //         }

    //         if(salesBookingListToGenerateDPInvoices.size() > 0){
    //             for(Payment_Line_Item__c pliRec : [SELECT Id, Installment__c, Due_Amount_Number__c, Paid_Amount_Number__c, Payment_Milestone_Name__c,
    //                                                                             Selected_Payment_Plan__r.Sales_Booking__c, Selected_Payment_Plan__r.Sales_Booking__r.Project__r.Bank_Name__c, VAT__c,
    //                                                                             Selected_Payment_Plan__r.Sales_Booking__r.Project__r.Project_Currency__c, Selected_Payment_Plan__r.Customer_Unit__c,
    //                                                                             Selected_Payment_Plan__r.Customer_Unit__r.Discount_Amount_Number__c
    //                                                                             FROM Payment_Line_Item__c 
    //                                                                             WHERE Installment__c= 'DP'AND VAT__c = 0.00 AND Selected_Payment_Plan__r.Sales_Booking__c IN :salesBookingListToGenerateDPInvoices]){
    //                 System.debug('After pliRec QUERY ::::: '+ pliRec);
    //                 paymentTermRecordsMap.put(pliRec.Id, pliRec);
    //             }
    //             System.debug('After pliRec QUERY :::::');
    //         }
    //         List<Invoice__c> DPInvoiceListToInsert = new List<Invoice__c>();
    //         List<Invoice_Item__c> DPInvoiceItemListToInsert = new List<Invoice_Item__c>();
    //         List<Invoice__c> otherInvoiceListToInsert = new List<Invoice__c>();
    //         List<Invoice_Item__c> otherInvoiceItemListToInsert = new List<Invoice_Item__c>();
    //         List<Invoice__c> invoiceListToInsert = new List<Invoice__c>();
    //         List<Invoice_Item__c> invoiceItemListToInsert = new List<Invoice_Item__c>();
    //         //List<Payment_Line_Item__c> pliRecordsToUpdate = new List<Payment_Line_Item__c>();

    //         DPInvoiceListToInsert = DPInvoicesToInsert(paymentTermRecordsMap);
    //         invoiceListToInsert.addAll(DPInvoiceListToInsert);

    //         otherInvoiceListToInsert = otherInvoicesToInsert(customerUnitMap, projectIdToOtherChargesListMap, projectIdAndMemoLineNameToTransactionTypeMapForUsageTypeAll, projectIdToBankMasterMap);
    //         invoiceListToInsert.addAll(otherInvoiceListToInsert);
    //         insert invoiceListToInsert;

    //         DPInvoiceItemListToInsert = DPInvoiceLineItemsToInsert(DPInvoiceListToInsert, customerUnitMap, projectIdAndUsageTypeToTransactionTypeMapForInstallment, paymentTermRecordsMap);
    //         invoiceItemListToInsert.addAll(DPInvoiceItemListToInsert);

    //         otherInvoiceItemListToInsert = otherInvoiceLineItemsToInsert(otherInvoiceListToInsert, customerUnitMap, projectIdToChargeTypeToOtherChargesMap, 
    //                                                                                                 projectIdAndMemoLineNameToTransactionTypeMapForUsageTypeAll);
    //         invoiceItemListToInsert.addAll(otherInvoiceItemListToInsert);

    //         insert invoiceItemListToInsert;
    //         //update pliRecordsToUpdate;
    //     }
    // }

    // public Set<Id> checkIfInvoiceAlreadyCreated(Set<Id> salesBookingsIdsWithDealStatusSPAGenerated, List<Invoice__c> invoiceList, String typeOfInvoice){
    //     Set<Id> salesBookingListToGenerateInvoices = new Set<Id>();
    //     Map<Id,List<Invoice__c>> salesBookingIdToInvoiceMap = new Map<Id,List<Invoice__c>>();
    //     for(Invoice__c inv : invoiceList){
    //         System.debug('typeOfInvoice ::::: '+ typeOfInvoice);
    //         if(inv.Invoice_Description__c != NULL && inv.Invoice_Description__c.equalsIgnoreCase(typeOfInvoice)) {
    //             if(!salesBookingIdToInvoiceMap.containsKey(inv.Sales_Booking__c)){
    //                 salesBookingIdToInvoiceMap.put(inv.Sales_Booking__c, new List<Invoice__c>());
    //             }
    //             salesBookingIdToInvoiceMap.get(inv.Sales_Booking__c).add(inv);
    //         }
    //     }

    //     if(salesBookingIdToInvoiceMap == NULL || salesBookingIdToInvoiceMap.isEmpty()){
    //         salesBookingListToGenerateInvoices.addAll(salesBookingsIdsWithDealStatusSPAGenerated);
    //     } else {
    //         for(Id salesBookingId : salesBookingsIdsWithDealStatusSPAGenerated){
    //             if(salesBookingIdToInvoiceMap.get(salesBookingId) == null || salesBookingIdToInvoiceMap.get(salesBookingId).size() == 0){
    //                 salesBookingListToGenerateInvoices.add(salesBookingId);
    //             }
    //         }
    //     }
    //     System.debug('salesBookingListToGenerateInvoices ::::: '+ salesBookingListToGenerateInvoices);
    //     return salesBookingListToGenerateInvoices;

    //     /*Map<Id,List<Invoice__c>> salesBookingIdToDPInvoiceMap = new Map<Id,List<Invoice__c>>();
    //     Map<Id,List<Invoice__c>> salesBookingIdToOtherInvoiceMap = new Map<Id,List<Invoice__c>>();
    //     Set<Id> salesBookingListToGenerateDPInvoices = new Set<Id>();
    //     Set<Id> listOfSBIdtoCreateOtherInvoices = new Set<Id>();

    //     List<Invoice__c> invoiceList = [SELECT Id, Amount_Paid__c, BalanceToPay__c, Due_Amount__c, Invoice_Description__c, Sales_Booking__c
    //                                                     FROM Invoice__c WHERE Sales_Booking__c IN :salesBookingsIdsWithDealStatusSPAGenerated];
    //     System.debug('After invoiceList QUERY :::::');
    //     for(Invoice__c inv : invoiceList){
    //         if(inv.Invoice_Description__c == 'DP') {
    //             if(!salesBookingIdToDPInvoiceMap.containsKey(inv.Sales_Booking__c)){
    //                 salesBookingIdToDPInvoiceMap.put(inv.Sales_Booking__c, new List<Invoice__c>());
    //             }
    //             salesBookingIdToDPInvoiceMap.get(inv.Sales_Booking__c).add(inv);
    //         } else if(inv.Invoice_Description__c != 'Token Amount') {
    //             if(!salesBookingIdToOtherInvoiceMap.containsKey(inv.Sales_Booking__c)){
    //                 salesBookingIdToOtherInvoiceMap.put(inv.Sales_Booking__c, new List<Invoice__c>());
    //             }
    //             salesBookingIdToOtherInvoiceMap.get(inv.Sales_Booking__c).add(inv);
    //         }
    //     }
    //     if(salesBookingIdToDPInvoiceMap == NULL || salesBookingIdToDPInvoiceMap.isEmpty()){
    //         salesBookingListToGenerateDPInvoices.addAll(salesBookingsIdsWithDealStatusSPAGenerated);
    //     } else {
    //         for(Id salesBookingId : salesBookingsIdsWithDealStatusSPAGenerated){
    //             if(salesBookingIdToDPInvoiceMap.get(salesBookingId) == null || salesBookingIdToDPInvoiceMap.get(salesBookingId).size() == 0){
    //                 salesBookingListToGenerateDPInvoices.add(salesBookingId);
    //             }
    //         }
    //     }
    //     if(salesBookingIdToOtherInvoiceMap == NULL || salesBookingIdToOtherInvoiceMap.isEmpty()){
    //         listOfSBIdtoCreateOtherInvoices.addAll(salesBookingsIdsWithDealStatusSPAGenerated);
    //     } else {
    //         for(Id salesBookingId : salesBookingsIdsWithDealStatusSPAGenerated){
    //             if(salesBookingIdToOtherInvoiceMap.get(salesBookingId) == null || salesBookingIdToOtherInvoiceMap.get(salesBookingId).size() == 0){
    //                 listOfSBIdtoCreateOtherInvoices.add(salesbookingId);
    //             }
    //         }
    //     }*/
    // }

    // public List<Invoice__c> DPInvoicesToInsert(Map<Id,Payment_Line_Item__c> paymentTermRecordsMap){
    //     System.debug('paymentTermRecordsMap ::::: '+ paymentTermRecordsMap);
    //     List<Invoice__c> DPInvoiceListToInsert = new List<Invoice__c>();
    //     List<Payment_Line_Item__c> pliRecordsToUpdate = new List<Payment_Line_Item__c>();
    //     for(Payment_Line_Item__c pli : paymentTermRecordsMap.values()) {
    //         //ADD NULL CHECK
    //         /*String usageType = customerUnitMap.get(pli.Selected_Payment_Plan__r.Customer_Unit__c).Inventory__c != NULL ? customerUnitMap.get(pli.Selected_Payment_Plan__r.Customer_Unit__c).Inventory__r.Usage_Type__c : '';
    //         String key = customerUnitMap.get(pli.Selected_Payment_Plan__r.Customer_Unit__c).Project__c + usageType;
    //         System.debug('key ::::: '+ key);*/
    //         Invoice__c invoiceRec = new Invoice__c();
    //         invoiceRec.Invoice_Type__c = 'Invoice';
    //         invoiceRec.Sales_Booking__c = pli.Selected_Payment_Plan__r.Sales_Booking__c;
    //         //invoiceRec.Bank_Master__c = pli.Selected_Payment_Plan__r.Sales_Booking__r.Project__r.Bank_Name__c;
    //         invoiceRec.Currency__c = pli.Selected_Payment_Plan__r.Sales_Booking__r.Project__r.Project_Currency__c;
    //         invoiceRec.Invoice_Description__c = pli.Installment__c;
    //         invoiceRec.Customer_Unit__c = pli.Selected_Payment_Plan__r.Customer_Unit__c;
    //         invoiceRec.Payment_Term__c = pli.Id;
    //         invoiceRec.Payment_Term_List__c = 'Immediate';
    //         invoiceRec.DP_Invoice__c = true;
    //         invoiceRec.Invoice_Category__c = 'Actual';
    //         invoiceRec.Invoice_Due_Date__c = System.today();
    //         /*if(projectIdAndUsageTypeToTransactionTypeMapForInstallment != NULL && projectIdAndUsageTypeToTransactionTypeMapForInstallment.get(key) != NULL){
    //             invoiceRec.Memo_Line_Name__c = projectIdAndUsageTypeToTransactionTypeMapForInstallment.get(key).Memo_Line_Name__c;
    //         }*/
    //         pli.Invoice_Generated__c = true;
    //         pliRecordsToUpdate.add(pli);
    //         DPInvoiceListToInsert.add(invoiceRec);
    //     }
    //     update pliRecordsToUpdate;

    //     return DPInvoiceListToInsert;
    // }

    // public List<Invoice_Item__c> DPInvoiceLineItemsToInsert(List<Invoice__c> DPInvoiceListToInsert, Map<Id,Customer_Unit__c> customerUnitMap,
    //                                                 Map<String, Transaction_Type__c> projectIdAndUsageTypeToTransactionTypeMapForInstallment, Map<Id,Payment_Line_Item__c> paymentTermRecordsMap){
    //     List<Invoice_Item__c> DPInvoiceItemListToInsert = new List<Invoice_Item__c>();
    //     for(Invoice__c inv : DPInvoiceListToInsert){
    //         String usageType = customerUnitMap.get(inv.Customer_Unit__c).Inventory__c != NULL ? customerUnitMap.get(inv.Customer_Unit__c).Inventory__r.Usage_Type__c : '';
    //         String key = customerUnitMap.get(inv.Customer_Unit__c).Project__c + usageType;
    //         System.debug('key ::::: '+ key);
    //         Invoice_Item__c invoiceItemRec = new Invoice_Item__c();
    //         invoiceItemRec.Invoice__c = inv.Id;
    //         //invoiceItemRec.VAT__c = 0;
    //         if(projectIdAndUsageTypeToTransactionTypeMapForInstallment != NULL && projectIdAndUsageTypeToTransactionTypeMapForInstallment.get(key) != NULL){
    //             invoiceItemRec.VAT__c = projectIdAndUsageTypeToTransactionTypeMapForInstallment.get(key).VAT_Rate__c;
    //         }
    //         invoiceItemRec.Due_Amount_Number__c = paymentTermRecordsMap.get(inv.Payment_Term__c).Due_Amount_Number__c;
    //         invoiceItemRec.Paid_Amount__c = paymentTermRecordsMap.get(inv.Payment_Term__c).Paid_Amount_Number__c;
    //         //invoiceItemRec.Discount_Number__c = paymentTermRecordsMap.get(inv.Payment_Term__c).Selected_Payment_Plan__r.Customer_Unit__r.Discount_Amount_Number__c;
    //         invoiceItemRec.Description__c = paymentTermRecordsMap.get(inv.Payment_Term__c).Payment_Milestone_Name__c;
    //         invoiceItemRec.Item_Type__c = 'Invoice';
    //         invoiceItemRec.Currency__c = inv.Currency__c;
    //         DPInvoiceItemListToInsert.add(invoiceItemRec);
    //     }
    //     return DPInvoiceItemListToInsert;
    // }

    // public List<Invoice__c> otherInvoicesToInsert(Map<Id,Customer_Unit__c> customerUnitMap, Map<Id,Set<Other_Charges__c>> projectIdToOtherChargesListMap, 
    //                                                             Map<String, Transaction_Type__c> projectIdAndMemoLineNameToTransactionTypeMapForUsageTypeAll,
    //                                                             Map<Id,Bank_Master__c> projectIdToBankMasterMap){
    //     List<Invoice__c> otherInvoiceListToInsert = new List<Invoice__c>();
    //     for(Customer_Unit__c customerUnitRec : customerUnitMap.values()){
    //         System.debug('projectIdToOtherChargesListMap.get(customerUnitRec.Project__c) ::::: '+ projectIdToOtherChargesListMap.get(customerUnitRec.Project__c));
    //         if(projectIdToOtherChargesListMap != NULL && projectIdToOtherChargesListMap.containskey(customerUnitRec.Project__c)){
    //             for(Other_Charges__c otrCharges : projectIdToOtherChargesListMap.get(customerUnitRec.Project__c)){
    //                 String chargesName = otrCharges.Charges_Name__c != NULL ? otrCharges.Charges_Name__c : '';
    //                 String key = customerUnitRec.Project__c + chargesName;
    //                 if(customerUnitRec.Project__r.Country__c.equalsIgnoreCase('United Arab Emirates') 
    //                                 && customerUnitRec.Inventory__r.Usage_Type__c.equalsIgnoreCase('Residential')){
    //                     key += 'UAE';
    //                 }
    //                 System.debug('key ::::: '+ key);
    //                 System.debug('projectIdAndMemoLineNameToTransactionTypeMapForUsageTypeAll ::::: '+ projectIdAndMemoLineNameToTransactionTypeMapForUsageTypeAll);
    //                 if(projectIdAndMemoLineNameToTransactionTypeMapForUsageTypeAll != NULL && projectIdAndMemoLineNameToTransactionTypeMapForUsageTypeAll.get(key) != NULL){
    //                     Invoice__c invoiceRec = new Invoice__c();
    //                     invoiceRec.Invoice_Type__c = 'Invoice';
    //                     invoiceRec.Sales_Booking__c = customerUnitRec.Sales_Booking__c;
    //                     if(customerUnitRec.Project__c != NULL){
    //                         invoiceRec.Bank_Master__c = projectIdToBankMasterMap.get(customerUnitRec.Project__c) != NULL ? projectIdToBankMasterMap.get(customerUnitRec.Project__c).Id : NULL;
    //                         invoiceRec.Currency__c = customerUnitRec.Project__r.Project_Currency__c;
    //                     }
    //                     invoiceRec.Invoice_Description__c = projectIdAndMemoLineNameToTransactionTypeMapForUsageTypeAll.get(key).Memo_Line_Name__c;
    //                     invoiceRec.Memo_Line_Name__c = projectIdAndMemoLineNameToTransactionTypeMapForUsageTypeAll.get(key).Memo_Line_Name__c;
    //                     invoiceRec.Customer_Unit__c = customerUnitRec.Id;
    //                     invoiceRec.Payment_Term_List__c = 'Immediate';
    //                     invoiceRec.Invoice_Category__c = 'Actual';
    //                     invoiceRec.Invoice_Due_Date__c = System.today();
    //                     otherInvoiceListToInsert.add(invoiceRec);
    //                 }
                    
    //         	}
    //         }	
	// 	}
    //     System.debug('otherInvoiceListToInsert ::::: '+otherInvoiceListToInsert);
    //     return otherInvoiceListToInsert;
    // }

    // public List<Invoice_Item__c> otherInvoiceLineItemsToInsert(List<Invoice__c> otherInvoiceListToInsert, Map<Id,Customer_Unit__c> customerUnitMap,
    //                                                         Map<Id,Map<String,Other_Charges__c>> projectIdToChargeTypeToOtherChargesMap,
    //                                                         Map<String, Transaction_Type__c> projectIdAndMemoLineNameToTransactionTypeMapForUsageTypeAll){
    //     List<Invoice_Item__c> otherInvoiceItemListToInsert = new List<Invoice_Item__c>();
    //     for(Invoice__c inv : otherInvoiceListToInsert){
    //         String billingLine = '';
    //         String key = customerUnitMap.get(inv.Customer_Unit__c).Project__c;
    //         System.debug('key2 ::::: '+ key);
	// 		Invoice_Item__c invoiceItemRec = new Invoice_Item__c();
    //         invoiceItemRec.Invoice__c = inv.Id;

    //         if(projectIdToChargeTypeToOtherChargesMap != NULL && customerUnitMap.get(inv.Customer_Unit__c).Project__c != NULL 
    //                     && projectIdToChargeTypeToOtherChargesMap.get(customerUnitMap.get(inv.Customer_Unit__c).Project__c) != NULL 
    //                     && projectIdToChargeTypeToOtherChargesMap.get(customerUnitMap.get(inv.Customer_Unit__c).Project__c).get(inv.Invoice_Description__c) != NULL){
    //             Other_Charges__c otherCharge = projectIdToChargeTypeToOtherChargesMap.get(customerUnitMap.get(inv.Customer_Unit__c).Project__c).get(inv.Invoice_Description__c);
    //             billingLine = otherCharge.Charges_Name__c != NULL ? otherCharge.Charges_Name__c : '';
    //             if(otherCharge.Calculation_Type__c.contains('Amount') && (otherCharge.Charges_Name__c == 'Regis Fees' || otherCharge.Charges_Name__c == 'Registration Fees')){
    //                 invoiceItemRec.Due_Amount_Number__c = customerUnitMap.get(inv.Customer_Unit__c).Registration_Fees_Number__c;
    //             } else if(otherCharge.Calculation_Type__c.contains('Amount')){
    //                 invoiceItemRec.Due_Amount_Number__c = otherCharge.Net_Price__c;
    //             }else if(otherCharge.Calculation_Type__c.contains('Basic') && customerUnitMap.get(inv.Customer_Unit__c).Selling_Price_Number__c != NULL 
    //                                         && otherCharge.Rate__c != NULL){
    //                 invoiceItemRec.Due_Amount_Number__c = (customerUnitMap.get(inv.Customer_Unit__c).Selling_Price_Number__c * otherCharge.Rate__c)/100;
    //             }
    //         }
    //         key += billingLine;
    //         if(projectIdAndMemoLineNameToTransactionTypeMapForUsageTypeAll != NULL && projectIdAndMemoLineNameToTransactionTypeMapForUsageTypeAll.get(key) != NULL){
    //             invoiceItemRec.VAT__c = projectIdAndMemoLineNameToTransactionTypeMapForUsageTypeAll.get(key).VAT_Rate__c;
    //         }
    //         invoiceItemRec.Description__c = inv.Invoice_Description__c;
    //         invoiceItemRec.Item_Type__c = 'Invoice';
    //         invoiceItemRec.Currency__c = inv.Currency__c;
    //         otherInvoiceItemListToInsert.add(invoiceItemRec);
	// 	}
    //     return otherInvoiceItemListToInsert;
    // }

    // public static Map<String, Schema.SObjectField> getListOfSalesBookingFields(){
    //     Sales_Booking__c salesBookingObject = new Sales_Booking__c();
    //     Schema.SObjectType objType = salesBookingObject.getSObjectType();
    //     Map<String, Schema.SObjectField> M = Schema.SObjectType.Sales_Booking__c.fields.getMap();
    //     return m;
    // }

    public static List<AccountService.DuplicateAccountWrapper> checkForAccountDuplicates(Set<String> phoneMobileSet){
        List<AccountService.DuplicateAccountWrapper> duplicateWrapperList = AccountService.checkForDuplicates(phoneMobileSet);
        return duplicateWrapperList;
    }
}