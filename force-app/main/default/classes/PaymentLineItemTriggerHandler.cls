/*
Class Name: PaymentLineItemTriggerHandler
Class Description: Handler Class for PaymentLineItemTrigger
Author: Jhilik
Created Date: 16/04/2024
*/
public without sharing class PaymentLineItemTriggerHandler {
    List<Payment_Line_Item__c> recordNewList = new List<Payment_Line_Item__c>();
    List<Payment_Line_Item__c> recordOldList = new List<Payment_Line_Item__c>();
    Map<Id, Payment_Line_Item__c> recordNewMap = new Map<Id, Payment_Line_Item__c>();
    Map<Id, Payment_Line_Item__c> recordOldMap = new Map<Id,Payment_Line_Item__c>();
    Boolean isInsert, isUpdate, isDelete, isUndelete = false;

    // Transaction-level plan cache. The three methods below each queried Selected_Payment_Plan__c
    // separately, and the resale chain inserts payment line items twice (payment plan, then DLD),
    // so the same plans were re-read up to six times per transaction.
    // Is_Active__c / Is_Furniture_Package__c are selected rather than filtered in SOQL so one
    // cached query can serve both the callers that need that filter and the one that doesn't.
    private static Map<Id, Selected_Payment_Plan__c> sppCache = new Map<Id, Selected_Payment_Plan__c>();
    private static Set<Id> sppLoaded = new Set<Id>();
    private static Map<Id, Map<String, Payment_Schedule__c>> planToScheduleCache = new Map<Id, Map<String, Payment_Schedule__c>>();
    private static Map<String, Transaction_Type__c> installmentTxTypeCache = new Map<String, Transaction_Type__c>();
    private static Set<String> txTypeProjectsLoaded = new Set<String>();
    private static Set<String> txTypeUsagesLoaded = new Set<String>();

    private static Map<Id, Selected_Payment_Plan__c> loadPaymentPlans(Set<Id> sppIds) {
        Set<Id> toLoad = new Set<Id>();
        for(Id sppId : sppIds) {
            if(sppId != null && !sppLoaded.contains(sppId)) toLoad.add(sppId);
        }
        if(!toLoad.isEmpty()) {
            for(Selected_Payment_Plan__c spp : [SELECT Id, Payment_Plan__c, Is_Active__c, Is_Furniture_Package__c,
                                                       Customer_Unit__c, Customer_Unit__r.Project__c,
                                                       Customer_Unit__r.Inventory__c, Customer_Unit__r.Inventory__r.Usage_Type__c,
                                                       Sales_Offer__c, Sales_Offer__r.Project__c,
                                                       Sales_Offer__r.Inventory__c, Sales_Offer__r.Inventory__r.Usage_Type__c
                                                FROM Selected_Payment_Plan__c WHERE Id IN :toLoad]) {
                sppCache.put(spp.Id, spp);
            }
            sppLoaded.addAll(toLoad);
        }
        Map<Id, Selected_Payment_Plan__c> result = new Map<Id, Selected_Payment_Plan__c>();
        for(Id sppId : sppIds) {
            if(sppCache.containsKey(sppId)) result.put(sppId, sppCache.get(sppId));
        }
        return result;
    }

    public PaymentLineItemTriggerHandler(List<Payment_Line_Item__c> newList, List<Payment_Line_Item__c> oldList, Map<Id, Payment_Line_Item__c> newMap,
                                                        Map<Id, Payment_Line_Item__c> oldMap, boolean isInsert, boolean isUpdate, Boolean isDelete, Boolean isUndelete) {
        this.recordNewList = newList;
        this.recordOldList = oldList;
        this.recordNewMap = newMap;
        this.recordOldMap = oldMap;
        this.isInsert = isInsert;
        this.isUpdate = isUpdate;
        this.isDelete = isDelete;
        this.isUndelete = isUndelete;
    }
    
    public void BeforeInsertEvent() {
        updateVATonPaymentTerm();
        checkForcastDateForConstructionBasedPaymentTerms();
    }
    
    public void BeforeUpdateEvent() {
    }
    
    public void BeforeDeleteEvent() {
    }
    
    public void AfterInsertEvent() {
        updateDownPaymentAmountOnCustomerUnit();
        updatePremiumFinishAmountOnCustomerUnit();
    }
    
    public void AfterUpdateEvent() {
        updateDownPaymentAmountOnCustomerUnit();
        updateAggregatedPaymentLineItem();
        updatePremiumFinishAmountOnCustomerUnit();
    }
    
    public void AfterDeleteEvent(){
        updatePremiumFinishAmountOnCustomerUnit();
    }
    
    public void AfterUndeleteEvent(){
        updatePremiumFinishAmountOnCustomerUnit();
    }

    public void updateDownPaymentAmountOnCustomerUnit(){

        Set<Id> sppIds = new Set<Id>();
    
        for(Payment_Line_Item__c pli : recordNewList){
            if(pli.Selected_Payment_Plan__c != null && pli.Installment__c == 'DP'){
                sppIds.add(pli.Selected_Payment_Plan__c);
            }
        }
    
        if(sppIds.isEmpty()) return;
    
        Map<Id, Decimal> sppToVatSumMap = new Map<Id, Decimal>();
        Map<Id, Decimal> sppToNonVatSumMap = new Map<Id, Decimal>();
    
        for(AggregateResult ar :  [SELECT Selected_Payment_Plan__c sppId, SUM(Total_Amount_Incl_VAT__c) vatSum, SUM(Due_Amount_Number__c) nonVatSum FROM Payment_Line_Item__c 
         WHERE Selected_Payment_Plan__c IN :sppIds AND Installment__c = 'DP' GROUP BY Selected_Payment_Plan__c]
        ){
            sppToVatSumMap.put((Id)ar.get('sppId'), (Decimal)ar.get('vatSum'));
            sppToNonVatSumMap.put((Id)ar.get('sppId'), (Decimal)ar.get('nonVatSum'));
        }
    
        Map<Id,Selected_Payment_Plan__c> selectedPaymentPlanIdToRecMap = loadPaymentPlans(sppIds);
        Map<Id, Customer_Unit__c> cuToUpdate = new Map<Id, Customer_Unit__c>();
    
        for(Selected_Payment_Plan__c spp : selectedPaymentPlanIdToRecMap.values()){
            if(!spp.Is_Active__c || spp.Is_Furniture_Package__c) continue;
            if(spp.Customer_Unit__c != null){
                cuToUpdate.put(
                    spp.Customer_Unit__c,
                    new Customer_Unit__c(
                        Id = spp.Customer_Unit__c,
                        Down_payment_amount__c = sppToVatSumMap.get(spp.Id),
                        Down_Payment_Amount_without_VAT__c = sppToNonVatSumMap.get(spp.Id)
                    )
                );
            }
        }
    
        if(!cuToUpdate.isEmpty()){
            update cuToUpdate.values();
        }
    }
    

    public void updateVATonPaymentTerm(){
        Map<Id, Payment_Line_Item__c> selectedPaymentPlanIdToPaymentLineItemMap = new Map<Id, Payment_Line_Item__c>();
        Map<Id, String> sppIdToCUProjectMap = new Map<Id, String>();
        Map<Id, String> sppIdToUsageTypeMap = new Map<Id, String>();
        Map<String, Transaction_Type__c> projectAndUsageTypeToTransactionTypeMap = new Map<String, Transaction_Type__c>();
        for(Payment_Line_Item__c pli : recordNewList){
            selectedPaymentPlanIdToPaymentLineItemMap.put(pli.Selected_Payment_Plan__c, pli);
        }

        Map<Id,Selected_Payment_Plan__c> selectedPaymentPlanIdToRecMap = loadPaymentPlans(selectedPaymentPlanIdToPaymentLineItemMap.keySet());
        System.debug('selectedPaymentPlanIdToRecMap ::::: '+ selectedPaymentPlanIdToRecMap);
        for(Selected_Payment_Plan__c spp : selectedPaymentPlanIdToRecMap.values()){
            if(!spp.Is_Active__c || spp.Is_Furniture_Package__c) continue;
            if(spp.Customer_Unit__c != NULL){ 
                if(!sppIdToCUProjectMap.containsKey(spp.Id) && spp.Customer_Unit__r.Project__c != NULL){
                    sppIdToCUProjectMap.put(spp.Id, spp.Customer_Unit__r.Project__c);
                }
                if(!sppIdToUsageTypeMap.containsKey(spp.Id) && spp.Customer_Unit__r.Inventory__c != NULL 
                                                            && spp.Customer_Unit__r.Inventory__r.Usage_Type__c != NULL){
                    sppIdToUsageTypeMap.put(spp.Id, spp.Customer_Unit__r.Inventory__r.Usage_Type__c);
                }
            }else if(spp.Sales_Offer__c != null){
                if(!sppIdToCUProjectMap.containsKey(spp.Id) && spp.Sales_offer__r.Project__c != NULL){
                    sppIdToCUProjectMap.put(spp.Id, spp.Sales_offer__r.Project__c);
                }
                if(!sppIdToUsageTypeMap.containsKey(spp.Id) && spp.Sales_Offer__r.Inventory__c != NULL 
                                                            && spp.Sales_Offer__r.Inventory__r.Usage_Type__c != NULL){
                    sppIdToUsageTypeMap.put(spp.Id, spp.Sales_Offer__r.Inventory__r.Usage_Type__c);
                }
            }
        }

        // Re-query only when this insert brings a project or usage type the cache has not covered yet
        Set<String> requestedProjects = new Set<String>(sppIdToCUProjectMap.values());
        Set<String> requestedUsages = new Set<String>(sppIdToUsageTypeMap.values());
        if(!requestedProjects.isEmpty() && !requestedUsages.isEmpty()
            && (!txTypeProjectsLoaded.containsAll(requestedProjects) || !txTypeUsagesLoaded.containsAll(requestedUsages))){
            Set<String> projectsToLoad = new Set<String>(requestedProjects);
            projectsToLoad.addAll(txTypeProjectsLoaded);
            Set<String> usagesToLoad = new Set<String>(requestedUsages);
            usagesToLoad.addAll(txTypeUsagesLoaded);

            for(Transaction_Type__c trTypeRec : [Select Id, VAT_Rate__c, Project__c, Usage_Type__c from Transaction_Type__c
                                            WHERE Project__c IN :projectsToLoad AND Usage_Type__c IN :usagesToLoad
                                            AND Billing_Line__c = 'Installment']){
            String key = trTypeRec.Project__c + trTypeRec.Usage_Type__c;
                if(!installmentTxTypeCache.containsKey(key)){
                    installmentTxTypeCache.put(key, trTypeRec);
                }
            }
            txTypeProjectsLoaded.addAll(projectsToLoad);
            txTypeUsagesLoaded.addAll(usagesToLoad);
        }
        projectAndUsageTypeToTransactionTypeMap = installmentTxTypeCache;
        System.debug('projectAndUsageTypeToTransactionTypeMap ::::: '+ projectAndUsageTypeToTransactionTypeMap);
        if(projectAndUsageTypeToTransactionTypeMap != NULL){
            for(Payment_Line_Item__c pli : recordNewList){
                String key = sppIdToCUProjectMap.get(pli.Selected_Payment_Plan__c) + sppIdToUsageTypeMap.get(pli.Selected_Payment_Plan__c);
                System.debug('key ::::: '+ key);
                pli.VAT__c = projectAndUsageTypeToTransactionTypeMap.get(key) != NULL ? projectAndUsageTypeToTransactionTypeMap.get(key).VAT_Rate__c : 0;
            }
        }
    }
    
    /*Added By    : Rahul Salunke
        Date        : 19/7/24
        Desc        : Method to update forcast date for the construction based milestones(if forcastDate exist)
    */
    public void checkForcastDateForConstructionBasedPaymentTerms(){
        //added to resolve SOQL limit-8th July 2026.
        // A forecast date can only land on a construction-based term with no payment date yet, so
        // establish there is one before querying: the resale plan copy inserts only dated terms,
        // where this method otherwise spends two queries to do nothing.
        Set<Id> sppIds = new Set<Id>();
        for(Payment_Line_Item__c pli : recordNewList){
            if(pli.Selected_Payment_Plan__c != null && pli.Due_Type__c == 'Construction Based' && pli.Payment_Date__c == null) {
                sppIds.add(pli.Selected_Payment_Plan__c);
            }
        }
        if(sppIds.isEmpty()) return;

        Map<Id, Id> sppIdToPpIdMap = new Map<Id, Id>();
        for(Selected_Payment_Plan__c spp : loadPaymentPlans(sppIds).values()) {
            if(spp.Payment_Plan__c != null) sppIdToPpIdMap.put(spp.Id, spp.Payment_Plan__c);
        }

        if(sppIdToPpIdMap.isEmpty()) return;

        Set<Id> planIdsToLoad = new Set<Id>();
        for(Id ppId : sppIdToPpIdMap.values()) {
            if(!planToScheduleCache.containsKey(ppId)) planIdsToLoad.add(ppId);
        }
        if(!planIdsToLoad.isEmpty()) {
            for(Id ppId : planIdsToLoad) {
                planToScheduleCache.put(ppId, new Map<String, Payment_Schedule__c>());
            }
            for(Payment_Schedule__c ps : [SELECT Id, Name, Installment__c, Forecast_Payment_Date__c, Payment_Plan__c, Payment_Milestone__c FROM Payment_Schedule__c WHERE Payment_Plan__c IN :planIdsToLoad ORDER BY Installment__c]) {
                if(!planToScheduleCache.get(ps.Payment_Plan__c).containsKey(ps.Installment__c)) {
                    planToScheduleCache.get(ps.Payment_Plan__c).put(ps.Installment__c, ps);
            }
        }
        }

        for(Payment_Line_Item__c pli : recordNewList){
            if(pli.Selected_Payment_Plan__c != null && sppIdToPpIdMap.containsKey(pli.Selected_Payment_Plan__c)) {
                Id ppId = sppIdToPpIdMap.get(pli.Selected_Payment_Plan__c);
                if(planToScheduleCache.containsKey(ppId) && planToScheduleCache.get(ppId).containsKey(pli.Installment__c)) {
                    Payment_Schedule__c ps = planToScheduleCache.get(ppId).get(pli.Installment__c);
                    if(ps.Payment_Milestone__c == pli.Milestone__c && pli.Due_Type__c == 'Construction Based' && ps.Forecast_Payment_Date__c != null && pli.Payment_Date__c == null) {
                        pli.Forecast_Payment_Date__c = ps.Forecast_Payment_Date__c;
                    }
                }
            }
        }
    }
   
    /*public void updateEstimatedandCompHandOverDates(){
        Set<Id> selectedIdSet = new Set<Id>();
        Set<Id> milestoneIdSet = new Set<Id>();
        for(Payment_Line_Item__c pl: recordNewList){
            if(pl.Selected_Payment_Plan__c != null){
                selectedIdSet.add(pl.Selected_Payment_Plan__c);
            }
            if(pl.Milestone__c != null){
                milestoneIdSet.add(pl.Milestone__c);
            }
            //paymentIdSet.add(pl.Id);   
        }
        Map<Id,Selected_Payment_Plan__c> selPaymentLineItemMap = new Map<Id,Selected_Payment_Plan__c>([Select Id, Name,Sales_Booking__r.Project__c, 
                                                          Customer_Unit__r.Project__c, Payment_Plan__r.Building__r.Completion_Date__c, 
                                                          Payment_Plan__c, Payment_Plan__r.Building__r.Handover_Date__c, 
                                                          Payment_Plan__r.Building__r.Project__r.Anticipated_Completion_Date__c,
                                                          Payment_Plan__r.Building__r.Project__r.Anticipated_Handover_Date__c,
                                                          Payment_Plan__r.Building__r.Estimated_Completion_Date__c, 
                                                          Payment_Plan__r.Building__c, Payment_Plan__r.Building__r.Estimated_Handover_Date__c                              
                                                            from Selected_Payment_Plan__c where Id in: selectedIdSet  and Is_Active__c = true]);
        Map<Id,Payment_Milestones__c> milestoneDetails = new Map<Id,Payment_Milestones__c>([Select Id, Name,Milestone_Event__c, Active__c,Event_Type__c, Months__c, Days__c
                                                                                            from Payment_Milestones__c where Active__c = true and Type__c ='Date Based' 
                                                                                            and (Milestone_Event__c like '%COMPLETION DATE%' or Milestone_Event__c like '%UNIT HANDOVER%')]);
        for(Payment_Line_Item__c pl: recordNewList){
            
            if(milestoneDetails != null && milestoneDetails.containsKey(pl.Milestone__c) && milestoneDetails.get(pl.Milestone__c).Milestone_Event__c.contains('COMPLETION DATE')){
                if(pl.Payment_Date__c == null){
                    if(selPaymentLineItemMap != null && selPaymentLineItemMap.containsKey(pl.Selected_Payment_Plan__c) && selPaymentLineItemMap.get(pl.Selected_Payment_Plan__c).Payment_Plan__r.Building__r.Completion_Date__c != null){
                        pl.Payment_Date__c = selPaymentLineItemMap.get(pl.Selected_Payment_Plan__c).Payment_Plan__r.Building__r.Completion_Date__c;
                    }
                }
                if(pl.Forecast_Payment_Date__c == null){
                    if(selPaymentLineItemMap != null && selPaymentLineItemMap.containsKey(pl.Selected_Payment_Plan__c) && selPaymentLineItemMap.get(pl.Selected_Payment_Plan__c).Payment_Plan__r.Building__r.Estimated_Completion_Date__c != null){
                        pl.Forecast_Payment_Date__c = selPaymentLineItemMap.get(pl.Selected_Payment_Plan__c).Payment_Plan__r.Building__r.Estimated_Completion_Date__c;
                    }else if(selPaymentLineItemMap != null && selPaymentLineItemMap.containsKey(pl.Selected_Payment_Plan__c) && selPaymentLineItemMap.get(pl.Selected_Payment_Plan__c).Payment_Plan__r.Building__r.Project__r.Anticipated_Completion_Date__c != null && milestoneDetails.get(pl.Milestone__c).Event_Type__c != null){
                        Date paydate = selPaymentLineItemMap.get(pl.Selected_Payment_Plan__c).Payment_Plan__r.Building__r.Project__r.Anticipated_Completion_Date__c;
                        If(milestoneDetails.get(pl.Milestone__c).Event_Type__c == 'Months' && milestoneDetails.get(pl.Milestone__c).Months__c != null){
                                pl.Forecast_Payment_Date__c =paydate.addMonths(Integer.valueOf(milestoneDetails.get(pl.Milestone__c).Months__c));
                        }
                        else if(milestoneDetails.get(pl.Milestone__c).Event_Type__c == 'Days' && milestoneDetails.get(pl.Milestone__c).Days__c != null){
                                pl.Forecast_Payment_Date__c =paydate.addDays(Integer.valueOf(milestoneDetails.get(pl.Milestone__c).Months__c));                       
                        } 
                    }
                }
            }else if(milestoneDetails != null && milestoneDetails.containsKey(pl.Milestone__c) && milestoneDetails.get(pl.Milestone__c).Milestone_Event__c.contains('UNIT HANDOVER') && milestoneDetails.get(pl.Milestone__c).Event_Type__c != null){
                if(pl.Payment_Date__c == null){
                    if(selPaymentLineItemMap != null && selPaymentLineItemMap.containsKey(pl.Selected_Payment_Plan__c) && selPaymentLineItemMap.get(pl.Selected_Payment_Plan__c).Payment_Plan__r.Building__r.Handover_Date__c != null){
                        pl.Payment_Date__c = selPaymentLineItemMap.get(pl.Selected_Payment_Plan__c).Payment_Plan__r.Building__r.Handover_Date__c;
                    }
                }
            }
        }
    }*/
    /***********************************************************************************************/
    /*Author : Fathimathul Rushda*/
    /*Date : 24/05/2024*/
    /*Purpose : whenever paymentLineItem InvoiceGenerated is true , update in Aggregated Line Item*/
    /**********************************************************************************************/
    public void updateAggregatedPaymentLineItem(){
        String commId;
        try{
            Set<Id> plIdSet = new Set<Id>();
            List<Payment_Line_Item__c> plItemList = new List<Payment_Line_Item__c>();
            List<Aggregated_Payment_Line_Item__c> aggPaymentLineListtoUpdate = new List<Aggregated_Payment_Line_Item__c>();
            for(Payment_Line_Item__c pl: recordNewList){
                commId = pl.Id;
                if((recordOldMap == null && pl.Invoice_Generated__c == true && pl.Aggregated_Payment_Line_Item__c != null) || (recordOldMap != null && pl.Aggregated_Payment_Line_Item__c != null && pl.Invoice_Generated__c == true && pl.Invoice_Generated__c != recordOldMap.get(pl.Id).Invoice_Generated__c)){
                    plIdSet.add(pl.Id);
                }
            }
            if(plIdSet.size() > 0){
                plItemList = [Select Id, Name,Invoice_Generated__c, Aggregated_Payment_Line_Item__c, Aggregated_Payment_Line_Item__r.Invoice_Generated__c  from Payment_Line_Item__c where Id in: plIdSet];
                for(Payment_Line_Item__c pl : plItemList){
                    commId = pl.Id;
                    if(pl.Aggregated_Payment_Line_Item__c != null && pl.Aggregated_Payment_Line_Item__r.Invoice_Generated__c == false){
                        Aggregated_Payment_Line_Item__c agP = new Aggregated_Payment_Line_Item__c(Id = pl.Aggregated_Payment_Line_Item__c, Invoice_Generated__c = true);
                        aggPaymentLineListtoUpdate.add(agp);
                    }
                }
                if(aggPaymentLineListtoUpdate.size() > 0){
                    update aggPaymentLineListtoUpdate;
                }
            }  
        }catch(exception ex){
            Logger.exceptionSetup(ex, commId,'updating aggregated payment line item failed', 'PaymentLineItemTriggerHandler','updateAggregatedPaymentLineItem');
        }
        
    }
    
    //Added by Rushda - common method to create proforma/Actual invoices for installments
    public static Set<Id> createPorformaInvoiceForPaymentTerms(List<Payment_Line_Item__c> paymentTermList, Boolean isActual, Map<Id, Decimal> paymentTermIdTotalDueAmountMap, Boolean fromSbUpdate){
        String commId;
        Set<Id> successPaymentTermIds = new Set<Id>();
        Set<Id> failedPaymentTermsIdSet = new Set<Id>();
        try{
            //Date InvDay = System.today().addDays(30);
            Set<Id> salesBookingIds = new Set<Id>();
            Map<String, Transaction_Type__c> projectIdAndUsageTypeToTransactionTypeMapForInstallment = new Map<String,Transaction_Type__c>();
            Map<Id,Payment_Line_Item__c> paymentTermRecordsMap = new Map<Id,Payment_Line_Item__c>(paymentTermList);
            
            List<Invoice__c> invListToInsert = new List<Invoice__c>();
            List<Invoice_Item__c> InvoiceItemListToInsert = new List<Invoice_Item__c>();
            List<Payment_Line_Item__c> plRecordsToUpdate = new List<Payment_Line_Item__c>();
            for(Payment_Line_Item__c pl : paymentTermList){
                commId = pl.Id;
                if(pl.Selected_Payment_Plan__r.Sales_Booking__c != null)
                	salesBookingIds.add(pl.Selected_Payment_Plan__r.Sales_Booking__c);
                else if(pl.Selected_Payment_Plan__r.Customer_Unit__c != null)
                    salesBookingIds.add(pl.Selected_Payment_Plan__r.Customer_Unit__r.Sales_Booking__c);
                    
            }
            
            List<Transaction_Type__c> transactionTypeList = [SELECT Id, Name, Project__c, Usage_Type__c, VAT_Code__c, VAT_Rate__c, Billing_Line__c, Memo_Line_Name__c FROM Transaction_Type__c];
            for(Transaction_Type__c transactionTypeRec : transactionTypeList){
                commId = transactionTypeRec.Id;
                if(String.isNotBlank(transactionTypeRec.Billing_Line__c) && transactionTypeRec.Billing_Line__c.equalsIgnoreCase('Installment')){
                    projectIdAndUsageTypeToTransactionTypeMapForInstallment.put(transactionTypeRec.Project__c+transactionTypeRec.Usage_Type__c, transactionTypeRec);
                }   
            }
            
            Map<Id,Customer_Unit__c> customerUnitMap = new Map<Id,Customer_Unit__c>([SELECT Id, Sales_Booking__c, Project__c, Project__r.Project_Currency__c, 
                                                                                        Inventory__c, Inventory__r.Usage_Type__c, Token_Amount_Number__c, 
                                                                                        Token_Amount_Paid_Number__c, Discount_Amount_Number__c, Unit_Price_Number__c,
                                                                                        Registration_Fees_Number__c
                                                                                    FROM Customer_Unit__c
                                                                                    WHERE Sales_Booking__c IN :salesBookingIds]);
            
            for(Payment_Line_Item__c pli : paymentTermList) {
               commId = pli.Id;
                String usageType = (customerUnitMap.get(pli.Selected_Payment_Plan__r.Customer_Unit__c).Inventory__c != null && customerUnitMap.get(pli.Selected_Payment_Plan__r.Customer_Unit__c).Inventory__r.Usage_Type__c != null) ? customerUnitMap.get(pli.Selected_Payment_Plan__r.Customer_Unit__c).Inventory__r.Usage_Type__c : '';
                String key = customerUnitMap.get(pli.Selected_Payment_Plan__r.Customer_Unit__c).Project__c + usageType;
                Invoice__c invoiceRec = new Invoice__c();
                invoiceRec.Invoice_Type__c = 'Invoice';
                invoiceRec.Sales_Booking__c = (pli.Selected_Payment_Plan__r.Sales_Booking__c != null) ? pli.Selected_Payment_Plan__r.Sales_Booking__c : pli.Selected_Payment_Plan__r.Customer_Unit__r.Sales_Booking__c;
                invoiceRec.Currency__c = (pli.Selected_Payment_Plan__r.Sales_Booking__c != null && pli.Selected_Payment_Plan__r.Sales_Booking__r.Project__c != null) ? pli.Selected_Payment_Plan__r.Sales_Booking__r.Project__r.Project_Currency__c : pli.Selected_Payment_Plan__r.Customer_Unit__r.Sales_Booking__r.Project__r.Project_Currency__c;
                invoiceRec.Installment_No__c = pli.Installment__c;
                invoiceRec.Invoice_Description__c ='Installment';
                invoiceRec.Customer_Unit__c = pli.Selected_Payment_Plan__r.Customer_Unit__c;
                invoiceRec.Payment_Term__c = pli.Id;
                invoiceRec.Invoice_Due_Date__c = pli.Payment_Date__c;
                invoiceRec.Invoice_Category__c = (isActual == false) ? 'Proforma' : 'Actual';
                invoiceRec.Validated__c =(isActual == true && fromSbUpdate == false) ? true : false;
                invoiceRec.Payment_Term_List__c = (isActual == true) ? 'Immediate' : '30 NET';
                //invoiceRec.Billing_Date__c = (isActual == true) ? System.today() : pli.Payment_Date__c;
                invoiceRec.Billing_Date__c = (isActual == true) ? System.today() : (pli.Payment_Date__c<System.today()?System.today():pli.Payment_Date__c);
                    //invoiceRec.GL_Date__c = (isActual == true) ? System.today() : pli.Payment_Date__c;
                    invoiceRec.GL_Date__c = (isActual == true) ? System.today() : (pli.Payment_Date__c<System.today()?System.today():pli.Payment_Date__c);
                        invoiceRec.Auto_created_by_Batch__c = (fromSbUpdate == false) ? true : false;
                
                if(projectIdAndUsageTypeToTransactionTypeMapForInstallment != NULL && projectIdAndUsageTypeToTransactionTypeMapForInstallment.get(key) != NULL){
                    invoiceRec.Transaction_Type_Id__c = projectIdAndUsageTypeToTransactionTypeMapForInstallment.get(key).Id;
                }
                invListToInsert.add(invoiceRec);   
            }
            
            if(invListToInsert.size() > 0){
                Map<Id, List<Database.Error>> errors = new Map<Id, List<Database.Error>>();
                List<Database.SaveResult> srs  = database.insert(invListToInsert, false);
                for(Integer i = 0; i < srs.size(); i++){
                    if(!srs[i].isSuccess()){
                        errors.put(invListToInsert[i].Payment_Term__c , srs[i].getErrors());
                        failedPaymentTermsIdSet.add(invListToInsert[i].Payment_Term__c);
                    }  
                }
                if(!errors.isEmpty() || Test.isRunningTest())	Logger.exceptionMultipleRecords(errors, 'creating porfoma Invoices for payment term Failed', 'PaymentLineItemTriggerHandler', 'createPorformaInvoiceForPaymentTerms()');  
            }
            
            for(Invoice__c inv : invListToInsert){
                if(!(failedPaymentTermsIdSet.contains(inv.Payment_Term__c))){
                    String usageType = (customerUnitMap.get(inv.Customer_Unit__c).Inventory__c != null && customerUnitMap.get(inv.Customer_Unit__c).Inventory__r.Usage_Type__c != null) ? customerUnitMap.get(inv.Customer_Unit__c).Inventory__r.Usage_Type__c : '';
                    String key = customerUnitMap.get(inv.Customer_Unit__c).Project__c + usageType;
                    System.debug('key ::::: '+ key);
                    Invoice_Item__c invoiceItemRec = new Invoice_Item__c();
                    invoiceItemRec.Invoice__c = inv.Id;
                    if(projectIdAndUsageTypeToTransactionTypeMapForInstallment != NULL && projectIdAndUsageTypeToTransactionTypeMapForInstallment.get(key) != NULL){
                        invoiceItemRec.VAT__c = projectIdAndUsageTypeToTransactionTypeMapForInstallment.get(key).VAT_Rate__c;
                    }
                    Decimal vat = paymentTermRecordsMap.get(inv.Payment_Term__c).VAT__c != null ? paymentTermRecordsMap.get(inv.Payment_Term__c).VAT__c : 0.0;
                    Decimal ffdueAmount = (paymentTermIdTotalDueAmountMap.containsKey(inv.Payment_Term__c) && paymentTermIdTotalDueAmountMap.get(inv.Payment_Term__c) > 0 && paymentTermIdTotalDueAmountMap.get(inv.Payment_Term__c) < paymentTermRecordsMap.get(inv.Payment_Term__c).Final_Amount__c)  ? (paymentTermRecordsMap.get(inv.Payment_Term__c).Final_Amount__c) - (paymentTermIdTotalDueAmountMap.get(inv.Payment_Term__c)) : paymentTermRecordsMap.get(inv.Payment_Term__c).Balance_to_Pay__c;
                    //mo change for VAT amount calculation
                    //Decimal dueAmount = (100 * ffdueAmount) / (100 + vat);
                    Decimal dueAmount = paymentTermRecordsMap.get(inv.Payment_Term__c).Due_Amount_Number__c != null ? paymentTermRecordsMap.get(inv.Payment_Term__c).Due_Amount_Number__c : 0.0;
                    invoiceItemRec.VAT__c = paymentTermRecordsMap.get(inv.Payment_Term__c).VAT_Rate__c != null ? paymentTermRecordsMap.get(inv.Payment_Term__c).VAT_Rate__c : 0.0;
                    //mo change end
                    invoiceItemRec.Due_Amount_Number__c = (inv.Currency__c == 'OMR') ? dueAmount.setScale(3, RoundingMode.HALF_UP) : dueAmount.setScale(2, RoundingMode.HALF_UP);
                    //invoiceItemRec.Paid_Amount__c = paymentTermRecordsMap.get(inv.Payment_Term__c).Paid_Amount_Number__c;
                    invoiceItemRec.Description__c = paymentTermRecordsMap.get(inv.Payment_Term__c).Payment_Milestone_Name__c;
                    invoiceItemRec.Item_Type__c = 'Payment plan Invoices';
                    invoiceItemRec.Currency__c = inv.Currency__c;
                    InvoiceItemListToInsert.add(invoiceItemRec);    
                }	
            }
            
            if(InvoiceItemListToInsert.size() > 0){
                Map<Id, List<Database.Error>> errors = new Map<Id, List<Database.Error>>();
                List<Database.SaveResult> srs  = database.insert(InvoiceItemListToInsert, false);
                for(Integer i = 0; i < srs.size(); i++){
                    if(!srs[i].isSuccess()){
                        errors.put(InvoiceItemListToInsert[i].Invoice__c , srs[i].getErrors());
                    }  
                }
                if(!errors.isEmpty() || Test.isRunningTest())	Logger.exceptionMultipleRecords(errors, 'creating porfoma Invoice Line Items for payment term Failed', 'PaymentLineItemTriggerHandler', 'createPorformaInvoiceForPaymentTerms()');
            }
            
             for(Payment_Line_Item__c pl : paymentTermList){
                 if(!(failedPaymentTermsIdSet.contains(pl.Id))){
                    if(isActual == false){
                        pl.isProformaInvoiceGenerated__c = true;
                        plRecordsToUpdate.add(pl);  
                        successPaymentTermIds.add(pl.Id);
                    }else if(isActual == true){
                        pl.Invoice_Generated__c = true;
                        plRecordsToUpdate.add(pl);  
                        successPaymentTermIds.add(pl.Id);
                    }     
                 }else if(failedPaymentTermsIdSet.contains(pl.Id)){
                    if(isActual == false){
                        pl.porformaInvoiceGenerationFailed__c = true;
                        plRecordsToUpdate.add(pl);  
                    }else if(isActual == true){
                        pl.actualInvoiceGenerationFailed__c = true;
                        plRecordsToUpdate.add(pl);  
                    }   
                 }
            }
            System.debug('plRecordsToUpdate ==>' + JSON.serialize(plRecordsToUpdate));
            if(plRecordsToUpdate.size() > 0){
                Map<Id, List<Database.Error>> errors = new Map<Id, List<Database.Error>>();
                List<Database.SaveResult> srs  = database.update(plRecordsToUpdate, false);
                for(Integer i = 0; i < srs.size(); i++){
                    if(!srs[i].isSuccess()){
                        errors.put(plRecordsToUpdate[i].Id , srs[i].getErrors());
                    }  
                }
                if(!errors.isEmpty() || Test.isRunningTest())	Logger.exceptionMultipleRecords(errors, 'Updating Invoice generated Payment Terms to true failed', 'PaymentLineItemTriggerHandler', 'createPorformaInvoiceForPaymentTerms');
            }
            
        }catch(exception e){
            Logger.exceptionSetup(e, commId,'Some exception occured in PaymentLineItemTriggerHandler.createPorformaInvoiceForPaymentTerms', 'PaymentLineItemTriggerHandler','createPorformaInvoiceForPaymentTerms');
        }
        return successPaymentTermIds;
    }
    
    //Added by Rushda - common method to convert Invoices to actual category.
    public static Set<Id> updatePorformaToActualCategory(Set<Id> InvoiceIds){
        Set<Id> successInvIds = new Set<Id>();
        List<Invoice__c> invListToUpdate = new List<Invoice__c>();
        List<Payment_Line_Item__c> ptListToUpdate = new List<Payment_Line_Item__c>();
        Date dueDate = System.today();
        List<Invoice__c> invList = [Select Id, Name, Invoice_Category__c,Validated__c, Payment_Term__r.Invoice_Generated__c, Payment_Term__r.Payment_Date__c 
                                         from Invoice__c where Id in:InvoiceIds];
        System.debug('invList ==>'+ JSON.serialize(invList));
        if(invList.size() > 0){
            for(Invoice__c inv : invList){
                inv.Invoice_Category__c = 'Actual';
                inv.Validated__c = true;
                Payment_Line_Item__c pt = new Payment_Line_Item__c (Id = inv.Payment_Term__c, Invoice_Generated__c=true);
                ptListToUpdate.add(pt);
                invListToUpdate.add(inv);
            }

            System.debug('ptListToUpdate ==>'+ JSON.serialize(ptListToUpdate));
            System.debug('invListToUpdate ==>'+ JSON.serialize(invListToUpdate));
            
            if(invListToUpdate.size() > 0) {
                Map<Id, List<Database.Error>> errors = new Map<Id, List<Database.Error>>();
                List<Database.SaveResult> srs  = database.update(invListToUpdate, false);

                List<Id> successIds = new List<Id>();
                
                for (Integer i = 0; i < srs.size(); i++) {
                    Database.SaveResult sr = srs[i];
                    if (sr.isSuccess()) {
                        successIds.add(sr.getId());
                    } else {
                        Id errorRecordId = (Id)invListToUpdate[i].Id;
                        errors.put(errorRecordId, sr.getErrors());
                    }
                }
                System.debug('successIds ==>'+ JSON.serialize(successIds));
                System.debug('errors ==>'+ JSON.serialize(errors));
                if(!errors.isEmpty() || Test.isRunningTest())	Logger.exceptionMultipleRecords(errors, 'Updating Invoice generated on Payment Date to Actual failed', 'PaymentLineItemTriggerHandler', 'createPorformaInvoiceForPaymentTerms()');


                if(!successIds.isEmpty()) {
                    //OracleCalloutController.GLInvoiceCalloutSync(successIds);
                    System.enqueueJob(new OracleCalloutControllerQueueable(successIds, 'InvoicePushCallout', ''));
                }

                // System.debug('srs ==>'+ JSON.serialize(srs));
                // for(Integer i = 0; i < srs.size(); i++){
                //     if(!srs[i].isSuccess()){
                //         errors.put(invListToUpdate[i].Id , srs[i].getErrors());
                //         System.debug('errors ==>'+ JSON.serialize(errors));
                //     }else{
                //         successInvIds.add(invListToUpdate[i].Id);
                //         System.debug('successInvIds ==>'+ JSON.serialize(successInvIds));
                //     }  
                // }
                
            }

            

            if(ptListToUpdate.size() > 0){
                update ptListToUpdate;
            }

        }
        return successInvIds;
    }
    public void updatePremiumFinishAmountOnCustomerUnit() {
        Set<Id> cuIds = new Set<Id>();
        List<Payment_Line_Item__c> items = (isDelete) ? recordOldList : recordNewList;
        
        Set<Id> sppIds = new Set<Id>();
        for (Payment_Line_Item__c pli : items) {
            if (pli.Selected_Payment_Plan__c == null) continue;
            
            if (!isDelete && recordOldMap != null && recordOldMap.containsKey(pli.Id)) {
                Payment_Line_Item__c oldPli = recordOldMap.get(pli.Id);
                
                if (pli.Total_Amount_Incl_VAT__c == oldPli.Total_Amount_Incl_VAT__c 
                    && pli.Selected_Payment_Plan__c == oldPli.Selected_Payment_Plan__c) {
                    continue; 
            }
                
                if (pli.Selected_Payment_Plan__c != oldPli.Selected_Payment_Plan__c && oldPli.Selected_Payment_Plan__c != null) {
                    sppIds.add(oldPli.Selected_Payment_Plan__c);
                }
            }
            
            sppIds.add(pli.Selected_Payment_Plan__c);
        }
        
        if (sppIds.isEmpty()) return;
        
        for (Selected_Payment_Plan__c spp : [SELECT Customer_Unit__c FROM Selected_Payment_Plan__c  WHERE Id IN :sppIds AND Customer_Unit__c != null]) {
            cuIds.add(spp.Customer_Unit__c);
        }
        
        if (cuIds.isEmpty()) return;
        
        // Query to calculate the Premium Finish amounts based on invoices
        List<Customer_Unit__c> cuData = [
            SELECT Id, Premium_Finish_Amount__c,
                (SELECT Id, Due_Amount_Inclusive_VAT__c 
                 FROM Invoices__r 
                 WHERE Invoice_Category__c = 'Actual' 
                 AND Cancelled__c = false 
                 AND Invoice_Due_Date__c <= TODAY 
                 AND (Transaction_Type__r.Oracle_Transaction_Type_Name__c = 'Furniture Pack Invoice' 
                      OR Invoice_Description__c LIKE '%Premium Finish%' 
                      OR Invoice_Description__c LIKE '%Premium Furniture Pack%'))
            FROM Customer_Unit__c 
            WHERE Id IN :cuIds
        ];
        
        Map<Id, Decimal> invoiceTotalMap = new Map<Id, Decimal>();
        for (Customer_Unit__c cu : cuData) {
            Decimal total = 0;
            for (Invoice__c inv : cu.Invoices__r) {
                total += (inv.Due_Amount_Inclusive_VAT__c != null ? inv.Due_Amount_Inclusive_VAT__c : 0);
            }
            invoiceTotalMap.put(cu.Id, total);
        }
        
        // Query to calculate Premium Finish amounts based on active Furniture Package payment plans
        Map<Id, Decimal> pliTotalMap = new Map<Id, Decimal>();
        for (Payment_Line_Item__c pli : [
            SELECT Selected_Payment_Plan__r.Customer_Unit__c, Total_Amount_Incl_VAT__c
            FROM Payment_Line_Item__c
            WHERE Selected_Payment_Plan__r.Customer_Unit__c IN :cuIds
            AND Selected_Payment_Plan__r.Is_Active__c = true
            AND Selected_Payment_Plan__r.Is_Furniture_Package__c = true
        ]) {
            Id cuId = pli.Selected_Payment_Plan__r.Customer_Unit__c;
            Decimal amt = pli.Total_Amount_Incl_VAT__c != null ? pli.Total_Amount_Incl_VAT__c : 0;
            Decimal current = pliTotalMap.containsKey(cuId) ? pliTotalMap.get(cuId) : 0;
            pliTotalMap.put(cuId, current + amt);
        }
        
        List<Customer_Unit__c> toUpdate = new List<Customer_Unit__c>();
        for (Customer_Unit__c cu : cuData) {
            Decimal invoiceTotal = invoiceTotalMap.containsKey(cu.Id) ? invoiceTotalMap.get(cu.Id) : 0;
            Decimal pliTotal = pliTotalMap.containsKey(cu.Id) ? pliTotalMap.get(cu.Id) : 0;
            
            // Payment Plan total overrides invoice total if greater than 0
            Decimal finalPremiumFinish = pliTotal > 0 ? pliTotal : invoiceTotal;
            
            if (cu.Premium_Finish_Amount__c != finalPremiumFinish) {
                toUpdate.add(new Customer_Unit__c(
                    Id = cu.Id,
                    Premium_Finish_Amount__c = finalPremiumFinish
                ));
            }
        }
        
        if (!toUpdate.isEmpty()) {
            update toUpdate;
        }
    }
}