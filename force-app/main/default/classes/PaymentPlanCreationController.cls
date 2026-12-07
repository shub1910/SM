public class PaymentPlanCreationController {
    //Changes added by Arundhati on 25-Oct-2024 for payment plan creation button before inventory approval

    @AuraEnabled
    public static Map<String, Object> getInitValues(Id buildingId){
        Map<String, Object> result = new Map<String, Object>();
        try {
            List<Payment_Plan__c> dppaymentPlans = [SELECT Id, Name, DP_Plan__c FROM Payment_Plan__c WHERE Building__c = :buildingId AND DP_Plan__c = true];
            result.put('hasDPPlans', !dppaymentPlans.isEmpty());
            
            return result;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }


    @AuraEnabled
    public static list<Inventory__c> getAllInventoryForBuilding(String recordId){
        return [Select id,Name from Inventory__c where  Building__c=: recordId AND Approval_Status__c = 'Approved'];
        
    }
    @AuraEnabled
    public static list<Eligible_Discount__c> getEligibileDiscountForBuilding(String recordId){
        return [Select Id, Name, Discount__c, Discount__r.Name, Building__c from Eligible_Discount__c where  Building__c =: recordId];
        
    }
    //Changes added by Arundhati on 25-Oct-2024 for payment plan creation button before inventory approval
    @AuraEnabled(cacheable=true)
    public static List <customValueWrapper> pickListValueDynamically(sObject customObjInfo, string selectPicklistApi) {
        Schema.DescribeSObjectResult objDescribe = customObjInfo.getSObjectType().getDescribe();     
        map < String, Schema.SObjectField > customFieldMap = objDescribe.fields.getMap();      
        list < Schema.PicklistEntry > custPickValues = customFieldMap.get(selectPicklistApi).getDescribe().getPickListValues();
        list < customValueWrapper > customObjWrapper = new list < customValueWrapper > ();
        FOR (Schema.PicklistEntry myCustPick: custPickValues) {
            customValueWrapper selectOptionValueWrapper = new customValueWrapper();
            selectOptionValueWrapper.label = myCustPick.getLabel();
            selectOptionValueWrapper.value = myCustPick.getValue();
            customObjWrapper.add(selectOptionValueWrapper);
        }
        
        return customObjWrapper;
    }
    
    /* @AuraEnabled(cacheable = true)
public static Map<String, String> getPaymentEvents() {
Map<String, String> eventNames = new Map<String, String>();
for(Payment_Milestones__c paymentEvent : [SELECT Id, Name, Milestone_Event__c, Milestone_Event_Arabic__c 
FROM Payment_Milestones__c 
WHERE Active__c = true])
{
eventNames.put(paymentEvent.Name, paymentEvent.Id);
}

return eventNames;
}*/
    
    @AuraEnabled(cacheable = true)
    public static List<Payment_Milestones__c> getPaymentEvents(string duetype) {
        
        if(duetype==''){
            return [SELECT Id, Name, Milestone_Event__c, Milestone_Event_Arabic__c,Type__c 
                    FROM Payment_Milestones__c 
                    WHERE Active__c = true];
        }
        else{
            return  [SELECT Id, Name, Milestone_Event__c, Milestone_Event_Arabic__c 
                     FROM Payment_Milestones__c 
                     WHERE Active__c = true and Type__c =:duetype];
            
        }
    }
    
    @AuraEnabled(cacheable = true)
    public static Map<String, String> getArabicPaymentEvents() {
        Map<String, String> eventNames = new Map<String, String>();
        
        for(Payment_Milestones__c paymentEvent : [SELECT Id, Name, Milestone_Event__c, Milestone_Event_Arabic__c 
                                                  FROM Payment_Milestones__c 
                                                  WHERE Active__c = true])
        {
            eventNames.put(paymentEvent.Name, paymentEvent.Milestone_Event_Arabic__c);
        }
        
        system.debug('events'+eventNames);
        return eventNames;
    }
    
    @AuraEnabled
    public static void insertRecords(String paymentStructure, Payment_Plan__c paymentPlan, string monthlypaymentoption){
        try{
            List<Payment_Plan__c> paymentPlanListToUpsert = new List<Payment_Plan__c>();
            
            System.debug('paymentPlan ::::: '+ paymentPlan);
            System.debug('monthlypaymentoption ::::: '+ monthlypaymentoption);
            Map<String, Object> jsonData = (Map<String, Object>)JSON.deserializeUntyped(monthlypaymentoption);
            System.debug('jsonData Data ::::: '+ jsonData);
            MonthlyPaymentOptionWrapper wrapper = new MonthlyPaymentOptionWrapper();
            
            if(jsonData.containsKey('IsMonthlyIsntallmentPlan') && (Boolean)jsonData.get('IsMonthlyIsntallmentPlan')){
                wrapper.isMonthlyInstallmentPlan = (Boolean)jsonData.get('IsMonthlyIsntallmentPlan');
                wrapper.numberOfMonths = (string)jsonData.get('NumberOfMonths');
                wrapper.percentForMonthlyInstallment = (string)jsonData.get('PercentForMonthlyInstallment');
                //wrapper.isProceedDisabled = (Boolean)jsonData.get('IsProceedDisabled');
                System.debug('monthlypaymentoption Wrapper only ::::: '+ wrapper);
                if(wrapper.isMonthlyInstallmentPlan){
                    System.debug('paymentPlanList before insert 1 '+ paymentPlan);
                    paymentPlan.Monthly_Installments_Plan__c = wrapper.isMonthlyInstallmentPlan;
                    paymentPlan.Number_of_Months_for_Monthly_Installment__c = Integer.valueOf(wrapper.numberOfMonths);
                    paymentPlan.Percent_for_Monthly_Installments__c = Decimal.valueOf(wrapper.percentForMonthlyInstallment);
                }
            }

            if (paymentPlan.Building__c != null) {
                Building__c buildingRec = [ SELECT Id, Project__c FROM Building__c  WHERE Id = :paymentPlan.Building__c  LIMIT 1 ];
                if (buildingRec.Project__c != null) {
                    paymentPlan.Project__c = buildingRec.Project__c;
                }
            }
            

            if(paymentPlan.Default_Plan__c == true){
                List<Payment_Plan__c> paymentPlanList = [SELECT Id, Default_Plan__c, Building__c, Monthly_Installments_Plan__c, Number_of_Months_for_Monthly_Installment__c, Percent_for_Monthly_Installments__c FROM Payment_Plan__c WHERE Building__c =:paymentPlan.Building__c AND Default_Plan__c= true];
                System.debug('paymentPlanList ::::: '+ paymentPlanList);
                for(Payment_Plan__c pmtPlanRec : paymentPlanList){
                    System.debug('paymentPlanList before insert '+ pmtPlanRec);
                    pmtPlanRec.Default_Plan__c = false;
                    paymentPlanListToUpsert.add(pmtPlanRec);
                }
            }
            System.debug('paymentPlanListToUpsert ::::: '+ paymentPlanListToUpsert);
            /*if(wrapper.isMonthlyInstallmentPlan){
System.debug('paymentPlanList before insert 1 '+ paymentPlan);
paymentPlan.Monthly_Installments_Plan__c = wrapper.isMonthlyInstallmentPlan;
paymentPlan.Number_of_Months_for_Monthly_Installment__c = Integer.valueOf(wrapper.numberOfMonths);
paymentPlan.Percent_for_Monthly_Installments__c = Integer.valueOf(wrapper.percentForMonthlyInstallment);
}*/
            paymentPlan.Approval_Step_Status__c = 'In Progress';
            paymentPlanListToUpsert.add(paymentPlan);
            upsert paymentPlanListToUpsert;
            System.debug(paymentStructure);
            List<Payment_Schedule__c> listOfRecords = (List<Payment_Schedule__c>) JSON.deserialize(paymentStructure, List<Payment_Schedule__c>.class);
            System.debug(listOfRecords);
            List<Payment_Schedule__c> recsToInsert= new List<Payment_Schedule__c>();
            Set<String> milestoneEventNamesSet = new Set<String>();
            for (Payment_Schedule__c rec : listOfRecords) {
                milestoneEventNamesSet.add(rec.Milestone_Event__c);
            }
            System.debug(milestoneEventNamesSet);
            Map<String, Payment_Milestones__c> paymentMilestoneMap = new Map<String, Payment_Milestones__c>();
            for(Payment_Milestones__c paymentMilestoneRec : [SELECT Id, Name, Milestone_Event__c, Milestone_Event_Arabic__c 
                                                             FROM Payment_Milestones__c
                                                             WHERE Name IN: milestoneEventNamesSet]) 
            {
                paymentMilestoneMap.put(paymentMilestoneRec.Name, paymentMilestoneRec);
            }
            System.debug(paymentMilestoneMap);
            for (Payment_Schedule__c rec : listOfRecords) {
                Payment_Milestones__c milestonerec = paymentMilestoneMap.get(rec.Milestone_Event__c);
                if(!Test.isRunningTest()){
                    rec.Payment_Plan__c = paymentPlan.Id;
                }
                if(milestonerec != NULL){
                    rec.Payment_Milestone__c = milestonerec.Id;
                    rec.Milestone_Event__c = milestonerec.Milestone_Event__c;
                    rec.Milestone_Event_Arabic__c = milestonerec.Milestone_Event_Arabic__c;
                }
                System.debug('rec.Date__c: '+ rec.Date__c);
                recsToInsert.add(rec);
            }
            
            if (!recsToInsert.isEmpty()) {
                insert recsToInsert;
                System.debug('recsToInsert: '+ recsToInsert);
            }
        }catch(Exception e){
            system.debug('error at line number ==> ' + e.getLineNumber());
            throw new AuraHandledException(e.getMessage());
        }
    }
    
    // wrapper class 
    public with sharing class customValueWrapper {
        @auraEnabled public string label {GET;SET;}
        @auraEnabled public string value {GET;SET;}
    }
    
    // wrapper class 2
    public with sharing class monthlypaymentoptionWrapper {
        @AuraEnabled public Boolean isMonthlyInstallmentPlan {get; set;}
        @AuraEnabled public string numberOfMonths {get; set;}
        @AuraEnabled public string percentForMonthlyInstallment {get; set;}
        @AuraEnabled public Boolean isProceedDisabled {get; set;}
    }
    
    //mo
    @AuraEnabled(cacheable = true)
    public static List<Building__c> getBuildingDetails(List<string> buildingIds) {
        return [SELECT Id, Name FROM Building__c WHERE id in: buildingIds];
    }
    //mo end

    private static String getMapString(Map<String,Object> mapkey, String key){
        return (mapkey != null && mapkey.containsKey(key) && mapkey.get(key) != null) ? (String)mapkey.get(key) : null;
    }
    private static Object getBuildingValue(String fieldName, Map<String, Object> fieldMap) {
        if (fieldMap == null || String.isBlank(fieldName)) return null;
        return fieldMap.containsKey(fieldName) ? fieldMap.get(fieldName) : null;
    }
    
    
    
    //mo
    @AuraEnabled
    public static void insertRecordsMultipleBuildings(String paymentStructure, Payment_Plan__c paymentPlan, string monthlypaymentoption , List<String> buildingIds,Map<String, Map<String, Object>> buildingMap){
        try{
            List<Payment_Plan__c> paymentPlanListToUpsert = new List<Payment_Plan__c>();
            
            System.debug('paymentPlan ::::: '+ paymentPlan);
            System.debug('monthlypaymentoption ::::: '+ monthlypaymentoption);
            Map<String, Object> jsonData = (Map<String, Object>)JSON.deserializeUntyped(monthlypaymentoption);
            System.debug('jsonData Data ::::: '+ jsonData);
            MonthlyPaymentOptionWrapper wrapper = new MonthlyPaymentOptionWrapper();
            
            if(jsonData.containsKey('IsMonthlyIsntallmentPlan') && (Boolean)jsonData.get('IsMonthlyIsntallmentPlan')){
                wrapper.isMonthlyInstallmentPlan = (Boolean)jsonData.get('IsMonthlyIsntallmentPlan');
                wrapper.numberOfMonths = (string)jsonData.get('NumberOfMonths');
                wrapper.percentForMonthlyInstallment = (string)jsonData.get('PercentForMonthlyInstallment');
                //wrapper.isProceedDisabled = (Boolean)jsonData.get('IsProceedDisabled');
                System.debug('monthlypaymentoption Wrapper only ::::: '+ wrapper);
                if(wrapper.isMonthlyInstallmentPlan){
                    System.debug('paymentPlanList before insert 1 '+ paymentPlan);
                    paymentPlan.Monthly_Installments_Plan__c = wrapper.isMonthlyInstallmentPlan;
                    paymentPlan.Number_of_Months_for_Monthly_Installment__c = Integer.valueOf(wrapper.numberOfMonths);
                    paymentPlan.Percent_for_Monthly_Installments__c = Decimal.valueOf(wrapper.percentForMonthlyInstallment);
                }
                
            }

            
            if(paymentPlan.Default_Plan__c == true){
                List<Payment_Plan__c> paymentPlanList = [SELECT Id, Default_Plan__c, Building__c, Monthly_Installments_Plan__c, Number_of_Months_for_Monthly_Installment__c, Percent_for_Monthly_Installments__c FROM Payment_Plan__c WHERE Building__c =:paymentPlan.Building__c AND Default_Plan__c= true];
                System.debug('paymentPlanList ::::: '+ paymentPlanList);
                for(Payment_Plan__c pmtPlanRec : paymentPlanList){
                    System.debug('paymentPlanList before insert '+ pmtPlanRec);
                    pmtPlanRec.Default_Plan__c = false;
                    paymentPlanListToUpsert.add(pmtPlanRec);
                }
            }
            System.debug('paymentPlanListToUpsert ::::: '+ paymentPlanListToUpsert);
            Map<Id, Building__c> buildingProjectMap = new Map<Id, Building__c>();
            if(!buildingIds.isEmpty()) {
                buildingProjectMap = new Map<Id, Building__c>([SELECT Id, Project__c FROM Building__c WHERE Id IN :buildingIds]); 
            }
                        
            //mo new multiple building logic
            Payment_Plan__c tempPaymentPlan = new Payment_Plan__c();
            tempPaymentPlan = paymentPlan;
            for(String buildId : buildingIds){

                Map<String, Object> fieldMap = buildingMap != null && buildingMap.containsKey(buildId)  ? buildingMap.get(buildId)  : null;
                tempPaymentPlan.Marketing_Name__c = (String) getBuildingValue('Marketing_Name__c', fieldMap);
                tempPaymentPlan.Marketing_Description__c = (String) getBuildingValue('Marketing_Description__c', fieldMap);

                
                tempPaymentPlan.Project__c = buildingProjectMap.containsKey(buildId) ? buildingProjectMap.get(buildId).Project__c : null;
                tempPaymentPlan.Building__c = buildId;
                tempPaymentPlan.Bypass_Approval__c = true;
                tempPaymentPlan.Approval_Step_Status__c = 'In Progress';
                paymentPlanListToUpsert.add(tempPaymentPlan);
                tempPaymentPlan = paymentPlan.clone();
            }
            //paymentPlanListToUpsert.add(paymentPlan);
            System.debug('paymentPlanListToUpsert ::::: '+ paymentPlanListToUpsert);
            //mo end
            upsert paymentPlanListToUpsert;
            System.debug(paymentStructure);
            List<Payment_Schedule__c> listOfRecords = (List<Payment_Schedule__c>) JSON.deserialize(paymentStructure, List<Payment_Schedule__c>.class);
            System.debug(listOfRecords);
            List<Payment_Schedule__c> recsToInsert= new List<Payment_Schedule__c>();
            Set<String> milestoneEventNamesSet = new Set<String>();
            for (Payment_Schedule__c rec : listOfRecords) {
                milestoneEventNamesSet.add(rec.Milestone_Event__c);
            }
            System.debug(milestoneEventNamesSet);
            Map<String, Payment_Milestones__c> paymentMilestoneMap = new Map<String, Payment_Milestones__c>();
            for(Payment_Milestones__c paymentMilestoneRec : [SELECT Id, Name, Milestone_Event__c, Milestone_Event_Arabic__c 
                                                             FROM Payment_Milestones__c
                                                             WHERE Name IN: milestoneEventNamesSet]) 
            {
                paymentMilestoneMap.put(paymentMilestoneRec.Name, paymentMilestoneRec);
            }
            System.debug(paymentMilestoneMap);

            for(Payment_Plan__c paymentPlanInserted : paymentPlanListToUpsert){
                for (Payment_Schedule__c rec1 : listOfRecords) {
                    Payment_Schedule__c rec = rec1.clone();
                    Payment_Milestones__c milestonerec = paymentMilestoneMap.get(rec.Milestone_Event__c);
                    if(!Test.isRunningTest()){
                        rec.Payment_Plan__c = paymentPlanInserted.Id;
                    }
                    if(milestonerec != NULL){
                        rec.Payment_Milestone__c = milestonerec.Id;
                        rec.Milestone_Event__c = milestonerec.Milestone_Event__c;
                        rec.Milestone_Event_Arabic__c = milestonerec.Milestone_Event_Arabic__c;
                    }
                    System.debug('rec.Date__c: '+ rec.Date__c);
                    recsToInsert.add(rec);
                }
            }
            
            if (!recsToInsert.isEmpty()) {
                insert recsToInsert;
                System.debug('recsToInsert: '+ recsToInsert);
            }
        }catch(Exception e){
            system.debug('error at line number ==> ' + e.getLineNumber());
            throw new AuraHandledException(e.getMessage());
        }
    }


    //mo end
    @AuraEnabled(cacheable=true)
    public static List<Payment_Plan__c> returnAllInProgressPaymentPlan(){
        return [SELECT id, name, DP_Plan__c, Building__r.Name, Approval_Step_Status__c, CreatedDate, CreatedBy.Name FROM Payment_Plan__c WHERE Approval_Step_Status__c = 'In Progress'];
    }

    @AuraEnabled
    public static String submitRecordsForApproval(List<String> recordIds){
        List<Approval.ProcessSubmitRequest> approvalRequests = new List<Approval.ProcessSubmitRequest>();

        for (String recId : recordIds) {
            Approval.ProcessSubmitRequest req = new Approval.ProcessSubmitRequest();
            req.setObjectId(recId);
            approvalRequests.add(req);
        }

        if (!approvalRequests.isEmpty()) {
            List<Approval.ProcessResult> results = Approval.process(approvalRequests);

            for (Approval.ProcessResult result : results) {
                if (result.isSuccess()) {
                    System.debug('Successfully submitted record: ' + result.getInstanceId());
                    return 'SUCCESS';
                } else {
                    System.debug('Failed to submit record. Error: ' + result.getErrors()[0].getMessage());
                    return result.getErrors()[0].getMessage();
                }
            }
        } else {
            System.debug('No records qualified for submission.');
        }

        return 'NULL';
    }

}