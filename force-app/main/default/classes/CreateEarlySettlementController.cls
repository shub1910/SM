public with sharing class CreateEarlySettlementController {

    public class InitValues{
        @auraEnabled
        public String status;
        @auraEnabled
        public String message;
        @auraEnabled
        public Case caseInfo;
        @auraEnabled
        public Id bookingId;
        @auraEnabled
        public Id handoverQueueId;
        @auraEnabled
        public List<Payment_Line_Item__c> paymentTerms;
        @auraEnabled
        public List<Map<String, Object>> paymentTermMaps;
        @auraEnabled
        public List<Map<String, Object>> editablePaymentTermMaps;
        @auraEnabled
        public Decimal totalAmount;
        @auraEnabled
        public List<PaymentPlanModificationsController.scheduledPPForSelectedPaymentPlanWrapper> wrapperRevisedList;
        @auraEnabled
        public List<PaymentPlanModificationsController.scheduledPPForSelectedPaymentPlanWrapper> wrapperOriginalList;
        @auraEnabled
        public List<createSRForAOPTController.selectedPaymentPlanAndItsInstallments> selectedPaymentPlanAndItsRevisedInstallments;
    }
    
    @AuraEnabled
    public static InitValues getInitValues(Id caseId){
        InitValues result = new InitValues();
        result.status = 'failure';
        if(String.isBlank(caseId)){
            result.message = 'Invalid or blank caseId {'+caseId+'}';
            return result;
        }
        List<Group> groups = [select Id,Name,DeveloperName from Group where DeveloperName  = 'Handover_Queue' and Type = 'Queue' LIMIT 1];
        if(groups != null && !groups.isEmpty()){
            result.handoverQueueId = groups[0].Id;
        }
        Case caseObj = [SELECT Id, Existing_Customer_Unit__c, Existing_Customer_Unit__r.Sales_Booking__c FROM Case WHERE Id =: caseId LIMIT 1];
        Id customerUnitId = caseObj.Existing_Customer_Unit__c;
        result.bookingId = caseObj.Existing_Customer_Unit__r.Sales_Booking__c;

        List<Payment_Line_Item__c> paymentTerms = [SELECT Id, Aggregated_Payment_Line_Item__c, Due_Amount__c, Due_Type__c, Installment__c, Invoice_Generated__c, Milestone__c, Payment_Date__c, Payment_Milestone_Arabic__c, Percent__c, Selected_Payment_Plan__c, Total_Amount_Incl_VAT__c, Name, Payment_Milestone_Name__c, Milestone__r.Days__c, Selected_Payment_Plan__r.Total_Amount_Inc_VAT__c, Selected_Payment_Plan__r.Customer_Unit__c FROM Payment_Line_Item__c  WHERE Selected_Payment_Plan__r.Customer_Unit__c =: customerUnitId AND Selected_Payment_Plan__r.Is_Active__c = true Order By Payment_Date__c];

        List<Map<String, Object>> allpaymentTermMaps = new List<Map<String, Object>>();
        List<Map<String, Object>> editablePaymentTermMaps = new List<Map<String, Object>>();


        List<PaymentPlanModificationsController.scheduledPPForSelectedPaymentPlanWrapper> wrapperRevisedList = getPaymentLineItemsForSelectedPaymentPlans(paymentTerms);
        List<PaymentPlanModificationsController.scheduledPPForSelectedPaymentPlanWrapper> wrapperOriginalList = getPaymentLineItemsForSelectedPaymentPlans(paymentTerms);
        List<createSRForAOPTController.selectedPaymentPlanAndItsInstallments> selectedPaymentPlanAndItsRevisedInstallments = new List<createSRForAOPTController.selectedPaymentPlanAndItsInstallments>();

        Map<Id, List<Payment_Line_Item__c>> ppToPts = new Map<Id, List<Payment_Line_Item__c>>();
        for(Payment_Line_Item__c itr : paymentTerms){
            if(ppToPts.containsKey(itr.Selected_Payment_Plan__c))
                ppToPts.get(itr.Selected_Payment_Plan__c).add(itr);
            else
                ppToPts.put(itr.Selected_Payment_Plan__c, new List<Payment_Line_Item__c>{itr});
        }

        for(Id ppId : ppToPts.keySet()){
            List<Payment_Line_Item__c> pts = ppToPts.get(ppId);
            createSRForAOPTController.selectedPaymentPlanAndItsInstallments wrapper2 = new createSRForAOPTController.selectedPaymentPlanAndItsInstallments();
            wrapper2.selectedPaymentPlanId = ppId;
            wrapper2.customerUnitId = pts[0].Selected_Payment_Plan__r.Customer_Unit__c;
            wrapper2.scheduledPPLineItems = getPaymentLineItemsForSelectedPaymentPlans(paymentTerms);
            selectedPaymentPlanAndItsRevisedInstallments.add(wrapper2);
        }


        for (Payment_Line_Item__c  itr : paymentTerms) {
            Map<String, Object> paymentTermMap = new Map<String, Object>{
                'id' => itr.Id,
                'name' => itr.Payment_Milestone_Name__c,
                'percent' => (itr.Percent__c != null ? (itr.Percent__c/100) : 0),
                'percentage' => itr.Percent__c,
                'amount' => itr.Total_Amount_Incl_VAT__c,
                'invoicegenerated' => itr.Invoice_Generated__c,
                'paymentdate' => itr.Payment_Date__c
            };

            allpaymentTermMaps.add(paymentTermMap);
            if(itr.Invoice_Generated__c)    paymentTermMap.put('iseditable', false);
            else    paymentTermMap.put('iseditable', true);
            editablePaymentTermMaps.add(paymentTermMap);
            result.totalAmount = itr.Selected_Payment_Plan__r.Total_Amount_Inc_VAT__c;
        }

        result.status = 'success';
        result.caseInfo = caseObj;
        result.paymentTerms = paymentTerms;
        // result.paymentTermMaps = allpaymentTermMaps;
        // result.editablePaymentTermMaps = editablePaymentTermMaps;
        result.wrapperRevisedList = wrapperRevisedList;
        result.wrapperOriginalList = wrapperOriginalList;
        result.selectedPaymentPlanAndItsRevisedInstallments = selectedPaymentPlanAndItsRevisedInstallments;
        
        return result;
    }

    public static List<PaymentPlanModificationsController.scheduledPPForSelectedPaymentPlanWrapper> getPaymentLineItemsForSelectedPaymentPlans(List<Payment_Line_Item__c> paymentTerms){
        List<PaymentPlanModificationsController.scheduledPPForSelectedPaymentPlanWrapper> listOfScheduledPPWrapper = new List<PaymentPlanModificationsController.scheduledPPForSelectedPaymentPlanWrapper>();
        List<PaymentPlanModificationsController.dropdownOptionsWrapper> listOfDueTypesWrapper = new List<PaymentPlanModificationsController.dropdownOptionsWrapper>();
        Integer indexVal = 0;
        Schema.SObjectType paymentScheduledType = Schema.getGlobalDescribe().get('Payment_Schedule__c');
        for(String picVal : CommonUtility.getPicklistLabelsAndValues(paymentScheduledType , 'Due_Type__c').keySet()){
            PaymentPlanModificationsController.dropdownOptionsWrapper dueTypeWrapper = new PaymentPlanModificationsController.dropdownOptionsWrapper();
            dueTypeWrapper.label = picVal;
            dueTypeWrapper.value = picVal;
            listOfDueTypesWrapper.add(dueTypeWrapper);
        }
        Map<String, List<PaymentPlanModificationsController.dropdownOptionsWrapper>> DueTypeToMilestones = new Map<String, List<PaymentPlanModificationsController.dropdownOptionsWrapper>>();
        DueTypeToMilestones.put('Date Based', PaymentPlanModificationsController.getCriteriaBasedMilestones('Date Based'));
        // DueTypeToMilestones.put('Construction Based', PaymentPlanModificationsController.getCriteriaBasedMilestones('Construction Based'));

        for(Payment_Line_Item__c schedulePP : paymentTerms){
            PaymentPlanModificationsController.scheduledPPForSelectedPaymentPlanWrapper scheduledPPWrapper = new PaymentPlanModificationsController.scheduledPPForSelectedPaymentPlanWrapper();
            scheduledPPWrapper.paymentPlanLineItemId = schedulePP.Id;
            scheduledPPWrapper.aggregatedPaymentLineItemId=schedulePP.Selected_Payment_Plan__c;
            scheduledPPWrapper.index = indexVal += 1;
            scheduledPPWrapper.SPDate = schedulePP.Payment_Date__c;
            scheduledPPWrapper.SPName = schedulePP.Installment__c;
            scheduledPPWrapper.SPPercent = schedulePP.Percent__c;
            scheduledPPWrapper.SPPayment_Milestone = schedulePP.Milestone__c;
            scheduledPPWrapper.milestoneDays = schedulePP.Milestone__r.Days__c;
            scheduledPPWrapper.DueType = (schedulePP.Due_Type__c != '' && schedulePP.Due_Type__c != null) ? schedulePP.Due_Type__c : 'Date Based';
            scheduledPPWrapper.isDisabled = true;
            scheduledPPWrapper.MilestoneArabicName = schedulePP.Payment_Milestone_Arabic__c;
            List<PaymentPlanModificationsController.dropdownOptionsWrapper> milestoneOptions;
            String dueTypetmp = String.isNotBlank(schedulePP.Due_Type__c) ? schedulePP.Due_Type__c : 'Date Based';
            if(!DueTypeToMilestones.containsKey(dueTypetmp)){
                DueTypeToMilestones.put(schedulePP.Due_Type__c, PaymentPlanModificationsController.getCriteriaBasedMilestones(schedulePP.Due_Type__c));
            }
            milestoneOptions = DueTypeToMilestones.get(dueTypetmp);
            scheduledPPWrapper.listOfMileStones = milestoneOptions;
            scheduledPPWrapper.listOfDueTypes = listOfDueTypesWrapper;
            scheduledPPWrapper.isInvoiceGenerated = schedulePP.Invoice_Generated__c;
            listOfScheduledPPWrapper.add(scheduledPPWrapper);
        }
        return (listOfScheduledPPWrapper.size() > 0) ? listOfScheduledPPWrapper : null;
    }

    public class CompactPaymentTermWrapper{
        public String DueType;
        public Boolean isInvoiceGenerated;
        public Boolean isDisabled;
        public Integer milestoneDays;
        public Date SPDate;
        public String SPName;
        public Decimal SPPercent;
        public Id SPPId;
        public Id SPPayment_Milestone;
    }

    
    public static Payment_Line_Item__c generatePLIRecords(CompactPaymentTermWrapper compactdata, Id caseId, Id bookingId){
        Payment_Line_Item__c record = new Payment_Line_Item__c();
        record.Selected_Payment_Plan__c = compactdata.SPPId;
        // record.Case__c = caseId;
        // record.Is_Active__c = true;
        // record.Sales_Booking__c = bookingId;
        record.Due_Type__c = compactdata.DueType;
        // record.Due_Amount__c = ;
        record.Installment__c = compactdata.SPName;
        record.Invoice_Generated__c =  false;
        record.Invoice_Generated__c = compactdata.isInvoiceGenerated;
        // record.Invoice_Generated__c = compactdata.isInvoiceGenerated;
        record.Payment_Date__c = compactdata.SPDate;
        record.Milestone__c = compactdata.SPPayment_Milestone;
        record.Percent__c = compactdata.SPPercent;
        System.debug('record: '+JSON.serialize(record));
        return record;
    }
    public static Aggregated_Payment_Line_Item__c generateAggregatedPLIRecords(CompactPaymentTermWrapper compactdata, Id caseId, Id bookingId){
        Aggregated_Payment_Line_Item__c record = new Aggregated_Payment_Line_Item__c();
        record.Case__c = caseId;
        record.Is_Active__c = true;
        record.Sales_Booking__c = bookingId;
        record.Due_Type__c = compactdata.DueType;
        // record.Due_Amount__c = ;
        record.Installment__c = compactdata.SPName;
        record.Invoice_Generated__c = compactdata.isInvoiceGenerated;
        record.Invoice_Generated__c = compactdata.isInvoiceGenerated != null ? compactdata.isInvoiceGenerated : false;
        record.Payment_Date__c = compactdata.SPDate;
        record.Payment_Milestone__c = compactdata.SPPayment_Milestone;
        record.Percent__c = compactdata.SPPercent;

        return record;
    }

    @AuraEnabled
    public static Map<String, Object> createAggregatedPaymentItems(String paymentTermsStr, Id caseId, Id bookingId){
        Map<String, Object> result = new Map<String, Object>();
        try {
            List<CompactPaymentTermWrapper> paymentTerms = (List<CompactPaymentTermWrapper>)JSON.deserialize(paymentTermsStr, List<CompactPaymentTermWrapper>.class);
            
            List<Aggregated_Payment_Line_Item__c> paymentTermstoInsert = new List<Aggregated_Payment_Line_Item__c>();
            List<String> allcustomfieldsSPP = CaseTriggerHelper.getCustomFields('Selected_Payment_Plan__c');
            System.debug('allcustomfieldsSPP: '+JSON.serializePretty(allcustomfieldsSPP));
            Set<Id> sppIds = new Set<Id>();

            for(CompactPaymentTermWrapper itr : paymentTerms){
                if(itr.SPPId != null)   sppIds.add(itr.SPPId);
            }
            String query = ''+
            'SELECT '+
            ' Id, Customer_Unit__r.Inventory__c, Customer_Unit__r.Inventory__r.Unit_Price_Number__c, '+String.join(allcustomfieldsSPP, ', ')+' '+
            'FROM Selected_Payment_Plan__c '+
            'WHERE Id IN (\''+String.join(sppIds, '\',\'')+'\')';
            List<Selected_Payment_Plan__c> sppRecs = Database.query(query);
            List<Selected_Payment_Plan__c> sppRecstoInsert = new List<Selected_Payment_Plan__c>();
            List<Selected_Payment_Plan__c> sppRecstoUpdate = new List<Selected_Payment_Plan__c>();
            Id defSelectedPPlanId;
            Map<Id, Decimal> sppunitPrice = new Map<Id, Decimal>();
            Set<Id> uniqueCustomerUnitIds = new Set<Id>();
            for (Selected_Payment_Plan__c itr : sppRecs) {
                sppRecstoUpdate.add(new Selected_Payment_Plan__c(Id = itr.Id, Is_Active__c = false));
                if(itr.Customer_Unit__c != null)    uniqueCustomerUnitIds.add(itr.Customer_Unit__c);
                Selected_Payment_Plan__c sppRectoInsert = new Selected_Payment_Plan__c();
                for(String fieldItr : allcustomfieldsSPP){
                    sppRectoInsert.put(fieldItr, itr.get(fieldItr));
                }
                sppRectoInsert.Is_Active__c = false;
                sppRectoInsert.Version__c = sppRectoInsert.Version__c != null ? sppRectoInsert.Version__c + 1 : 0;
                sppRecstoInsert.add(sppRectoInsert);
                defSelectedPPlanId = itr.Id;
                sppunitPrice.put(itr.Id, (itr.Customer_Unit__c != null && itr.Customer_Unit__r.Inventory__c != null && itr.Customer_Unit__r.Inventory__r.Unit_Price_Number__c != null ? itr.Customer_Unit__r.Inventory__r.Unit_Price_Number__c : 0));
            }

            System.debug('sppunitPrice: '+sppunitPrice);
            insert sppRecstoInsert;
            // update sppRecstoUpdate;
            List<Case_Unit__c> caseunitstoinsert = new List<Case_Unit__c>();
            for (Id itr : uniqueCustomerUnitIds) {
                caseunitstoinsert.add(new Case_Unit__c(Customer_Unit__c = itr, Case__c = caseId));
            }

            insert caseunitstoinsert;
            List<Group> groups = [select Id,Name,DeveloperName from Group where DeveloperName  = 'Handover_Queue' and Type = 'Queue' LIMIT 1];
            Id handovergroupId;
            if(groups != null && !groups.isEmpty()){
                handovergroupId = groups[0].Id;
            }

            Task newTask = new Task();
            newTask.ActivityDate = System.today().addDays(1);
            newTask.Assigned_Department__c = 'Handover';
            if(handovergroupId != null) newTask.OwnerId = handovergroupId;
            newTask.Status = 'Open';
            newTask.Subject = 'Call Customer for Handover';
            newTask.Task_Type__c = 'Handover';
            newTask.WhatId = caseId;

            insert newTask;

            Map<Id, Id> oldspptonewspp = new Map<Id, Id>();

            for(Integer i = 0; i < sppRecstoInsert.size() ; i++){
                oldspptonewspp.put(sppRecstoUpdate[i].Id, sppRecstoInsert[i].Id);
            }
            
            List<Payment_Line_Item__c> plis = new List<Payment_Line_Item__c>();
            for(CompactPaymentTermWrapper itr : paymentTerms){
                Payment_Line_Item__c pli = generatePLIRecords(itr, caseId, bookingId);
                System.debug('pli.Percent__c: '+pli.Percent__c);
                System.debug('pli.Selected_Payment_Plan__c: '+pli.Selected_Payment_Plan__c);
                pli.Due_Amount__c = (pli.Percent__c * sppunitPrice.get(pli.Selected_Payment_Plan__c != null ? pli.Selected_Payment_Plan__c : defSelectedPPlanId))/100;
                pli.Selected_Payment_Plan__c = oldspptonewspp.get(pli.Selected_Payment_Plan__c != null ? pli.Selected_Payment_Plan__c : defSelectedPPlanId);
               // pli.Due_Amount__c = (pli.Percent__c * sppunitPrice.get(pli.Selected_Payment_Plan__c))/100;
               // pli.Selected_Payment_Plan__c = oldspptonewspp.get(pli.Selected_Payment_Plan__c);
                plis.add(pli);
                // paymentTermstoInsert.add(generateAggregatedPLIRecords(itr, caseId, bookingId));
            }
            /* if(paymentTermstoInsert != null && !paymentTermstoInsert.isEmpty())
                insert paymentTermstoInsert; */
            if(plis != null && !plis.isEmpty())
                insert plis;

            createSRForAOPTController.activateLatestPaymentPlanVersion(new List<Id>{caseId});
            result.put('status', 'success');
        } catch (Exception e) {
            result.put('status', 'error');
            result.put('payload', e.getMessage());
        }

        return result;
    }

    public class paymentTerm{
        public Id oldid;
        public Id paymentPlanId;
        public Date paymentDate;
        public Decimal amount;
        public Decimal percentage;
    }
}