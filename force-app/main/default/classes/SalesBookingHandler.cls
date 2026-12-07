public without sharing class SalesBookingHandler implements TriggerDispatcherInterface.DispatcherEvents {
    List<Sales_Booking__c> recordNewList = new List<Sales_Booking__c>();
    List<Sales_Booking__c> recordOldList = new List<Sales_Booking__c>();
    Map<Id, Sales_Booking__c> recordNewMap = new Map<Id, Sales_Booking__c>();
    Map<Id, Sales_Booking__c> recordOldMap = new Map<Id,Sales_Booking__c>();
    Boolean isInsert, isUpdate, isDelete, isUndelete = false;
    public static boolean recursionController = false;
    
    // 26364 - Deal Status exclusions for Welcome Call cancellation/reinstatement logic
    // Using SalesBookingConstants.SBCancellationStatusSet instead of local constant
	
	 // No-arg constructor used by TriggerDispatcher: captures context from Trigger.*
    public SalesBookingHandler() {
        this.recordNewList = (List<Sales_Booking__c>) Trigger.new;
        this.recordOldList = (List<Sales_Booking__c>) Trigger.old;
        this.recordNewMap  = (Map<Id, Sales_Booking__c>) Trigger.newMap;
        this.recordOldMap  = (Map<Id, Sales_Booking__c>) Trigger.oldMap;
        this.isInsert   = Trigger.isInsert;
        this.isUpdate   = Trigger.isUpdate;
        this.isDelete   = Trigger.isDelete;
        this.isUndelete = Trigger.isUndelete;
    }
    
    
    public SalesBookingHandler(List<Sales_Booking__c> newList, List<Sales_Booking__c> oldList, Map<Id, Sales_Booking__c> newMap, Map<Id, Sales_Booking__c> oldMap, boolean isInsert, boolean isUpdate, Boolean isDelete, Boolean isUndelete) {
        this.recordNewList = newList;
        this.recordOldList = oldList;
        this.recordNewMap = newMap;
        this.recordOldMap = oldMap;
        this.isInsert = isInsert;
        this.isUpdate = isUpdate;
        this.isDelete = isDelete;
        this.isUndelete = isUndelete;
    }
	
	  // ---------------- DispatcherEvents stubs (no logic yet) ----------------
    public void BeforeDeleteEvent() {}
    public void AfterDeleteEvent() {}
    public void AfterUndeleteEvent() {}
	
    // public void beforeInsertEvent() {
    //     //Added by teja to update Salesbooking pre DMl operation
    //     SalesBookingHelper.updateSalesBookingFields(this.recordNewList);
    // }
    
    
    public void BeforeUpdateEvent() {
        List<Sales_Booking__c> changedRecords = new List<Sales_Booking__c>();
        for (Sales_Booking__c newRec : recordNewList) {
            Sales_Booking__c oldRec = recordOldMap.get(newRec.Id);
             if(newRec.Booking_Type__c == 'Resale' &&oldRec.Booking_Type__c != 'Resale'){
                newRec.Token_Acknowledgement__c = true;
        } 
            
            if ( newRec.Sales_Executive_1__c != oldRec.Sales_Executive_1__c || newRec.Sales_Executive_2__c != oldRec.Sales_Executive_2__c || newRec.Sales_Executive_3__c != oldRec.Sales_Executive_3__c ) {        
                newRec.Chief_Sales_Officer__c = null;
                changedRecords.add(newRec); 
            }
        }
        if (!changedRecords.isEmpty()) {
            updateSalesExecutives(changedRecords);
        }
    }
    
    public void BeforeInsertEvent() {
        updateSalesExecutives(recordNewList);
    }


    
    private void updateSalesExecutives(List<Sales_Booking__c> records) {
        Set<Id> userIds = new Set<Id>();
        for (Sales_Booking__c s : records) {
            if (s.Sales_Executive_1__c != null) userIds.add(s.Sales_Executive_1__c);
            if (s.Sales_Executive_2__c != null) userIds.add(s.Sales_Executive_2__c);
            if (s.Sales_Executive_3__c != null) userIds.add(s.Sales_Executive_3__c);
        }
        Map<Id, User> userMap = new Map<Id, User>((List<User>)Database.query(BookingCreatorConstants.USER_HIERARCHY_QUERY));
        for (Sales_Booking__c sb : records) {
            
            if (sb.Sales_Executive_1__c != null) {
                User u = userMap.get(sb.Sales_Executive_1__c);
                BookingCreatorConstants.RoleHierarchy h = BookingCreatorConstants.getHierarchy(u);
                
                sb.Sales_Manager__c = h.salesManager;
                sb.Head_of_Sales__c = h.headOfSales;
                sb.Chief_Sales_Officer__c = h.cso != null ? h.cso : sb.Chief_Sales_Officer__c;
            }else{
                sb.Sales_Manager__c = null;
                sb.Head_of_Sales__c = null;
            }  
            
            if (sb.Sales_Executive_2__c != null) {
                User u = userMap.get(sb.Sales_Executive_2__c);
                BookingCreatorConstants.RoleHierarchy h = BookingCreatorConstants.getHierarchy(u);
                
                sb.Sales_Manager_2__c   = h.salesManager;
                sb.Head_of_Sales_2__c   = h.headOfSales;
                sb.Chief_Sales_Officer__c = h.cso != null ? h.cso : sb.Chief_Sales_Officer__c;
            }else{
                sb.Sales_Manager_2__c = null;
                sb.Head_of_Sales_2__c = null;
            }
            
            if (sb.Sales_Executive_3__c != null) {
                User u = userMap.get(sb.Sales_Executive_3__c);
                BookingCreatorConstants.RoleHierarchy h = BookingCreatorConstants.getHierarchy(u);
                
                sb.Sales_Manager_3__c   = h.salesManager;
                sb.Head_of_Sales_3__c   = h.headOfSales;
                sb.Chief_Sales_Officer__c = h.cso != null ? h.cso : sb.Chief_Sales_Officer__c;
            }else{
                sb.Sales_Manager_3__c = null;
                sb.Head_of_Sales_3__c = null;
            }
        }
    }
    
    public void AfterInsertEvent() {
        //SalesBookingHelper.populateSalesBookingDetails(this.recordNewList, false);// added by vikas
        
        //Added by Ikram Khan to handle Sales Booking with pre-populated Account
        List<Sales_Booking__c> accountPopulatedRecords = new List<Sales_Booking__c>();
        Set<Id> sbIds = new Set<Id>();
        for(Sales_Booking__c sb : this.recordNewList) {
           
            if (sb.Account__c != null) {
                accountPopulatedRecords.add(sb);
            }  

            if(sb.Lead__c != null){
                sbIds.add(sb.Id);
            }

        }

        if(!sbIds.isEmpty()){
            shareRecWithMarketingManager(sbIds);//added by manasi (bitrix - 27124)
        }
        
        if (!accountPopulatedRecords.isEmpty()) {
            OriginalBookingChecks(accountPopulatedRecords);
        }

        updateAgencyOnboardingStage2StatusOnBookingCreate(this.recordNewList);


    }

    private static void updateAgencyOnboardingStage2StatusOnBookingCreate(List<Sales_Booking__c> newBookings) {
        try {
            Set<Id> agencyIds = new Set<Id>();
            for (Sales_Booking__c sb : newBookings) {
                if (sb.Agency__c != null) {
                    agencyIds.add(sb.Agency__c);
                }
            }

            if (agencyIds.isEmpty()) {
                return;
            }

            Set<Id> onboardingIds = new Set<Id>();
            for (Agency__c agencyRec : [
                SELECT Id, Agency_Onboarding__c
                FROM Agency__c
                WHERE Id IN :agencyIds
            ]) {
                if (agencyRec.Agency_Onboarding__c != null) {
                    onboardingIds.add(agencyRec.Agency_Onboarding__c);
                }
            }

            if (!onboardingIds.isEmpty()) {
                AgencyOnboardingService.evaluateAndUpdateStage2Status(new List<Id>(onboardingIds));
            }
        } catch (Exception ex) {
            System.debug('updateAgencyOnboardingStage2StatusOnBookingCreate failed: ' + ex.getMessage());
        }
    }

    public void AfterUpdateEvent() {
        SalesBookingHelper.createTASFundAllocTask(this.recordNewMap);//K1
        Set<Id> salesBookingIds = new Set<Id>();// Added by Vikas
        List<Sales_Booking__c> eligibleRecords = new List<Sales_Booking__c>();
        Map<Id,Sales_Booking__c> sbAccIds = new Map<Id,Sales_Booking__c>();
        List<Sales_Booking__c> accountPopulatedRecords = new List<Sales_Booking__c>();
        Set<Id> callingListUpdateSbIds = new Set<Id>(); // Stores IDs for Calling List updates
        for(Sales_Booking__c sb : this.recordNewList) {
            Sales_Booking__c oldSB = this.recordOldMap.get(sb.Id);
            if(sb.Account__c != oldSB.Account__c || sb.Head_of_Sales__c != oldSB.Head_of_Sales__c 
               || sb.Sales_Manager__c != oldSB.Sales_Manager__c || sb.Sales_Executive_3__c != oldSB.Sales_Executive_3__c 
               || sb.Sales_Executive_2__c != oldSB.Sales_Executive_2__c || sb.Sales_Executive_1__c != oldSB.Sales_Executive_1__c){
                   sbAccIds.put(sb.Id,sb);
               }
            String cutoffDateString = Label.Cutoff_Date;
            Date cutoffDate = Date.valueOf(cutoffDateString);
            if(sb.Not_To_Create_CD__c == false && sb.Commission_Created__c == false && sb.Deal_Submission_Date__c > cutoffDate) {
                eligibleRecords.add(sb);
            }
            
            if (oldSB.Account__c == null && sb.Account__c != null) {
                accountPopulatedRecords.add(sb);
            }
            
            // Added by Vikas
            if(sb.Deal_Status__c == 'Resale Completed' && sb.Deal_Status__c != oldSB.Deal_Status__c) {
                salesBookingIds.add(sb.Id);
            }
            
            // Check for Welcome Call logic (Cancellation / Reinstatement)
            Boolean wasExcluded = SalesBookingConstants.SBCancellationStatusSet.contains(oldSB.Deal_Status__c);
            Boolean isExcluded = SalesBookingConstants.SBCancellationStatusSet.contains(sb.Deal_Status__c);
            if(wasExcluded != isExcluded) {
                callingListUpdateSbIds.add(sb.Id);
            }
        }
        if(!eligibleRecords.isEmpty()) {
            System.debug('eligibleRecords==' + eligibleRecords);
            CommissionDetailCalcualtionUpdated.processCommissions(eligibleRecords);
        }
        if(!sbAccIds.values().isEmpty()){
            updateAccountOnFGR(sbAccIds);
        }
        
        
        
        // Added by Vikas
        if(!salesBookingIds.isEmpty()) {
            
            //list<Id> invCancelled = new list<Id>(); 
            Set<Id> paymentTermIds = new Set<Id>();
            List<Invoice__c> invoicesToUpdate = new List<Invoice__c>();
            
            List<string> strTType = new list<String>{'Admin fee Invoice', 'Payment plan Invoices','Oqood Invoice','Hand Over Invoice','Furniture Pack Invoice','Service Charges'};
                
                for(Sales_Booking__c sb: [SELECT Id, (SELECT Id FROM Cases__r LIMIT 1), (SELECT Id, Payment_Term__c, Transaction_Type_Name__c FROM Invoices__r WHERE Transaction_Type_Name__c in: strTType and Cancelled__c = false and Invoice_Category__c ='Actual' and Transaction_Type_Name__c!='NOC for resale') FROM Sales_Booking__c WHERE Id IN: salesBookingIds]) {
                    if(!sb.Cases__r.isEmpty() && sb.Cases__r.size() > 0 && sb.Invoices__r.size() > 0) {
                        for(Invoice__c inv : sb.Invoices__r) {
                            inv.Cancelled_for_Resale__c = true;
                            inv.Cancelled__c = true;
                            inv.Cancellation_GL_Date__c=system.today();
                            invoicesToUpdate.add(inv);
                            if(String.isNotEmpty(inv.Payment_Term__c) && inv.Transaction_Type_Name__c == 'Payment plan Invoices') {
                                paymentTermIds.add(inv.Payment_Term__c);
                            }
                        }
                        
                    }
                } 
            
            if(!invoicesToUpdate.isEmpty()) {
                UnapplyTransactions.unapplyTransactions(UnapplyTransactions.getPositiveTransactionsForInvoices(invoicesToUpdate));
                update invoicesToUpdate;
            }
            
            if(!paymentTermIds.isEmpty()) {
                List<Payment_Line_Item__c> pliList = new List<Payment_Line_Item__c> ();
                for(Id pli :paymentTermIds) {
                    Payment_Line_Item__c plToUpdate = new Payment_Line_Item__c();
                    plToUpdate.id = pli;
                    plToUpdate.Resale_Eligible_For_Merge__c = true;
                    pliList.add(plToUpdate);
                }
                if(!pliList.isEmpty()) {
                    UPDATE pliList;
                }
            }
            
            
        }
        
        if (!accountPopulatedRecords.isEmpty()) {
            OriginalBookingChecks(accountPopulatedRecords);
        }

        if (!callingListUpdateSbIds.isEmpty()) {
           updateCallingListStatusOnBookingChange(
    callingListUpdateSbIds,
    recordNewMap,
    recordOldMap
);
        }
        
        createHandOverCaseAndInvoices();
    }
    
    public void createHandOverCaseAndInvoices() {
        Id handoverRTId = Schema.SObjectType.Case.getRecordTypeInfosByName().get('Handover').getRecordTypeId();
        List<Case> casesToInsert = new List<Case>();
        Set<Id> salesBookingIds = new Set<Id>();
    
        for(Sales_Booking__c sb : this.recordNewList) {
            Sales_Booking__c oldSb = this.recordOldMap != null ? this.recordOldMap.get(sb.Id) : null;
    
            Boolean createCase = false;
            if(isInsert && sb.Is_Handover_Letter_Sent__c) {
                createCase = true;
            }
            else if(isUpdate && sb.Is_Handover_Letter_Sent__c && (oldSb == null || oldSb.Is_Handover_Letter_Sent__c != true)) {
                createCase = true;
            }
    
            if(createCase) {
                salesBookingIds.add(sb.Id);
            }
        }
    
        if(salesBookingIds.isEmpty()) {
            return;
        }
    
        Set<Id> salesBookingsWithOpenCases = new Set<Id>();
    
        for(Case c : [SELECT Id, Sales_Booking__c FROM Case WHERE Sales_Booking__c IN :salesBookingIds AND Status NOT IN ('Closed', 'Cancelled') AND RecordTypeId =:handoverRTId]) {
            salesBookingsWithOpenCases.add(c.Sales_Booking__c);
        }
    
        salesBookingIds.removeAll(salesBookingsWithOpenCases);
    
        if(salesBookingIds.isEmpty()) {
            return;
        }
    
        Map<Id, Customer_Unit__c> bookingToUnitMap = new Map<Id, Customer_Unit__c>();
    
        for(Customer_Unit__c cu : [SELECT Id, Sales_Booking__c FROM Customer_Unit__c WHERE Sales_Booking__c IN :salesBookingIds]) {
            bookingToUnitMap.put(cu.Sales_Booking__c, cu);
        }
    
        for(Id salesBookingId : salesBookingIds) {
            Customer_Unit__c cu = bookingToUnitMap.get(salesBookingId);
    
            casesToInsert.add(new Case(
                                        RecordTypeId = handoverRTId,
                                        Sales_Booking__c = salesBookingId,
                                        Existing_Customer_Unit__c = cu != null ? cu.Id : null,
                                        Subject = 'Handover',
                                        Status = 'New'
                                    )
                             );
        }
    
        if(!casesToInsert.isEmpty()) {
            insert casesToInsert;
        
            List<Task> tasksToInsert = new List<Task>();
        
            for(Case c : casesToInsert) {
                tasksToInsert.add(
                    new Task(
                        WhatId = c.Id,
                        Subject = 'Generate Future Invoices for Handover &amp; Confirm BCC',
                        Status = 'Open',
                        Priority = 'Normal',
                        Task_Type__c = 'Handover',
                        Task_Description__c = 'Generate Future Invoices for Handover &amp; Confirm BCC'
                    )
                );
            }
        
            insert tasksToInsert;
        }

    	List<String> paymentLineItemIds = new List<String>();

        for(Payment_Line_Item__c pli : [
            SELECT Id
            FROM Payment_Line_Item__c
            WHERE Selected_Payment_Plan__r.Sales_Booking__c IN :salesBookingIds
            AND Invoice_Generated__c = false
            AND Selected_Payment_Plan__r.FGR_Payment_Plan__c = false
            AND Selected_Payment_Plan__r.Is_Furniture_Package__c = false
            AND Selected_Payment_Plan__r.Payment_Plan__r.Name != 'DLD Payment Plan'
        ]) {
            paymentLineItemIds.add(pli.Id);
        }
    
        if(!paymentLineItemIds.isEmpty()) { 
            CreateInvoiceController.byPassQuery = true;
            CreateInvoiceController.ProfromaInvoiveCreationFromInstallment(paymentLineItemIds, true);

        }
	}
    
    public void updateAccountOnFGR(Map<Id,Sales_Booking__c> sbAccIds){
        List<Fixed_Guaranteed_Returns__c> fgrList = new List<Fixed_Guaranteed_Returns__c>();
        for(Fixed_Guaranteed_Returns__c fgr : [SELECT Id, Account__c, Sales_Booking__c FROM Fixed_Guaranteed_Returns__c WHERE Sales_Booking__c IN: sbAccIds.keySet()]){
            fgr.Account__c = sbAccIds.get(fgr.Sales_Booking__c).Account__c;
            fgr.Sales_Executive_1__c = sbAccIds.get(fgr.Sales_Booking__c).Sales_Executive_1__c;
            fgr.Sales_Executive_2__c = sbAccIds.get(fgr.Sales_Booking__c).Sales_Executive_2__c;
            fgr.Sales_Executive_3__c = sbAccIds.get(fgr.Sales_Booking__c).Sales_Executive_3__c;
            fgr.Sales_Manager__c = sbAccIds.get(fgr.Sales_Booking__c).Sales_Manager__c;
            fgr.Head_of_Sales__c = sbAccIds.get(fgr.Sales_Booking__c).Head_of_Sales__c;
            fgrList.add(fgr);
        }
        if(!fgrList.isEmpty()){
            UPDATE fgrList;
        }
    }
    
    public void OriginalBookingChecks(List<Sales_Booking__c>  recordNewList){
        Set<Id> invIds = new Set<Id>();
        Set<Id> execIds = new Set<Id>();
        Set<Id> accIds = new Set<Id>();
        Set<Id> SbIds = new Set<Id>();
        List<Sales_Booking__c> ToBeUpdatedSb = new List<Sales_Booking__c>();
        Map<String, Integer> bookingCountMap = new Map<String, Integer>();
        
        
        
        for (Sales_Booking__c sb : recordNewList) {
            if (sb.Inventory__c != null && sb.Sales_Executive_1__c != null && sb.Account__c != null) {
                invIds.add(sb.Inventory__c);
                execIds.add(sb.Sales_Executive_1__c);
                accIds.add(sb.Account__c);
                SbIds.add(sb.Id);
            }
        }
        
        DateTime nintyDaysAgo = DateTime.now().addDays(-90);
        
        List<Sales_Booking__c> existingBookings = [
            SELECT Id, CreatedDate, Inventory__c, Sales_Executive_1__c, Account__c, Name
            FROM Sales_Booking__c 
            WHERE Inventory__c IN :invIds 
            AND Sales_Executive_1__c IN :execIds 
            AND Account__c IN :accIds
            AND Id NOT IN :SbIds
            AND CreatedDate >= :nintyDaysAgo
            WITH SYSTEM_MODE
            ORDER BY CreatedDate ASC
        ];  
        
        
        Map<String, Sales_Booking__c> latestDateMap = new Map<String, Sales_Booking__c>();
        for (Sales_Booking__c eb : existingBookings) {
            String key = eb.Inventory__c + '-' + eb.Sales_Executive_1__c + '-' + eb.Account__c;
            
            // Count bookings
            if (!bookingCountMap.containsKey(key)) {
                bookingCountMap.put(key, 1);
            } else {
                bookingCountMap.put(key, bookingCountMap.get(key) + 1);
            }
            if (!latestDateMap.containsKey(key)) {
                latestDateMap.put(key, eb);
            }
        }
        
        for (Sales_Booking__c nb : recordNewList) {
            String key = nb.Inventory__c + '-' + nb.Sales_Executive_1__c + '-' + nb.Account__c;
            DateTime currentDate = nb.CreatedDate != null ? nb.CreatedDate : System.now();
            
            Sales_Booking__c sb = new Sales_Booking__c();
            sb.Id = nb.Id;
            
            if (latestDateMap.containsKey(key)) {
                DateTime latestDate = latestDateMap.get(key).CreatedDate;
                
                Integer daysBetween = Integer.valueOf((currentDate.getTime() - latestDate.getTime()) / (1000 * 60 * 60 * 24));
                if (daysBetween <= 90) {
                    sb.Original_Booking_Date__c = Date.valueof(latestDateMap.get(key).CreatedDate);
                    sb.Original_Sales_Booking_number__c = latestDateMap.get(key).Name;
                }else{
                    sb.Original_Booking_Date__c = Date.valueof(currentDate);
                    sb.Original_Sales_Booking_number__c = nb.Name;
                }
            }else{
                sb.Original_Booking_Date__c = Date.valueof(currentDate);
                sb.Original_Sales_Booking_number__c = nb.Name;
            }
            //String keyy = nb.Inventory__c + '-' + nb.Sales_Executive_1__c + '-' + nb.Account__c;
            
            
            Integer totalCount = bookingCountMap.containsKey(key)
                ? bookingCountMap.get(key) + 1
                : 1;
            
            sb.Count_of_total_booking__c = totalCount;
            
            ToBeUpdatedSb.add(sb);
        }
        
        if(!ToBeUpdatedSb.isempty()){
            String jsonList = JSON.serialize(ToBeUpdatedSb);
            updateSalesBookingsAsync(jsonList);
        }
    }
    
    @future
    public static void updateSalesBookingsAsync(String serializedList) {
        if (String.isBlank(serializedList)) return;
        
        try {
            List<Sales_Booking__c> recordsToUpdate = (List<Sales_Booking__c>)JSON.deserialize(serializedList, List<Sales_Booking__c>.class);
            if (!recordsToUpdate.isEmpty()) {
                update recordsToUpdate;
            }
        } catch (Exception e) {
            System.debug('Error in updateSalesBookingsAsync: ' + e.getMessage());
        }
    }

    public static void updateCallingListStatusOnBookingChange(
    Set<Id> sbIds,
    Map<Id, Sales_Booking__c> newMap,
    Map<Id, Sales_Booking__c> oldMap
){

    if(sbIds == null || sbIds.isEmpty()) {
        return;
    }

    List<Calling_List__c> clList = [
        SELECT Id,
               Sales_Booking__c,
               Call_Outcome__c
        FROM Calling_List__c
        WHERE Sales_Booking__c IN :sbIds
        AND RecordType.DeveloperName = 'Welcome_Call'
    ];

    List<Calling_List__c> toUpdate = new List<Calling_List__c>();

    for(Calling_List__c cl : clList){

        Sales_Booking__c sb = newMap.get(cl.Sales_Booking__c);
        Sales_Booking__c oldSb = oldMap.get(cl.Sales_Booking__c);

        if(sb == null || oldSb == null) {
            continue;
        }

        Boolean wasExcluded =
            SalesBookingConstants.SBCancellationStatusSet.contains(oldSb.Deal_Status__c);

        Boolean isExcluded =
            SalesBookingConstants.SBCancellationStatusSet.contains(sb.Deal_Status__c);

        // Booking Cancelled/Rejected
        if(!wasExcluded && isExcluded){

            if(cl.Call_Outcome__c != 'Successful Welcome Call'
               && cl.Call_Outcome__c != 'Booking/URF Cancelled'){

                cl.Call_Outcome__c = 'Booking/URF Cancelled';
                toUpdate.add(cl);
            }
        }

        
        // Booking Reinstated
        if(wasExcluded && !isExcluded){

            if(cl.Call_Outcome__c == 'Booking/URF Cancelled'){

                cl.Call_Outcome__c = 'Booking Reinstated';
                toUpdate.add(cl);
            }
        }
    }

    if(!toUpdate.isEmpty()){
        update toUpdate;
    }
}
    public void shareRecWithMarketingManager(Set<Id>  sbIds){ //added by manasi (bitrix - 27124)
        String leadPersonRecordTypeDevName = 'Person_Lead';
        String teleSalesRecordTypeDevName = 'Telesales_Leads';
        String leadSourcesString = System.Label.Sales_Booking_TeleSales_Lead_Sources;
        String marketingManagerGroup = 'Marketing_Managers';
        List<String> leadSources = String.isNotBlank(leadSourcesString)?leadSourcesString.Split(','):null;

        List<Group> grp = [SELECT Id,Type FROM Group WHERE DeveloperName = :marketingManagerGroup];
        
         List<Sales_Booking__Share> sharesToInsert = new List<Sales_Booking__Share>();


        if(leadSources != null && !(grp.isEmpty())){
            for(Sales_Booking__c sb : [Select Id, Lead__c,Lead__r.RecordType.DeveloperName,Lead__r.TeleSalesLead__c,Lead__r.TeleSalesLead__r.RecordType.DeveloperName,Lead__r.TeleSalesLead__r.LeadSource
                                        From Sales_Booking__c
                                        Where Lead__r.RecordType.DeveloperName = :leadPersonRecordTypeDevName
                                        And Lead__r.TeleSalesLead__c != null
                                        And Lead__r.TeleSalesLead__r.RecordType.DeveloperName = :teleSalesRecordTypeDevName
                                        And Lead__r.TeleSalesLead__r.LeadSource in :leadSources
                                        And Id in :sbIds]){
                    Sales_Booking__Share sbShare = new Sales_Booking__Share();
                    sbShare.ParentId = sb.Id;
                    sbShare.UserOrGroupId = grp[0].Id;
                    sbShare.AccessLevel = 'Read';
                    sbShare.RowCause = Schema.Sales_Booking__Share.RowCause.Manual;

                    sharesToInsert.add(sbShare);


                            
            }
        }

        if(!sharesToInsert.isEmpty()){
            insert sharesToInsert;
        }
    }

}