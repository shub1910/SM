public without sharing class APInvoiceTriggerHandler {
    List<AP_Invoice__c> recordNewList = new List<AP_Invoice__c>();
    List<AP_Invoice__c> recordOldList = new List<AP_Invoice__c>();
    Map<Id, AP_Invoice__c> recordNewMap = new Map<Id, AP_Invoice__c>();
    Map<Id, AP_Invoice__c> recordOldMap = new Map<Id,AP_Invoice__c>();
    Boolean isInsert, isUpdate, isDelete, isUndelete = false;
    public static boolean recursionController = false;
    
    public APInvoiceTriggerHandler(List<AP_Invoice__c> newList, List<AP_Invoice__c> oldList, Map<Id, AP_Invoice__c> newMap, Map<Id, AP_Invoice__c> oldMap, boolean isInsert, boolean isUpdate, Boolean isDelete, Boolean isUndelete) {
        this.recordNewList = newList;
        this.recordOldList = oldList;
        this.recordNewMap = newMap;
        this.recordOldMap = oldMap;
        this.isInsert = isInsert;
        this.isUpdate = isUpdate;
        this.isDelete = isDelete;
        this.isUndelete = isUndelete;
    }
    /*public void BeforeInsertEvent(){}
    public void BeforeUpdateEvent(){}
    public void BeforeDeleteEvent(){}*/
    public void AfterInsertEvent(){
        updateFGRFields(recordNewMap,recordOldMap, 'INSERT');
        APInvoiceCalloutHelper.processInvoices(recordNewMap,recordOldMap);
        createFGRFundTransferCase(recordNewList, null);
    }
    public void AfterUpdateEvent(){
        updateFGRFields(recordNewMap,recordOldMap, 'UPDATE');
        APInvoiceCalloutHelper.processInvoices(recordNewMap,recordOldMap);
        createFGRFundTransferCase(recordNewList, recordOldMap);
    }
    /*public void AfterDeleteEvent(){}
    public void AfterUndeleteEvent(){}*/
    
    public static void updateFGRFields(Map<Id, AP_Invoice__c> newMap, Map<Id, AP_Invoice__c> oldMap, String triggerType){
        List<AP_Invoice__c> invList = newMap.values();
        Set<Id> bookingIds = new Set<Id>();
        Set<Id> fgrPSids = new Set<Id>();
        if(triggerType == 'INSERT'){
            ApFGRInvoiceCallout(newMap, null);
        }
        
        if(triggerType == 'UPDATE') {
            ApFGRInvoiceCallout(newMap, oldMap);
        }
        for(AP_Invoice__c inv : invList){
            Decimal amountPaid;
            String statusValue;
            if(triggerType == 'UPDATE'){
                amountPaid = oldMap.get(inv.Id).Amount_Paid__c;
                statusValue = oldMap.get(inv.Id).Invoice_Status__c;
            }
            //-----------------Logic for FGR---------
            if(inv.Amount_Paid__c != amountPaid && inv.Fixed_Guaranteed_Returns__c == null 
               && (inv.Sales_Booking__c != null)){
                bookingIds.add(inv.Sales_Booking__c);
            }
            //-----------------Logic for FGR---------
            
            //-----------------Logic for FGR Payment Schedules---------
            if(inv.FGR_Payment_Schedule__c != null && inv.Invoice_Status__c == 'Fully Paid' && inv.Invoice_Status__c != statusValue){
                fgrPSids.add(inv.FGR_Payment_Schedule__c);
            }
            //-----------------Logic for FGR Payment Schedules---------
        }
        if(!fgrPSids.isEmpty()){
            updateFGRPaymentSchedules(fgrPSids);
        }
        if(!bookingIds.isEmpty()){
            updateFGRAmount(bookingIds);
        }
    }
    
    public static void updateFGRAmount(Set<Id> bookingIds){
        List<AggregateResult> aggResult = [SELECT SUM(Amount_Paid__c) amt, Sales_Booking__c sbId FROM AP_Invoice__c WHERE Fixed_Guaranteed_Returns__c = Null 
                                           AND Sales_Booking__c IN: bookingIds GROUP BY Sales_Booking__c];
        Map<Id,Decimal> totalPaidAmountMap = new Map<Id,Decimal>();
        
        List<Fixed_Guaranteed_Returns__c> fgrList = new List<Fixed_Guaranteed_Returns__c>();
        for(AggregateResult agg : aggResult){
            Decimal sumAmount = (Decimal) agg.get('amt');
            Id sbId = (Id) agg.get('sbId');
            totalPaidAmountMap.put(sbId,sumAmount);
        }
        for(Fixed_Guaranteed_Returns__c fgr : [SELECT Id, Amount_Received__c, Sales_Booking__c FROM Fixed_Guaranteed_Returns__c WHERE Sales_Booking__c IN: bookingIds]){
            fgr.Amount_Received__c = totalPaidAmountMap.get(fgr.Sales_Booking__c);
            fgrList.add(fgr);
        }
        if(!fgrList.isEmpty()){
            UPDATE fgrList;
        }
    }
    
    public static void updateFGRPaymentSchedules(Set<Id> fgrPSids){
        List<FGR_Payment_Schedule__c> fsList = new List<FGR_Payment_Schedule__c>();
        for(FGR_Payment_Schedule__c fs : [SELECT Id, Paid__c FROM FGR_Payment_Schedule__c WHERE Id IN: fgrPSids]){
            fs.Paid__c = true;
            fsList.add(fs);
        }
        if(!fsList.isEmpty()){
            UPDATE fsList;
        }
    }
    
     public static void ApFGRInvoiceCallout(Map<Id, AP_Invoice__c> newMap, Map<Id, AP_Invoice__c> oldMap){
        Set<Id> invoiceIdsToProcess = new Set<Id>();

        for (AP_Invoice__c inv : newMap.values()) {
            Boolean isSyncTriggered = (oldMap == null) ? inv.Sync_AP_Invoive_to_Oracle__c 
                                        : (inv.Sync_AP_Invoive_to_Oracle__c && !oldMap.get(inv.Id).Sync_AP_Invoive_to_Oracle__c);

            if (isSyncTriggered && inv.Oracle_Invoice_Id__c == null && 
                (inv.is_FGR__c || inv.Invoice_Type__c == 'FGR')) {
                
                invoiceIdsToProcess.add(inv.Id);
            }
        }

        if (invoiceIdsToProcess.isEmpty()) {
            return;
        }

        Map<Id, Id> invoiceAccountMap = new Map<Id, Id>();
        for (AP_Invoice__c inv : [SELECT Id, Fixed_Guaranteed_Returns__r.Account__c FROM AP_Invoice__c WHERE Id IN :invoiceIdsToProcess]) {
            if(inv.Fixed_Guaranteed_Returns__r != null && inv.Fixed_Guaranteed_Returns__r.Account__c != null) {
                invoiceAccountMap.put(inv.Id, inv.Fixed_Guaranteed_Returns__r.Account__c);
            } else {
                invoiceAccountMap.put(inv.Id, null);
            }
        }

        if (!invoiceAccountMap.isEmpty()) {
            Id jobId = System.enqueueJob(new APCommissionHandler(invoiceAccountMap, 'FGR'));
            System.debug('jobID ==> ' + jobId);
        }
     }
    
    public static void createFGRFundTransferCase(List<AP_Invoice__c> newList, Map<Id, AP_Invoice__c> oldMap) {
        List<AP_Invoice__c> eligibleInvoices = new List<AP_Invoice__c>();
        Set<Id> customerUnitIds = new Set<Id>();
        Set<Id> fgrPaymentScheduleIds = new Set<Id>();
    
        for (AP_Invoice__c apInv : newList) {    
            System.debug('Hi0.5' + apInv.Mode_Of_Payment__c + ' '+ apInv.Customer_Unit__c + ' '+apInv.Invoice_Category__c + ' '+apInv.Fixed_Guaranteed_Returns__c);
            if (apInv.Mode_Of_Payment__c == 'Against Unit' && apInv.Customer_Unit__c != null && apInv.Invoice_Category__c == 'Actual' && apInv.Fixed_Guaranteed_Returns__c != null 
                	&& apInv.FGR_Payment_Schedule__c != null && (oldMap == null || oldMap.get(apInv.Id).Mode_Of_Payment__c != 'Against Unit')) {
                        System.debug('Hi1');
                eligibleInvoices.add(apInv);
                customerUnitIds.add(apInv.Customer_Unit__c);
                fgrPaymentScheduleIds.add(apInv.FGR_Payment_Schedule__c);
            }
        }
    
        if (eligibleInvoices.isEmpty()) {
            return;
        }

        Map<Id, FGR_Payment_Schedule__c> fgrPaymentScheduleMap = new Map<Id, FGR_Payment_Schedule__c>(
                    [SELECT Id, Name, Mode_Of_Payment__c, Due_Date__c, Fixed_Guaranteed_Returns__c FROM FGR_Payment_Schedule__c WHERE Id IN :fgrPaymentScheduleIds]
                );

        // Query Customer Units
        Map<Id, Customer_Unit__c> cuMap = new Map<Id, Customer_Unit__c>([SELECT Id, Sales_Booking__c, Account__c FROM Customer_Unit__c WHERE Id IN :customerUnitIds]);
    
        Set<Id> salesBookingIds = new Set<Id>();
        for (Customer_Unit__c cu : cuMap.values()) {
            if (cu.Sales_Booking__c != null) {
                salesBookingIds.add(cu.Sales_Booking__c);
            }
        }
    
        Map<Id, Id> bookingToBuyerIdMap = new Map<Id, Id>();
        for (Buyer__c buyer : [SELECT Id, Sales_Booking__c FROM Buyer__c WHERE Sales_Booking__c IN :salesBookingIds AND Primary_Party__c = true]) {
            if (!bookingToBuyerIdMap.containsKey(buyer.Sales_Booking__c)) {
                bookingToBuyerIdMap.put(buyer.Sales_Booking__c, buyer.Id);
            }
        }
    
        Map<Id, List<Object>> salesBookingToJson = new Map<Id, List<Object>>();
        Map<Id, AP_Invoice__c> salesBookingToInvoice = new Map<Id, AP_Invoice__c>();
    
        for (AP_Invoice__c apInv : eligibleInvoices) {
            Customer_Unit__c cu = cuMap.get(apInv.Customer_Unit__c);
    
            if (cu == null || cu.Sales_Booking__c == null) {
                continue;
            }
    
            Id salesBookingId = cu.Sales_Booking__c;
    
            if (!salesBookingToJson.containsKey(salesBookingId)) {
                salesBookingToJson.put(salesBookingId, new List<Object>());
                salesBookingToInvoice.put(salesBookingId, apInv);
            }
    
            Decimal amountPaid = apInv.Amount_Paid__c != null ? apInv.Amount_Paid__c : 0;
            Decimal fundsOnHold = apInv.Funds_On_Hold__c != null ? apInv.Funds_On_Hold__c : 0;
            salesBookingToJson.get(salesBookingId).add(
                new Map<String, Object>{
                    'Id' => apInv.Id,
                    'Name' => apInv.Name,
                    'Customer_Unit__c' => apInv.Customer_Unit__c,
                    'amountToTransfer' => apInv.Due_Amount__c - amountPaid - fundsOnHold,
                    'Amount_Paid__c' => apInv.Amount_Paid__c,
                    'Due_Amount__c' => apInv.Due_Amount__c,
                    'Balance_To_Pay__c' => apInv.Due_Amount__c - amountPaid - fundsOnHold,
                    'FGR_Payment_Schedule__c' => apInv.FGR_Payment_Schedule__c,
                    'FGR_Payment_Schedule_Name' => fgrPaymentScheduleMap.containsKey(apInv.FGR_Payment_Schedule__c)
                                                    ? fgrPaymentScheduleMap.get(apInv.FGR_Payment_Schedule__c).Name
                                                    : null,
                    'isAPInvoice' => true
                }
            );
        }
    
        List<Case> casesToInsert = new List<Case>();
        for(Id salesBookingId : salesBookingToJson.keySet()) {
            AP_Invoice__c sampleInvoice = salesBookingToInvoice.get(salesBookingId);
            Customer_Unit__c cu = cuMap.get(sampleInvoice.Customer_Unit__c);
    
            Decimal amountPaid = sampleInvoice.Amount_Paid__c != null ? sampleInvoice.Amount_Paid__c : 0;
            Decimal fundsOnHold = sampleInvoice.Funds_On_Hold__c != null ? sampleInvoice.Funds_On_Hold__c : 0;
            Case cs = new Case();
            cs.RecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByName().get('FGR Fund Transfer').getRecordTypeId();
            cs.Status = 'New';
            cs.Subject = 'FGR Fund Transfer - ' + sampleInvoice.Name;
    		cs.Origin = 'Salesforce';
            cs.Existing_Customer_Unit__c = sampleInvoice.Customer_Unit__c;
    		cs.Amount__c = sampleInvoice.Due_Amount__c - amountPaid - fundsOnHold;
            
            cs.Sales_Booking__c = salesBookingId;
    
            if (cu != null) {
                cs.AccountId = cu.Account__c;
                if (bookingToBuyerIdMap.containsKey(salesBookingId)) {
                    cs.Buyer__c = bookingToBuyerIdMap.get(salesBookingId);
                }
            }
    
            cs.JSON_Data__c = JSON.serialize(salesBookingToJson.get(salesBookingId));
            casesToInsert.add(cs);
        }
    
        if (!casesToInsert.isEmpty()) {
            insert casesToInsert;
            
            List<Case_Unit__c> caseUnitsToInsert = new List<Case_Unit__c>();
            
            Set<Id> fgrPaymentScheduleIdList = new Set<Id>();
			Map<Case_Unit__c, Id> caseUnitToScheduleMap = new Map<Case_Unit__c, Id>();
            
            for(Case c: casesToInsert) {
                Case_Unit__c cu = new Case_Unit__c();
            	cu.Case__c = c.Id;
                List<Object> rawList = (List<Object>) JSON.deserializeUntyped(c.JSON_Data__c);
                for (Object rawEntry : rawList) {
                    Map<String, Object> entry = (Map<String, Object>) rawEntry;
                    if (entry.containsKey('Customer_Unit__c')) {
                        String cuId = (String) entry.get('Customer_Unit__c');
                        if (String.isNotBlank(cuId)) {
                            cu.Customer_Unit__c = cuId;
                        }
                    }
                    cu.Amount__c = (Decimal) entry.get('amountToTransfer');
                    cu.AP_Invoice__c = (String) entry.get('Id');
                	cu.FGR_Payment_Schedule__c = (String) entry.get('FGR_Payment_Schedule__c');
                    
                    if (String.isNotBlank(cu.FGR_Payment_Schedule__c)) {
                        try {
                            Id scheduleId = (Id) cu.FGR_Payment_Schedule__c;
                            fgrPaymentScheduleIds.add(scheduleId);
                            caseUnitToScheduleMap.put(cu, scheduleId);
                        } catch (Exception e) {
                            // Ignore invalid Ids
                        }
                    }
                    caseUnitsToInsert.add(cu);
                }
            }
            
            if (!fgrPaymentScheduleIds.isEmpty()) {
                //Map<Id, FGR_Payment_Schedule__c> scheduleMap = new Map<Id, FGR_Payment_Schedule__c>([SELECT Id, Fixed_Guaranteed_Returns__c FROM FGR_Payment_Schedule__c WHERE Id IN :fgrPaymentScheduleIds]);
            
                for (Case_Unit__c cu : caseUnitToScheduleMap.keySet()) {
                    Id scheduleId = caseUnitToScheduleMap.get(cu);
            
                    if (fgrPaymentScheduleMap.containsKey(scheduleId)) {
                        cu.Fixed_Guaranteed_Returns__c = fgrPaymentScheduleMap.get(scheduleId).Fixed_Guaranteed_Returns__c;
                    }
                }
            }
            
            if(!caseUnitsToInsert.isEmpty()) {
                insert caseUnitsToInsert;
            }
        }
    }
}