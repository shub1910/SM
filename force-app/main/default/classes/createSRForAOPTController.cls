public without sharing class createSRForAOPTController {
    public createSRForAOPTController() {

    }
    @AuraEnabled(cacheable = true)
    public static List<options> getAllActiveProjects(String recordId){
        try {
            system.debug('accountId ==> ' + recordId);
            List<options> optionsList = new List<options>();
            Map<Id,String> projectIdToNamMap = new Map<Id,String>();
            /* for(Project__c project : [SELECT id,name,Active_Property__c from Project__c]){
                optionsList.add(new options(project.name,  project.Id));
            } */
            List<Customer_Unit__c> custUnits = [SELECT id,Account__c,Project__c,Project__r.Name from Customer_Unit__c where Account__c =: recordId AND Unit_Active__c   = 'Yes'];
                System.debug('custUnit--'+custUnits + '---keySet--'+projectIdToNamMap.keySet());
            for(Customer_Unit__c custUnit : [SELECT id,Account__c,Project__c,Project__r.Name from Customer_Unit__c where Account__c =: recordId AND Unit_Active__c   = 'Yes']){
                if(custUnit.Project__c != null && !projectIdToNamMap.containsKey(custUnit.Project__c)){
                    System.debug('in loop');
                    projectIdToNamMap.put(custUnit.Project__c , custUnit.Project__r.Name);
                    optionsList.add(new options(custUnit.Project__r.Name,  custUnit.Project__c));
                }
            }
            return (optionsList.size() > 0) ? optionsList : null;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
    @AuraEnabled
    public static caseDraftWrapper getCaseDraftDetails(String caseId){
        try {
            System.debug('case ids--'+caseId);
            caseDraftWrapper wrapper = new caseDraftWrapper();
            Set<Id> unitIds = new Set<Id>();
            Map<Id,Decimal> selectedPaymentPlanIds = new Map<Id,Decimal>();
            Case cs = [SELECT id,Sales_Booking__r.project__c,accountId,Is_Customer_POA__c from case where id =: caseId];

            for(Case_Unit__c caseUnit : [SELECT id,Case__c,Customer_Unit__c from Case_Unit__c where Case__c =: caseId]){
                unitIds.add(caseUnit.Customer_Unit__c);
            }
            List<selectedPaymentPlanAndItsInstallments> wrapperRevisedList = new List<selectedPaymentPlanAndItsInstallments>();
            List<selectedPaymentPlanAndItsInstallments> wrapperOriginalList = new List<selectedPaymentPlanAndItsInstallments>();
            List<AggregateResult> ars = [SELECT Customer_Unit__c,MAX(Version__c) maxVersion FROM Selected_Payment_Plan__c 
                                        WHERE Customer_Unit__c IN : unitIds AND Is_Active__c = false GROUP BY Customer_Unit__c];
            System.debug('check agregate--'+ars);
            for (AggregateResult ar : [SELECT Customer_Unit__c,MAX(Version__c) maxVersion FROM Selected_Payment_Plan__c 
                                        WHERE Customer_Unit__c IN : unitIds AND Is_Active__c = false GROUP BY Customer_Unit__c]) {
                
                selectedPaymentPlanIds.put((Id) ar.get('Customer_Unit__c') , (Decimal) ar.get('maxVersion'));
            }
            system.debug('selectedPaymentPlanIds ==> ' + selectedPaymentPlanIds);
            for(Id unitId : selectedPaymentPlanIds.keySet()){
                for(Selected_Payment_Plan__c selectedPP : [SELECT id,Customer_Unit__c,Version__c from Selected_Payment_Plan__c where Customer_Unit__c  =: unitId AND Version__c =: selectedPaymentPlanIds.get(unitId)  ORDER BY Version__c DESC LIMIT 1]){
                    selectedPaymentPlanAndItsInstallments wrapper2 = new selectedPaymentPlanAndItsInstallments();
                    wrapper2.selectedPaymentPlanId = selectedPP.Id;
                    wrapper2.customerUnitId = selectedPP.Customer_Unit__c;
                    wrapper2.scheduledPPLineItems = getPaymentLineItemsForSelectedPaymentPlan(selectedPP.Id);
                    wrapperRevisedList.add(wrapper2);
                }
            }
            for(Id unitId : selectedPaymentPlanIds.keySet()){
                for(Selected_Payment_Plan__c selectedPP : [SELECT id,Customer_Unit__c,Version__c from Selected_Payment_Plan__c where Customer_Unit__c  =: unitId AND Is_Active__c = true  ORDER BY Version__c DESC LIMIT 1]){
                    selectedPaymentPlanAndItsInstallments wrapper2 = new selectedPaymentPlanAndItsInstallments();
                    wrapper2.selectedPaymentPlanId = selectedPP.Id;
                    wrapper2.customerUnitId = selectedPP.Customer_Unit__c;
                    wrapper2.scheduledPPLineItems = getPaymentLineItemsForSelectedPaymentPlan(selectedPP.Id);
                    wrapperOriginalList.add(wrapper2);
                }
            }
            
            wrapper.draftedCase = cs;
            wrapper.listOfUnits = getCustomerUnitsForSelectedBooking(cs.accountId , cs.Sales_Booking__r.project__c , cs.Id);
            wrapper.selectedPaymentPlanAndItsOriginalInstallments = wrapperOriginalList;
            wrapper.selectedPaymentPlanAndItsRevisedInstallments = wrapperRevisedList;
            wrapper.draftedUnitIds = unitIds;
            wrapper.aoptUploadedDocuments = [select id,View_Document__c ,Unique_Id__c,File_URL__c,FileExtension__c,Document_Type__c,case__c from Document__c where Case__c =: caseId AND Document_Type__c != 'Customer POA'];
            List<Document__c> docList = [select id,View_Document__c ,Unique_Id__c,File_URL__c,FileExtension__c,Document_Type__c,case__c from Document__c where Case__c =: caseId AND Document_Type__c = 'Customer POA'];
            wrapper.customePOADocument = (docList.size() > 0) ? [select id,View_Document__c ,Unique_Id__c,File_URL__c,FileExtension__c,Document_Type__c,case__c from Document__c where Case__c =: caseId AND Document_Type__c = 'Customer POA'] : null;

            return wrapper;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
    @AuraEnabled
    public static string finalApproveOrRejectProcessControllerHandler(String action , String comment , String caseId){
        try {
            ProcessInstance processIntanceObj = [
                SELECT Id, ProcessDefinitionId, TargetObjectId 
                FROM 
                ProcessInstance 
                WHERE 
                TargetObjectId  =: caseId AND 
                Status = 'Pending'
                ];
                ProcessInstanceWorkitem processInstanceWorkitemObj = [
                    SELECT Id, ProcessInstanceId 
                    FROM 
                    ProcessInstanceWorkitem 
                    WHERE 
                    ProcessInstanceId  =: processIntanceObj.Id
                ];
                Approval.ProcessWorkitemRequest request = new Approval.ProcessWorkitemRequest();
                request.setComments(comment);
                request.setAction(action);
                request.setWorkitemId(processInstanceWorkitemObj.Id);
                Approval.ProcessResult result2 =  Approval.process(request);
                return result2.getInstanceStatus() + 'Successfully';
                
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
    public class caseDraftWrapper{
        @AuraEnabled public Case draftedCase{get;set;}
        @AuraEnabled public List<customerUnitsDetailWrapper> listOfUnits{get;set;}
        @AuraEnabled public Set<Id> draftedUnitIds{get;set;}
        @AuraEnabled public List<selectedPaymentPlanAndItsInstallments> selectedPaymentPlanAndItsRevisedInstallments{get;set;}
        @AuraEnabled public List<selectedPaymentPlanAndItsInstallments> selectedPaymentPlanAndItsOriginalInstallments{get;set;}
        @AuraEnabled public List<Document__c> aoptUploadedDocuments{get;set;}
        @AuraEnabled public List<Document__c> customePOADocument{get;set;}
    }
    public class selectedPaymentPlanAndItsInstallments{
        @AuraEnabled public Id selectedPaymentPlanId{get;set;}
        @AuraEnabled public Id customerUnitId{get;set;}
        @AuraEnabled public List<PaymentPlanModificationsController.scheduledPPForSelectedPaymentPlanWrapper> scheduledPPLineItems{get;set;}
    }
    public static List<PaymentPlanModificationsController.scheduledPPForSelectedPaymentPlanWrapper> getPaymentLineItemsForSelectedPaymentPlan(Id paymentPlanId){
        List<PaymentPlanModificationsController.scheduledPPForSelectedPaymentPlanWrapper> listOfScheduledPPWrapper = new List<PaymentPlanModificationsController.scheduledPPForSelectedPaymentPlanWrapper>();
        List<PaymentPlanModificationsController.dropdownOptionsWrapper> listOfDueTypesWrapper = new List<PaymentPlanModificationsController.dropdownOptionsWrapper>();
        Selected_Payment_Plan__c selectedPP = [SELECT Id,Is_Active__c,Sales_Booking__r.Name,Payment_Plan__c, Payment_Plan__r.Name,Payment_Plan__r.Monthly_Installments_Plan__c from Selected_Payment_Plan__c where id =: paymentPlanId];
        List<Payment_Line_Item__c> listOfPPLineItems = [SELECT id,Installment__c,Aggregated_Payment_Line_Item__c, Due_Amount__c, Due_Type__c, Percent__c, Milestone__c, Milestone__r.Days__c,Payment_Date__c,Payment_Milestone_Arabic__c,Invoice_Generated__c,Selected_Payment_Plan__c from Payment_Line_Item__c where Selected_Payment_Plan__c =: paymentPlanId ORDER BY Installment__c];
       // List<Payment_Line_Item__c> listOfPPLineItems = [SELECT id,Installment__c,Aggregated_Payment_Line_Item__c, Due_Amount__c, Due_Type__c, Percent__c, Milestone__c, Milestone__r.Days__c,Payment_Date__c,Payment_Milestone_Arabic__c,Invoice_Generated__c,Selected_Payment_Plan__c from Payment_Line_Item__c where Selected_Payment_Plan__c =: paymentPlanId];
        Integer indexVal = 0;
            Schema.SObjectType paymentScheduledType = Schema.getGlobalDescribe().get('Payment_Schedule__c');
            for(String picVal : CommonUtility.getPicklistLabelsAndValues(paymentScheduledType , 'Due_Type__c').keySet()){
                PaymentPlanModificationsController.dropdownOptionsWrapper dueTypeWrapper = new PaymentPlanModificationsController.dropdownOptionsWrapper();
                dueTypeWrapper.label = picVal;
                dueTypeWrapper.value = picVal;
                listOfDueTypesWrapper.add(dueTypeWrapper);
            }
            if(listOfPPLineItems.size() > 0){
                Map<String, List<PaymentPlanModificationsController.dropdownOptionsWrapper>> critBasedMilestonesMap  = new Map<String, List<PaymentPlanModificationsController.dropdownOptionsWrapper>>();
                Set<String> dueTypes = new Set<String>();
                for(Payment_Line_Item__c schedulePP : listOfPPLineItems){
                    dueTypes.add((schedulePP.Due_Type__c != '' && schedulePP.Due_Type__c != null) ? schedulePP.Due_Type__c : 'Date Based');
                }
                for(String itr : dueTypes){
                    critBasedMilestonesMap.put(itr, PaymentPlanModificationsController.getCriteriaBasedMilestones(itr));
                }
                
                for(Payment_Line_Item__c schedulePP : listOfPPLineItems){
                    PaymentPlanModificationsController.scheduledPPForSelectedPaymentPlanWrapper scheduledPPWrapper = new PaymentPlanModificationsController.scheduledPPForSelectedPaymentPlanWrapper();
                    scheduledPPWrapper.paymentPlanLineItemId = schedulePP.Id;
                    scheduledPPWrapper.aggregatedPaymentLineItemId=schedulePP.Aggregated_Payment_Line_Item__c;
                    scheduledPPWrapper.index = indexVal += 1;
                    scheduledPPWrapper.SPDate = schedulePP.Payment_Date__c;
                    scheduledPPWrapper.SPName = schedulePP.Installment__c;
                    scheduledPPWrapper.SPPercent = schedulePP.Percent__c;
                    scheduledPPWrapper.SPPayment_Milestone = schedulePP.Milestone__c;
                    scheduledPPWrapper.milestoneDays = schedulePP.Milestone__r.Days__c;
                    scheduledPPWrapper.DueType = (schedulePP.Due_Type__c != '' && schedulePP.Due_Type__c != null) ? schedulePP.Due_Type__c : 'Date Based';
                    scheduledPPWrapper.isDisabled = true;
                    scheduledPPWrapper.MilestoneArabicName = schedulePP.Payment_Milestone_Arabic__c;
                    scheduledPPWrapper.listOfMileStones = (schedulePP.Due_Type__c != '' && schedulePP.Due_Type__c != null) ? critBasedMilestonesMap.get(schedulePP.Due_Type__c) : critBasedMilestonesMap.get('Date Based');
                    scheduledPPWrapper.listOfDueTypes = listOfDueTypesWrapper;
                    scheduledPPWrapper.isInvoiceGenerated = schedulePP.Invoice_Generated__c;
                    scheduledPPWrapper.isMonthlyInstallmentPlan = (selectedPP.Payment_Plan__c != null) ? selectedPP.Payment_Plan__r.Monthly_Installments_Plan__c : false; 
                    listOfScheduledPPWrapper.add(scheduledPPWrapper);
                }
            }
            return (listOfScheduledPPWrapper.size() > 0) ? listOfScheduledPPWrapper : null;
    }
    @AuraEnabled
    public static List<options> getBookingsForSelectedProject(String accountId , String projectId){
        try {
            List<options> optionsList = new List<options>();
            for(Sales_Booking__c booking : [SELECT Id,Account__c, Name,Project__c from Sales_Booking__c where Account__c =: accountId AND Project__c =: projectId]){
                optionsList.add(new options(booking.name,  booking.Id));
            }
            return (optionsList.size() > 0) ? optionsList : null;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
    @AuraEnabled
    public static List<customerUnitsDetailWrapper> getCustomerUnitsForSelectedBooking(String accountId , String projectId , String caseId){
        try {
            List<options> optionsList = new List<options>();
            Map<Id,Customer_Unit__c> unitIdTounitMap = new Map<Id,Customer_Unit__c>();
            List<customerUnitsDetailWrapper> wrapperList = new List<customerUnitsDetailWrapper>();
            Set<Id> unitIds = new Set<Id>();
            if(caseId != null && caseId != ''){
                for(Case_Unit__c caseUnit : [SELECT id,Case__c,Customer_Unit__c from Case_Unit__c where Case__c =: caseId]){
                    unitIds.add(caseUnit.Customer_Unit__c);
                }
                for(Customer_Unit__c unitList : [SELECT Id,Name,Sales_Booking__r.Name,account__c,Project__c,Unit_Active__c,Balance_to_Pay__c,Outstanding_Amont__c,Selling_Price_Number__c,Paid_Amount__c, Status__c,createdDate,Sales_Booking__r.createdDate  from Customer_Unit__c where Id IN : unitIds]){
                    unitIdTounitMap.put(unitList.Id,unitList);
                }
            }else{
                for(Customer_Unit__c unitList : [SELECT Id,Name,Sales_Booking__r.Name,account__c,Project__c,Unit_Active__c,Balance_to_Pay__c,Outstanding_Amont__c,Selling_Price_Number__c,Paid_Amount__c, Status__c,createdDate,Sales_Booking__r.createdDate  from Customer_Unit__c where account__c =: accountId AND Project__c =: projectId AND Unit_Active__c = 'Yes' ORDER BY Sales_Booking__r.createdDate DESC]){
                    unitIdTounitMap.put(unitList.Id,unitList);
                }
            }
            
            for(Selected_Payment_Plan__c spp : [SELECT id,Customer_Unit__c,Payment_Plan__r.Name, Name from Selected_Payment_Plan__c where Customer_Unit__c IN : unitIdTounitMap.keySet() AND Is_Active__c = true]){
                customerUnitsDetailWrapper wrapper = new customerUnitsDetailWrapper();
                wrapper.isChecked = false;
                wrapper.customerUnit = unitIdTounitMap.get(spp.Customer_Unit__c);
                wrapper.paymentPlan = spp;
                wrapperList.add(wrapper);
            }
            /* for(Customer_Unit__c booking : [SELECT id,name,Sales_Booking__c from Customer_Unit__c where Sales_Booking__c =: bookingId]){
                optionsList.add(new options(booking.name,  booking.Id));
            } */
            return (wrapperList.size() > 0) ? wrapperList : null;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
    @AuraEnabled
    public static List<PaymentPlanModificationsController.scheduledPPForSelectedPaymentPlanWrapper> checkUnitPaymentPlanCountAndGetPaymentLineItems(List<String> selectedUnitIds){
        System.debug('selectedUnitIds ==>'+ JSON.serialize(selectedUnitIds));
        try {
            List<PaymentPlanModificationsController.scheduledPPForSelectedPaymentPlanWrapper> paymentLineItemsWrapper = new List<PaymentPlanModificationsController.scheduledPPForSelectedPaymentPlanWrapper>();
            if(selectedUnitIds.size() > 0){
               // for(Customer_Unit__c unit : [SELECT id,(SELECT Id,Is_Active__c from Selected_Payment_Plans__r) from Customer_Unit__c where id IN : selectedUnitIds]){
                 for(Customer_Unit__c unit : [SELECT id,(SELECT Id,Is_Active__c,Payment_Plan__r.Monthly_Installments_Plan__c from Selected_Payment_Plans__r) from Customer_Unit__c where id IN : selectedUnitIds]){
                    if(unit.Selected_Payment_Plans__r.size() >= 1){
                        for(Selected_Payment_Plan__c selectedPlan : unit.Selected_Payment_Plans__r){
                            if(selectedPlan.Is_Active__c){
                                paymentLineItemsWrapper = getPaymentLineItemsForSelectedPaymentPlan(selectedPlan.Id);
                            }
                        }
                    }else{
                        paymentLineItemsWrapper = null;
                    }
                 }
            }
            return paymentLineItemsWrapper;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
    @AuraEnabled
    public static List<PaymentPlanModificationsController.scheduledPPForSelectedPaymentPlanWrapper> getAggregatedPaymentLineItems(String bookingId){
        try {
            List<PaymentPlanModificationsController.scheduledPPForSelectedPaymentPlanWrapper> listOfScheduledPPWrapper = new List<PaymentPlanModificationsController.scheduledPPForSelectedPaymentPlanWrapper>();
            List<PaymentPlanModificationsController.dropdownOptionsWrapper> listOfDueTypesWrapper = new List<PaymentPlanModificationsController.dropdownOptionsWrapper>();
            List<Selected_Payment_Plan__c> selectedPPList = [SELECT Id,Is_Active__c,Sales_Booking__c,Sales_Booking__r.Name,Payment_Plan__c, Payment_Plan__r.Name,
                                                    Payment_Plan__r.Monthly_Installments_Plan__c 
                                                    FROM Selected_Payment_Plan__c 
                                                    WHERE Sales_Booking__c =: bookingId AND Is_Active__c = true];
            AggregateResult[] maxVersionResult = [SELECT MAX(Version__c) maxVersion 
                      FROM Aggregated_Payment_Line_Item__c 
                      WHERE Sales_Booking__c = :bookingId AND Is_Active__c = true];
            
            Decimal maxVersion = (Decimal) maxVersionResult[0].get('maxVersion');
            List<Aggregated_Payment_Line_Item__c> listOfPPLineItems = [SELECT id,Installment__c, Due_Amount__c, Due_Type__c, Percent__c, Sales_Booking__c, Payment_Milestone__c, Payment_Milestone__r.Days__c,Payment_Date__c,Payment_Milestone_Arabic__c,Is_Active__c,Invoice_Generated__c    from Aggregated_Payment_Line_Item__c where Sales_Booking__c =: bookingId AND Is_Active__c  = true AND Version__c =: maxVersion ORDER BY Installment__c];
          //  List<Aggregated_Payment_Line_Item__c> listOfPPLineItems = [SELECT id,Installment__c, Due_Amount__c, Due_Type__c, Percent__c, Sales_Booking__c, Payment_Milestone__c, Payment_Milestone__r.Days__c,Payment_Date__c,Payment_Milestone_Arabic__c,Is_Active__c,Invoice_Generated__c    from Aggregated_Payment_Line_Item__c where Sales_Booking__c =: bookingId AND Is_Active__c  = true AND Version__c =: maxVersion];
            Integer indexVal = 0;
            Schema.SObjectType paymentScheduledType = Schema.getGlobalDescribe().get('Payment_Schedule__c');
            for(String picVal : CommonUtility.getPicklistLabelsAndValues(paymentScheduledType , 'Due_Type__c').keySet()){
                PaymentPlanModificationsController.dropdownOptionsWrapper dueTypeWrapper = new PaymentPlanModificationsController.dropdownOptionsWrapper();
                dueTypeWrapper.label = picVal;
                dueTypeWrapper.value = picVal;
                listOfDueTypesWrapper.add(dueTypeWrapper);
            }
            if(listOfPPLineItems.size() > 0){
                for(Aggregated_Payment_Line_Item__c schedulePP : listOfPPLineItems){
                    PaymentPlanModificationsController.scheduledPPForSelectedPaymentPlanWrapper scheduledPPWrapper = new PaymentPlanModificationsController.scheduledPPForSelectedPaymentPlanWrapper();
                    scheduledPPWrapper.aggregatedPaymentLineItemId=schedulePP.id;//added by navneet
                    scheduledPPWrapper.index = indexVal += 1;
                    scheduledPPWrapper.SPDate = schedulePP.Payment_Date__c;
                    scheduledPPWrapper.SPName = schedulePP.Installment__c;
                    scheduledPPWrapper.SPPercent = schedulePP.Percent__c;
                    scheduledPPWrapper.SPPayment_Milestone = schedulePP.Payment_Milestone__c;
                    scheduledPPWrapper.milestoneDays = schedulePP.Payment_Milestone__r.Days__c;
                    scheduledPPWrapper.DueType = (schedulePP.Due_Type__c != '' && schedulePP.Due_Type__c != null) ? schedulePP.Due_Type__c : 'Date Based';
                    scheduledPPWrapper.isDisabled = true;
                    scheduledPPWrapper.MilestoneArabicName = schedulePP.Payment_Milestone_Arabic__c;
                    scheduledPPWrapper.listOfMileStones = (schedulePP.Due_Type__c != '' && schedulePP.Due_Type__c != null) ? PaymentPlanModificationsController.getCriteriaBasedMilestones(schedulePP.Due_Type__c) : PaymentPlanModificationsController.getCriteriaBasedMilestones('Date Based');
                    scheduledPPWrapper.listOfDueTypes = listOfDueTypesWrapper;
                    scheduledPPWrapper.isInvoiceGenerated = schedulePP.Invoice_Generated__c;
                    scheduledPPWrapper.isMonthlyInstallmentPlan = (selectedPPList[0].Payment_Plan__c != null) ? selectedPPList[0].Payment_Plan__r.Monthly_Installments_Plan__c : false; 
                    listOfScheduledPPWrapper.add(scheduledPPWrapper);
                }
            }
            return (listOfScheduledPPWrapper.size() > 0) ? listOfScheduledPPWrapper : null;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    //updated code 
        @AuraEnabled
    public static List<PaymentPlanModificationsController.scheduledPPForSelectedPaymentPlanWrapper> getApprovalAggregatedPaymentLineItems(String bookingId, Boolean isOriginal, String caseId) {
        try {
            List<PaymentPlanModificationsController.scheduledPPForSelectedPaymentPlanWrapper> listOfScheduledPPWrapper = new List<PaymentPlanModificationsController.scheduledPPForSelectedPaymentPlanWrapper>();
            List<PaymentPlanModificationsController.dropdownOptionsWrapper> listOfDueTypesWrapper = new List<PaymentPlanModificationsController.dropdownOptionsWrapper>();
            
            // First get the Case Unit
            List<Case_Unit__c> caseUnitList = [
                SELECT Id, Customer_Unit__c
                FROM Case_Unit__c 
                WHERE Case__c = :caseId
                LIMIT 1
            ];
            
            if (caseUnitList.isEmpty()) {
                return null;
            }

            // Then get Selected Payment Plans
            List<Selected_Payment_Plan__c> paymentPlans = [
                SELECT Id, Version__c, Is_Active__c 
                FROM Selected_Payment_Plan__c 
                WHERE Customer_Unit__c = :caseUnitList[0].Customer_Unit__c
                ORDER BY Version__c DESC
            ];
            
            // Get Selected Payment Plan Id based on conditions
            Id selectedPPId;
            if (isOriginal) {
                for (Selected_Payment_Plan__c spp : paymentPlans) {
                    if (spp.Is_Active__c) {
                        selectedPPId = spp.Id;
                        break;
                    }
                }
            } else {
                Decimal maxVersion = 0;
                for (Selected_Payment_Plan__c spp : paymentPlans) {
                    if (!spp.Is_Active__c && spp.Version__c > maxVersion) {
                        maxVersion = spp.Version__c;
                        selectedPPId = spp.Id;
                    }
                }
            }
            
            if (selectedPPId == null) {
                return null;
            }
            
            // Get Payment Line Items
            List<Payment_Line_Item__c> listOfPPLineItems = [
                SELECT Id, Installment__c, Due_Amount__c, Due_Type__c, 
                    Percent__c, Milestone__c, Milestone__r.Days__c,
                    Payment_Date__c, Payment_Milestone_Arabic__c,
                    Invoice_Generated__c, Selected_Payment_Plan__c
                FROM Payment_Line_Item__c 
                WHERE Selected_Payment_Plan__c = :selectedPPId 
                ORDER BY Installment__c
            ];
            
            // Get Due Type picklist values
            Schema.SObjectType paymentScheduledType = Schema.getGlobalDescribe().get('Payment_Schedule__c');
            Map<String, String> picklistValues = CommonUtility.getPicklistLabelsAndValues(paymentScheduledType, 'Due_Type__c');
            
            // Prepare Due Types wrapper once
            for (String picVal : picklistValues.keySet()) {
                PaymentPlanModificationsController.dropdownOptionsWrapper dueTypeWrapper = new PaymentPlanModificationsController.dropdownOptionsWrapper();
                dueTypeWrapper.label = picVal;
                dueTypeWrapper.value = picVal;
                listOfDueTypesWrapper.add(dueTypeWrapper);
            }
            
            // Prepare map of milestone lists by due type to avoid SOQL in loop
            Map<String, List<Payment_Milestones__c>> milestonesByDueType = new Map<String, List<Payment_Milestones__c>>();
            for (Payment_Milestones__c pm : [
                SELECT Id, Name, Milestone_Event__c, Type__c 
                FROM Payment_Milestones__c 
                WHERE Active__c = true
            ]) {
                if (!milestonesByDueType.containsKey(pm.Type__c)) {
                    milestonesByDueType.put(pm.Type__c, new List<Payment_Milestones__c>());
                }
                milestonesByDueType.get(pm.Type__c).add(pm);
            }
            
            // Process Payment Line Items
            Integer indexVal = 0;
            for (Payment_Line_Item__c schedulePP : listOfPPLineItems) {
                PaymentPlanModificationsController.scheduledPPForSelectedPaymentPlanWrapper wrapper = new PaymentPlanModificationsController.scheduledPPForSelectedPaymentPlanWrapper();
                
                wrapper.index = ++indexVal;
                wrapper.SPDate = schedulePP.Payment_Date__c;
                wrapper.SPName = schedulePP.Installment__c;
                wrapper.SPPercent = schedulePP.Percent__c;
                wrapper.SPPayment_Milestone = schedulePP.Milestone__c;
                wrapper.milestoneDays = schedulePP.Milestone__r.Days__c;
                wrapper.DueType = String.isNotBlank(schedulePP.Due_Type__c) ? schedulePP.Due_Type__c : 'Date Based';
                wrapper.isDisabled = true;
                wrapper.MilestoneArabicName = schedulePP.Payment_Milestone_Arabic__c;
                wrapper.isInvoiceGenerated = schedulePP.Invoice_Generated__c;
                
                // Get milestones for the due type from the pre-fetched map
                String dueType = String.isNotBlank(schedulePP.Due_Type__c) ? schedulePP.Due_Type__c : 'Date Based';
                wrapper.listOfMileStones = getMilestonesWrapperList(milestonesByDueType.get(dueType));
                wrapper.listOfDueTypes = listOfDueTypesWrapper;
                
                listOfScheduledPPWrapper.add(wrapper);
            }
            
            return !listOfScheduledPPWrapper.isEmpty() ? listOfScheduledPPWrapper : null;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    private static List<PaymentPlanModificationsController.dropdownOptionsWrapper> getMilestonesWrapperList(List<Payment_Milestones__c> milestones) {
        List<PaymentPlanModificationsController.dropdownOptionsWrapper> wrappers = new List<PaymentPlanModificationsController.dropdownOptionsWrapper>();
        if (milestones != null) {
            for (Payment_Milestones__c pm : milestones) {
                PaymentPlanModificationsController.dropdownOptionsWrapper wrapper = new PaymentPlanModificationsController.dropdownOptionsWrapper();
                wrapper.label = pm.Milestone_Event__c;
                wrapper.value = pm.Id;
                wrappers.add(wrapper);
            }
        }
        return wrappers;
    }

// end updated
    /*
    @AuraEnabled
    public static List<PaymentPlanModificationsController.scheduledPPForSelectedPaymentPlanWrapper> getApprovalAggregatedPaymentLineItems(String bookingId , Boolean isOriginal , String caseId){
        try {
            List<PaymentPlanModificationsController.scheduledPPForSelectedPaymentPlanWrapper> listOfScheduledPPWrapper = new List<PaymentPlanModificationsController.scheduledPPForSelectedPaymentPlanWrapper>();
            List<PaymentPlanModificationsController.dropdownOptionsWrapper> listOfDueTypesWrapper = new List<PaymentPlanModificationsController.dropdownOptionsWrapper>();
            List<Payment_Line_Item__c> listOfPPLineItems = new List<Payment_Line_Item__c>();
            Decimal maxVersion = 0;
            Id selectedPPId;
            if(isOriginal){
                List<Case_Unit__c> caseUnitList = [SELECT id, Customer_Unit__c from Case_Unit__c where Case__c =: caseId];
                if(caseUnitList.size() > 0){
                    selectedPPId = [SELECT id,Customer_Unit__c,Is_Active__c from Selected_Payment_Plan__c where Customer_Unit__c =: caseUnitList[0].Customer_Unit__c AND Is_Active__c = true].Id;
                }
                /* AggregateResult[] maxVersionResult = [SELECT MAX(Version__c) maxVersion 
                      FROM Aggregated_Payment_Line_Item__c 
                      WHERE Sales_Booking__c = :bookingId AND Is_Active__c = true];
            
                maxVersion = (Decimal) maxVersionResult[0].get('maxVersion'); */ /* aded
                listOfPPLineItems = [SELECT id,Installment__c, Due_Amount__c, Due_Type__c, Percent__c, Milestone__c, Milestone__r.Days__c,Payment_Date__c,Payment_Milestone_Arabic__c,Invoice_Generated__c,Selected_Payment_Plan__c from Payment_Line_Item__c where Selected_Payment_Plan__c =: selectedPPId ORDER BY Installment__c];
              //  listOfPPLineItems = [SELECT id,Installment__c, Due_Amount__c, Due_Type__c, Percent__c, Milestone__c, Milestone__r.Days__c,Payment_Date__c,Payment_Milestone_Arabic__c,Invoice_Generated__c,Selected_Payment_Plan__c from Payment_Line_Item__c where Selected_Payment_Plan__c =: selectedPPId];
            }else{
                
                List<Case_Unit__c> caseUnitList = [SELECT id, Customer_Unit__c from Case_Unit__c where Case__c =: caseId];
                if(caseUnitList.size() > 0){
                    maxVersion = [SELECT id,Customer_Unit__c,Is_Active__c,version__c from Selected_Payment_Plan__c where Customer_Unit__c =: caseUnitList[0].Customer_Unit__c AND Is_Active__c = false order by version__c DESC][0].version__c;
                    selectedPPId = [SELECT id,Customer_Unit__c,Is_Active__c from Selected_Payment_Plan__c where Customer_Unit__c =: caseUnitList[0].Customer_Unit__c AND Is_Active__c = false AND Version__c =: maxVersion].Id;
                }
                /* AggregateResult[] maxVersionResult = [SELECT MAX(Version__c) maxVersion 
                      FROM Aggregated_Payment_Line_Item__c 
                      WHERE Sales_Booking__c = :bookingId];
            
                maxVersion = (Decimal) maxVersionResult[0].get('maxVersion'); *//* added
                //listOfPPLineItems = [SELECT id,Installment__c, Due_Amount__c, Due_Type__c, Percent__c, Sales_Booking__c, Payment_Milestone__c, Payment_Milestone__r.Days__c,Payment_Date__c,Payment_Milestone_Arabic__c,Is_Active__c,Invoice_Generated__c    from Aggregated_Payment_Line_Item__c where Sales_Booking__c =: bookingId AND Version__c =: maxVersion];
                listOfPPLineItems = [SELECT id,Installment__c, Due_Amount__c, Due_Type__c, Percent__c, Milestone__c, Milestone__r.Days__c,Payment_Date__c,Payment_Milestone_Arabic__c,Invoice_Generated__c,Selected_Payment_Plan__c from Payment_Line_Item__c where Selected_Payment_Plan__c =: selectedPPId ORDER BY Installment__c];
               // listOfPPLineItems = [SELECT id,Installment__c, Due_Amount__c, Due_Type__c, Percent__c, Milestone__c, Milestone__r.Days__c,Payment_Date__c,Payment_Milestone_Arabic__c,Invoice_Generated__c,Selected_Payment_Plan__c from Payment_Line_Item__c where Selected_Payment_Plan__c =: selectedPPId];
            }
            
            
            Integer indexVal = 0;
            Schema.SObjectType paymentScheduledType = Schema.getGlobalDescribe().get('Payment_Schedule__c');
            for(String picVal : CommonUtility.getPicklistLabelsAndValues(paymentScheduledType , 'Due_Type__c').keySet()){
                PaymentPlanModificationsController.dropdownOptionsWrapper dueTypeWrapper = new PaymentPlanModificationsController.dropdownOptionsWrapper();
                dueTypeWrapper.label = picVal;
                dueTypeWrapper.value = picVal;
                listOfDueTypesWrapper.add(dueTypeWrapper);
            }
            if(listOfPPLineItems.size() > 0){
                for(Payment_Line_Item__c schedulePP : listOfPPLineItems){
                    PaymentPlanModificationsController.scheduledPPForSelectedPaymentPlanWrapper scheduledPPWrapper = new PaymentPlanModificationsController.scheduledPPForSelectedPaymentPlanWrapper();
                    
                    scheduledPPWrapper.index = indexVal += 1;
                    scheduledPPWrapper.SPDate = schedulePP.Payment_Date__c;
                    scheduledPPWrapper.SPName = schedulePP.Installment__c;
                    scheduledPPWrapper.SPPercent = schedulePP.Percent__c;
                    scheduledPPWrapper.SPPayment_Milestone = schedulePP.Milestone__c;
                    scheduledPPWrapper.milestoneDays = schedulePP.Milestone__r.Days__c;
                    scheduledPPWrapper.DueType = (schedulePP.Due_Type__c != '' && schedulePP.Due_Type__c != null) ? schedulePP.Due_Type__c : 'Date Based';
                    scheduledPPWrapper.isDisabled = true;
                    scheduledPPWrapper.MilestoneArabicName = schedulePP.Payment_Milestone_Arabic__c;
                    scheduledPPWrapper.listOfMileStones = (schedulePP.Due_Type__c != '' && schedulePP.Due_Type__c != null) ? PaymentPlanModificationsController.getCriteriaBasedMilestones(schedulePP.Due_Type__c) : PaymentPlanModificationsController.getCriteriaBasedMilestones('Date Based');
                    scheduledPPWrapper.listOfDueTypes = listOfDueTypesWrapper;
                    scheduledPPWrapper.isInvoiceGenerated = schedulePP.Invoice_Generated__c;
                    listOfScheduledPPWrapper.add(scheduledPPWrapper);
                }
            }
            return (listOfScheduledPPWrapper.size() > 0) ? listOfScheduledPPWrapper : null;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
        */
    @AuraEnabled
    public static String createSR(List<PaymentPlanModificationsController.scheduledPPForSelectedPaymentPlanWrapper> revisedAggregatedPPs , List<String> documentIdsToBeUpdate , List<String> documentIdsToBeRemove , Boolean isBuyerPOA , List<String> selectedUnit , String accountId , Boolean isDraft , Boolean isResumeDraft, List<selectedPaymentPlanAndItsInstallments> revisedPPLineItems , String caseId){
        try {
            Map<Id,Customer_Unit__c> unitIdToUnitMap = new Map<Id,Customer_Unit__c>();
            List<Payment_Line_Item__c> paymentLIToBeInsert = new List<Payment_Line_Item__c>();

            if(selectedUnit.size() > 0){
                for(Customer_Unit__c unit : [SELECT id,Selling_Price_Number__c from Customer_Unit__c where Id IN : selectedUnit]){
                    unitIdToUnitMap.put(unit.Id , unit);
                }
            }
            if(!isResumeDraft){
                system.debug('selectedUnit serialize ==> ' + JSON.serialize(selectedUnit));
                Customer_Unit__c aggLI = [SELECT id,Sales_Booking__c,Sales_Booking__r.Name  from Customer_Unit__c where id =: selectedUnit[0]];
                Id bookingId = (aggLI != null) ? aggLI.Sales_Booking__c : null;
               /* AggregateResult[] maxVersionResult = [SELECT MAX(Version__c) maxVersion 
                                                    FROM Aggregated_Payment_Line_Item__c 
                                                    WHERE Sales_Booking__c = :bookingId];
                
                Decimal maxVersion = (Decimal) maxVersionResult[0].get('maxVersion');
                List<Aggregated_Payment_Line_Item__c> aggregatePLIListToBeUpdate = new List<Aggregated_Payment_Line_Item__c>();
                 for(PaymentPlanModificationsController.scheduledPPForSelectedPaymentPlanWrapper scheduledPPWrapper : revisedAggregatedPPs){
                        Aggregated_Payment_Line_Item__c schedulePP = new Aggregated_Payment_Line_Item__c();
                        schedulePP.Sales_Booking__c = bookingId;
                        schedulePP.Payment_Date__c = scheduledPPWrapper.SPDate;
                        schedulePP.Version__c = maxVersion + 1;
                        schedulePP.Installment__c = scheduledPPWrapper.SPName;
                        schedulePP.Percent__c = scheduledPPWrapper.SPPercent;
                        schedulePP.Payment_Milestone__c = scheduledPPWrapper.SPPayment_Milestone;
                        schedulePP.Due_Type__c = (scheduledPPWrapper.DueType != '' && scheduledPPWrapper.DueType != null) ? scheduledPPWrapper.DueType : 'Date Based';
                        schedulePP.Invoice_Generated__c =  (scheduledPPWrapper.isInvoiceGenerated != null) ? Boolean.valueOf(scheduledPPWrapper.isInvoiceGenerated) : false;
                        aggregatePLIListToBeUpdate.add(schedulePP);
                }
                if(aggregatePLIListToBeUpdate.size() > 0){
                    insert aggregatePLIListToBeUpdate;
                } */
                //fetching unit payment plan for the selected units
                // Query to get the maximum Version__c for each Customer_Unit__c
                AggregateResult[] unitPaymentPlanAggregateResult = [
                    SELECT Customer_Unit__c, MAX(Version__c) maxUnitPaymentPlanVersion
                    FROM Selected_Payment_Plan__c
                    WHERE Customer_Unit__c IN :selectedUnit
                    GROUP BY Customer_Unit__c
                ];

                system.debug('unitPaymentPlanAggregateResult: ' + JSON.serialize(unitPaymentPlanAggregateResult));

                // Optionally, you can process the results to make them more readable
                Map<Id, Decimal> maxVersionByUnit = new Map<Id, Decimal>();
                for (AggregateResult ar : unitPaymentPlanAggregateResult) {
                    Id customerUnitId = (Id) ar.get('Customer_Unit__c');
                    Decimal maxVersion2 = (Decimal) ar.get('maxUnitPaymentPlanVersion');
                    maxVersionByUnit.put(customerUnitId, maxVersion2);
                }
                
                //creating case here
                Account acc = [select id,name,RecordType.DeveloperName,PersonContact.Name,PersonContactId  from Account where id =: accountId];
                
                Case cs = new Case();
                cs.RecordTypeId = [SELECT id,name,SobjectType from RecordType where name = 'Amendment of Payment Term' AND SobjectType = 'Case'].Id;
                cs.Is_Customer_POA__c = isBuyerPOA;
                cs.Sales_Booking__c = bookingId;
                cs.Existing_Customer_Unit__c = (selectedUnit.size() == 1) ? selectedUnit[0] : null;
                cs.accountId = (acc != null) ? acc.Id : null;
                cs.ContactId = (acc != null && acc.RecordType.DeveloperName.containsIgnoreCase('PersonAccount')) ? acc.PersonContactId : null;
                cs.Subject = (acc != null && (aggLI != null && aggLI.Sales_Booking__c != null)) ? 'SR-Amenment of Payment Plan Request - '+ acc.Name + '-'+ aggLI.Sales_Booking__r.Name : null;
                cs.Origin = 'Salesforce';
                cs = setApprovers(cs);
                cs.Status = (isBuyerPOA && !isDraft) ? 'Pending for POA validation' : 'Pending for Manager Approval';//(!isBuyerPOA && !isDraft && cs.approval_level__c == 'Level 2') ? 'Pending for Manager Approval' : (!isBuyerPOA && !isDraft && cs.approval_level__c == 'Level 1') ? 'Pending for Head of CRM Approval' : (isDraft) ? 'Draft' : 'Submitted';
                //  cs.Status = (isBuyerPOA && !isDraft) ? 'Pending for POA validation' : (!isBuyerPOA && !isDraft) ? 'Pending for Manager Approval' : (isDraft) ? 'Draft' : 'Submitted';
                insert cs;
                caseId = cs.Id;


                //creating unit payment plan here
                
                Id paymentPlanId = [SELECT id,Payment_Plan__c,Customer_Unit__c from Selected_Payment_Plan__c where Customer_Unit__c =: selectedUnit[0] LIMIT 1].Payment_Plan__c;
                List<Selected_Payment_Plan__c> unitPlanToBeInsert = new List<Selected_Payment_Plan__c>();
                if(selectedUnit.size() > 0){
                    
                    for(String unitId : selectedUnit){
                        Selected_Payment_Plan__c spp = new Selected_Payment_Plan__c();
                        spp.Sales_Booking__c = bookingId;
                        spp.Case__c = caseId;
                        spp.Payment_Plan__c = paymentPlanId;
                        spp.Customer_Unit__c = unitId;
                        spp.Version__c = maxVersionByUnit.get(unitId) + 1;
                        unitPlanToBeInsert.add(spp);
                    }
                    if(unitPlanToBeInsert.size() > 0){
                        Insert unitPlanToBeInsert;
                    }
                }
                //creating payment plan line items here
                
                for(Selected_Payment_Plan__c spp : unitPlanToBeInsert){
                    for(PaymentPlanModificationsController.scheduledPPForSelectedPaymentPlanWrapper scheduledPPWrapper : revisedAggregatedPPs){
                        Payment_Line_Item__c paymentLineItem = new Payment_Line_Item__c();
                        paymentLineItem.Selected_Payment_Plan__c = spp.Id;
                        paymentLineItem.Payment_Date__c = scheduledPPWrapper.SPDate;
                        paymentLineItem.Installment__c = scheduledPPWrapper.SPName;
                        paymentLineItem.Percent__c = scheduledPPWrapper.SPPercent;
                        paymentLineItem.Due_Amount_Number__c = (unitIdToUnitMap.containsKey(spp.Customer_Unit__c) && unitIdToUnitMap.get(spp.Customer_Unit__c).Selling_Price_Number__c != null && unitIdToUnitMap.get(spp.Customer_Unit__c).Selling_Price_Number__c != 0 ) ? (unitIdToUnitMap.get(spp.Customer_Unit__c).Selling_Price_Number__c * paymentLineItem.Percent__c)/100 : 0;
                        paymentLineItem.Milestone__c  = scheduledPPWrapper.SPPayment_Milestone;
                        paymentLineItem.Due_Type__c = (scheduledPPWrapper.DueType != '' && scheduledPPWrapper.DueType != null) ? scheduledPPWrapper.DueType : 'Date Based';
                        paymentLineItem.Invoice_Generated__c = (scheduledPPWrapper.isInvoiceGenerated != null) ? Boolean.valueOf(scheduledPPWrapper.isInvoiceGenerated) : false;
                        paymentLIToBeInsert.add(paymentLineItem);
                    }
                }
                if(paymentLIToBeInsert.size() > 0){
                    Insert paymentLIToBeInsert;
                }
                
                //creating caseUnit junction record here
                List<Case_Unit__c> caseUnitList = new List<Case_Unit__c>();
                if(selectedUnit.size() > 0){
                    for(String unitId : selectedUnit){
                        Case_Unit__c caseUnit = new Case_Unit__c();
                        caseUnit.Customer_Unit__c = unitId;
                        caseUnit.Case__c = cs.Id;
                        caseUnitList.add(caseUnit);
                    }
                    if(caseUnitList.size() > 0){
                        INSERT caseUnitList;
                    }
                }
            }else{
                for(selectedPaymentPlanAndItsInstallments ppAndInstallments : revisedPPLineItems){
                    for(PaymentPlanModificationsController.scheduledPPForSelectedPaymentPlanWrapper selectedPP : ppAndInstallments.scheduledPPLineItems){
                        Payment_Line_Item__c paymentLineItem = new Payment_Line_Item__c();
                        if(selectedPP.paymentPlanLineItemId != null){
                            paymentLineItem.id = selectedPP.paymentPlanLineItemId;
                        }else{
                            
                            paymentLineItem.Selected_Payment_Plan__c = ppAndInstallments.selectedPaymentPlanId;
                        }
                        
                        paymentLineItem.Payment_Date__c = (selectedPP.SPDate != null) ? selectedPP.SPDate : null;
                        paymentLineItem.Installment__c =  (selectedPP.SPName != null && selectedPP.SPName != '') ?selectedPP.SPName : null;
                        paymentLineItem.Percent__c =  (selectedPP.SPPercent != null) ? selectedPP.SPPercent : 0;
                        paymentLineItem.Due_Amount_Number__c = (unitIdToUnitMap.containsKey(ppAndInstallments.customerUnitId) && unitIdToUnitMap.get(ppAndInstallments.customerUnitId).Selling_Price_Number__c != null && unitIdToUnitMap.get(ppAndInstallments.customerUnitId).Selling_Price_Number__c != 0 ) ? (unitIdToUnitMap.get(ppAndInstallments.customerUnitId).Selling_Price_Number__c * selectedPP.SPPercent)/100 : 0;
                        paymentLineItem.Milestone__c  = (selectedPP.SPPayment_Milestone != null) ? selectedPP.SPPayment_Milestone : null;
                        paymentLineItem.Due_Type__c =  (selectedPP.DueType != null && selectedPP.DueType != '') ?selectedPP.DueType : 'Date Based';
                        paymentLineItem.Invoice_Generated__c = (selectedPP.isInvoiceGenerated != null ) ? selectedPP.isInvoiceGenerated : false;
                        paymentLIToBeInsert.add(paymentLineItem);
                    }
                }
                system.debug('paymentLIToBeInsert.size() ==> ' + paymentLIToBeInsert.size());
                if(paymentLIToBeInsert.size() > 0){
                    UPSERT paymentLIToBeInsert;
                }
                //updating case here
                Case cs = new Case(Id = caseId);
                cs.Is_Customer_POA__c = isBuyerPOA;
                //cs.Status = (isBuyerPOA && !isDraft) ? 'Pending for POA validation' : (!isBuyerPOA && !isDraft) ? 'Pending for Manager Approval' : (isDraft) ? 'Draft' : 'Submitted';
                cs = setApprovers(cs);
                cs.Status = (isBuyerPOA && !isDraft) ? 'Pending for POA validation' : (!isBuyerPOA && !isDraft && cs.approval_level__c == 'Level 2') ? 'Pending for Manager Approval' : (!isBuyerPOA && !isDraft && cs.approval_level__c == 'Level 1') ? 'Pending for Head of CRM Approval' : (isDraft) ? 'Draft' : 'Submitted';
               // cs.Status = (isBuyerPOA && !isDraft) ? 'Pending for POA validation' : (!isBuyerPOA && !isDraft) ? 'Pending for Manager Approval' : (isDraft) ? 'Draft' : 'Submitted';
                UPDATE cs;
            }
            
            
            
            //updating document records here
            if(documentIdsToBeUpdate.size() > 0){
                List<Document__c> docListToBeUpdate = new List<Document__c>();
                for(String docId : documentIdsToBeUpdate){
                    if(docId != NULL && Id.valueOf(docId).getSObjectType() == Document__c.SObjectType ){
                        Document__c doc = new Document__c(id = docId);
                        doc.Case__c = caseId;
                        docListToBeUpdate.add(doc);
                    }
                }
                if(docListToBeUpdate.size() > 0){
                    update docListToBeUpdate;
                }
            }
            //removing documents which are not attached
            if(documentIdsToBeRemove.size() > 0){
                List<Document__c> docToBeDelete = [SELECT id from Document__c where id in : documentIdsToBeRemove];
                if(docToBeDelete.size() > 0){
                    DELETE docToBeDelete;
                }
            }
            return caseId;
        } catch (Exception e) {
            system.debug('error at line number ==> ' + e.getLineNumber());
            throw new AuraHandledException(e.getMessage());
        }
    }
    public static case setApprovers(Case caseRecord) {
        User loggedInUser = [SELECT Id, ManagerId, Manager.ManagerId, UserRole.Name FROM User WHERE Id = :UserInfo.getUserId()];
        if(loggedInUser.ManagerId != NULL && loggedInUser.Manager.ManagerId != NULL){//loggedInUser.UserRole.Name == 'CRM') {
            /* User manager = [SELECT Id, ManagerId, UserRole.Name FROM User WHERE Id = :loggedInUser.ManagerId];
            if(manager.UserRole.Name == 'CRM Manager') {
                User crmHead = [SELECT Id, UserRole.Name FROM User WHERE Id = :manager.ManagerId]; */
                //if(crmHead.UserRole.Name == 'CRM Head') {
                    caseRecord.approver_1__c = loggedInUser.ManagerId;
                    caseRecord.approver_2__c = loggedInUser.Manager.ManagerId;
                    caseRecord.approval_level__c = 'Level 2';
                /* }else{
                    User crmHead2 = [SELECT Id FROM User WHERE Name = 'Dalia Reda' LIMIT 1];
                    caseRecord.approver_1__c = manager.Id;
                    caseRecord.approver_2__c = crmHead2.Id;
                    caseRecord.approval_level__c = 'Level 2';
                } */
            //}
        } else if(loggedInUser.ManagerId != NULL){//loggedInUser.UserRole.Name == 'CRM Manager' || loggedInUser.UserRole.Name != 'CRM') {
            //User crmHead = [SELECT Id FROM User WHERE Name = 'Dalia Reda' LIMIT 1];
            caseRecord.approver_1__c = loggedInUser.ManagerId;
            caseRecord.approval_level__c = 'Level 1';
        } else{
            User headOfCRMUser  = [SELECT Id, ManagerId,  Manager.ManagerId, UserRoleId FROM User WHERE Email =: Label.Head_of_CRM_Email LIMIT 1]; 
            caseRecord.approver_1__c = headOfCRMUser.Id;
            caseRecord.approval_level__c = 'Level 1';
        }
        
        // Update the case record
        return caseRecord;
    }
    public static void triggerCaseApprovalProcess(Id caseId){
        Approval.ProcessSubmitRequest AOPTApprovalProcess = new Approval.ProcessSubmitRequest();
        AOPTApprovalProcess.setComments('Payment Plan Changed');
        AOPTApprovalProcess.setObjectId(caseId);
        AOPTApprovalProcess.setSubmitterId(UserInfo.getUserId()); 
        AOPTApprovalProcess.setProcessDefinitionNameOrId('AOPT_Approval');
        if(!Test.isRunningTest()) Approval.ProcessResult result = Approval.process(AOPTApprovalProcess);
    }
    @AuraEnabled
    public static List<CRM_Mandatory_Document__mdt> getAOPTsDocumentsList(){
        try {
            List<CRM_Mandatory_Document__mdt> docList = [SELECT Id, MasterLabel, Support_Process__c, Document_Type__c, Is_Required__c, Buyer_Type__c, Label,
                                 Language
                                 FROM CRM_Mandatory_Document__mdt  where
                                 Support_Process__c = 'AOPT'];
            return docList.size() > 0 ? docList : null;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
    @AuraEnabled(cacheable=true)
    public static approvalAggregatedLineItems getAggregatedLineItems(String caseId){
        try {
            Id bookingId = [SELECT id,Sales_Booking__c from Case where Id =: caseId].Sales_Booking__c;
            approvalAggregatedLineItems approvalWrapper = new approvalAggregatedLineItems();
            approvalWrapper.originalAggregatedLineItems = getApprovalAggregatedPaymentLineItems(bookingId , true , caseId);
            approvalWrapper.revisedAggregatedLineItems = getApprovalAggregatedPaymentLineItems(bookingId , false , caseId);
            approvalWrapper.caseDetail = [SELECT id,CaseNumber, Status,Owner.Name,Origin from Case where id =: caseId];
            return approvalWrapper;

        } catch (Exception e) {
            system.debug('error at line number ==> ' + e.getLineNumber());
            throw new AuraHandledException(e.getMessage());
        }
    }
    @InvocableMethod(label='Activate Latest Payment Plan Version' description='Fetch the unit payment plan for each customer units which are under case units and activate the latest version of the payment plan and inactivate the currently active')
    public static void activateLatestPaymentPlanVersion(List<Id> caseIds) {
        Map<Id, Selected_Payment_Plan__c> customerUnitToPaymentPlanListMap = new Map<Id, Selected_Payment_Plan__c>();
        Map<Id, Selected_Payment_Plan__c> customerUnitToActivePaymentPlanListMap = new Map<Id, Selected_Payment_Plan__c>();
        List<Id> paymentPlanIds = new List<Id>();
        Map<Id,Id> previouslyActivePlanToCurrentlyActivePaymentPlanMap = new Map<Id,Id>();
        //List<Selected_Payment_Plan__c> latesetPaymentPlanList = new List<Selected_Payment_Plan__c>();
        Map<Id,List<Payment_Line_Item__c>> selectedPaymentPlanToPaymentTermMap = new Map<Id,List<Payment_Line_Item__c>>();

        List<Case_Unit__c> caseUnitList = [SELECT Case__c, Customer_Unit__c FROM Case_Unit__c WHERE Case__c IN :caseIds];
        Set<Id> customerUnitIdSet = new Set<Id>();
        List<Selected_Payment_Plan__c> paymentPlanListToUpdate = new List<Selected_Payment_Plan__c>();
        for (Case_Unit__c cuRec : caseUnitList) {
            customerUnitIdSet.add(cuRec.Customer_Unit__c);
        }
        system.debug('customerUnitIdSet ::::: '+ customerUnitIdSet);
        List<Selected_Payment_Plan__c> sppList = [SELECT Id, Version__c, Is_Active__c, Customer_Unit__c, Customer_Unit__r.Name 
                                                    FROM Selected_Payment_Plan__c 
                                                WHERE Version__c != NULL AND Customer_Unit__c IN :customerUnitIdSet Order By Customer_Unit__c, Version__c DESC];
        sppList.sort(new SelectedPaymentPlanComparator());
        system.debug('sppList ::::: '+ sppList);
        for(Selected_Payment_Plan__c sppRec : sppList){
            if(sppRec.Is_Active__c){
                if(!customerUnitToActivePaymentPlanListMap.containsKey(sppRec.Customer_Unit__c)){
                    customerUnitToActivePaymentPlanListMap.put(sppRec.Customer_Unit__c, sppRec);
                }
            }
            if(!customerUnitToPaymentPlanListMap.containsKey(sppRec.Customer_Unit__c)){
                customerUnitToPaymentPlanListMap.put(sppRec.Customer_Unit__c, sppRec);
            }
        }
        system.debug('customerUnitToActivePaymentPlanListMap ::::: '+ customerUnitToActivePaymentPlanListMap);
        system.debug('customerUnitToPaymentPlanListMap ::::: '+ customerUnitToPaymentPlanListMap);
        for(Id cuId : customerUnitIdSet){
            if(customerUnitToActivePaymentPlanListMap.get(cuId).Id != customerUnitToPaymentPlanListMap.get(cuId).Id){
                Selected_Payment_Plan__c activePaymentPlan = customerUnitToActivePaymentPlanListMap.get(cuId);
                activePaymentPlan.Is_Active__c = false;
                paymentPlanIds.add(activePaymentPlan.Id);
                Selected_Payment_Plan__c latestPaymentPlanVersion = customerUnitToPaymentPlanListMap.get(cuId);
                latestPaymentPlanVersion.Is_Active__c = true;
                paymentPlanIds.add(latestPaymentPlanVersion.Id);
                previouslyActivePlanToCurrentlyActivePaymentPlanMap.put(activePaymentPlan.Id, latestPaymentPlanVersion.Id); //Previously Active Selected Payment Plan TO Currently Active Payment plan map
                paymentPlanListToUpdate.add(activePaymentPlan);
                paymentPlanListToUpdate.add(latestPaymentPlanVersion);
            }
        }

        try{
            update paymentPlanListToUpdate;

            System.debug('paymentPlanIds ::::: '+ paymentPlanIds);
            List<Invoice__c> invoiceListToUpdate = new List<Invoice__c>();
            List<Payment_Line_Item__c> paymentTermList = [SELECT Id, Installment__c, Selected_Payment_Plan__c, Invoice_Generated__c,
                                                        Selected_Payment_Plan__r.Is_Active__c,
                                                        (SELECT Id, Customer_Unit__c, Payment_Term__c FROM Invoices__r WHERE Invoice_Status__c NOT IN ('Canceled'))
                                                        FROM Payment_Line_Item__c 
                                                        WHERE Selected_Payment_Plan__c IN :paymentPlanIds];                                
            //  List<Payment_Line_Item__c> paymentTermList = [SELECT Id, Installment__c, Selected_Payment_Plan__c, Invoice_Generated__c,
            //                                             Selected_Payment_Plan__r.Is_Active__c,
            //                                             (SELECT Id, Customer_Unit__c, Payment_Term__c FROM Invoices__r)
            //                                             FROM Payment_Line_Item__c 
            //                                             WHERE Selected_Payment_Plan__c IN :paymentPlanIds];    
            //                                             System.debug('paymentTermList ::::: '+ paymentTermList);
            System.debug('previouslyActivePlanToCurrentlyActivePaymentPlanMap ::::: '+ previouslyActivePlanToCurrentlyActivePaymentPlanMap);
            for(Payment_Line_Item__c ptRec : paymentTermList){
                System.debug('ptRec.Invoices__r ONE ::::: '+ ptRec.Invoices__r);
                //if(ptRec.Invoices__r.size() > 0){
                    System.debug('ptRec.Invoices__r TWO ::::: '+ ptRec.Invoices__r);
                    if(!selectedPaymentPlanToPaymentTermMap.containsKey(ptRec.Selected_Payment_Plan__c)){
                        selectedPaymentPlanToPaymentTermMap.put(ptRec.Selected_Payment_Plan__c, new List<Payment_Line_Item__c>());
                    } 
                    selectedPaymentPlanToPaymentTermMap.get(ptRec.Selected_Payment_Plan__c).add(ptRec);
                //}
            }

            for(Id sppRecId : previouslyActivePlanToCurrentlyActivePaymentPlanMap.keySet()){ //Looping Previously Active Selected Payment Plan
                if(selectedPaymentPlanToPaymentTermMap.get(sppRecId) != NULL){
                    Id newSelectedPaymentPlanId = previouslyActivePlanToCurrentlyActivePaymentPlanMap.get(sppRecId);
                    System.debug('newSelectedPaymentPlanId ::::: '+ newSelectedPaymentPlanId);
                    System.debug('selectedPaymentPlanToPaymentTermMap ::::: '+ selectedPaymentPlanToPaymentTermMap);
                    if(selectedPaymentPlanToPaymentTermMap.containsKey(sppRecId) && selectedPaymentPlanToPaymentTermMap.containsKey(newSelectedPaymentPlanId)){
                        for(Payment_Line_Item__c pliRecOld : selectedPaymentPlanToPaymentTermMap.get(sppRecId)){
                            System.debug('pliRecOld ::::: '+ pliRecOld);
                            for(Payment_Line_Item__c pliRecNew : selectedPaymentPlanToPaymentTermMap.get(newSelectedPaymentPlanId)){
                                System.debug('Inside Second FOR');
                                if(pliRecOld.Installment__c == pliRecNew.Installment__c){
                                    for(Invoice__c invRec : pliRecOld.Invoices__r){
                                        invRec.Payment_Term__c = pliRecNew.Id;
                                        invoiceListToUpdate.add(invRec);
                                    }
                                }
                            }
                        }
                    }
                }
            }

            update invoiceListToUpdate;

        } catch(Exception e){
            System.debug('e.getLineNumber ::::: '+ e.getLineNumber());
            Exception__c ex = new Exception__c(Message__c = e.getMessage());
            insert ex;
        }
    }
    public class SelectedPaymentPlanComparator implements Comparator<Selected_Payment_Plan__c> {
        public Integer compare(Selected_Payment_Plan__c spp1, Selected_Payment_Plan__c spp2) {
            // The return value of 0 indicates that both elements are equal.
            Integer returnValue = 0;
            
            if (spp1.Version__c == spp2.Version__c) {
                // Set return value to a negative value.
                returnValue = 0;
            } else if (spp1.Version__c < spp2.Version__c) {
                // Set return value to a negative value.
                returnValue = 1;
            } else if (spp1.Version__c > spp2.Version__c) {
                // Set return value to a positive value.
                returnValue = -1;
            }
            return returnValue;
        }
    }
    public class approvalAggregatedLineItems{
        @AuraEnabled public List<PaymentPlanModificationsController.scheduledPPForSelectedPaymentPlanWrapper> originalAggregatedLineItems{get;set;}
        @AuraEnabled public List<PaymentPlanModificationsController.scheduledPPForSelectedPaymentPlanWrapper> revisedAggregatedLineItems{get;set;}
        @AuraEnabled public case caseDetail{get;set;}
    }
    public class options{
        @AuraEnabled public String label{get;set;}
        @AuraEnabled public String value{get;set;}
        // Constructor
        public Options(String label, String value) {
            this.label = label;
            this.value = value;
        }
    }
    public class customerUnitsDetailWrapper{
        @AuraEnabled public Boolean isChecked{get;set;}
        @AuraEnabled public Customer_Unit__c customerUnit{get;set;}
        @AuraEnabled public Selected_Payment_Plan__c paymentPlan{get;set;}
    }
}