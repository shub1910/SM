public without sharing class OtherChargesPaymentPlanController {
    
    @AuraEnabled(cacheable=true)
    public static List <customValueWrapper> pickListValueDynamically(sObject customObjInfo, string selectPicklistApi) {
        Schema.DescribeSObjectResult objDescribe = customObjInfo.getSObjectType().getDescribe();     
        map < String, Schema.SObjectField > customFieldMap = objDescribe.fields.getMap();      
        list <Schema.PicklistEntry> custPickValues = customFieldMap.get(selectPicklistApi).getDescribe().getPickListValues();
        list <customValueWrapper> customObjWrapper = new list <customValueWrapper>();
        FOR (Schema.PicklistEntry myCustPick: custPickValues) {
            customValueWrapper selectOptionValueWrapper = new customValueWrapper();
            selectOptionValueWrapper.label = myCustPick.getLabel();
            selectOptionValueWrapper.value = myCustPick.getValue();
            customObjWrapper.add(selectOptionValueWrapper);
        }
        
        return customObjWrapper;
    }
    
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
    public static void insertRecords(String paymentStructure, Other_Charges_Payment_Plan__c  paymentPlan, string monthlypaymentoption){
        try{
            List<Other_Charges_Payment_Plan__c > paymentPlanListToUpsert = new List<Other_Charges_Payment_Plan__c >();
            
            System.debug('paymentPlan ::::: '+ paymentPlan);
            System.debug('monthlypaymentoption ::::: '+ monthlypaymentoption);
            Map<String, Object> jsonData = (Map<String, Object>)JSON.deserializeUntyped(monthlypaymentoption);
            System.debug('jsonData Data ::::: '+ jsonData);
            MonthlyPaymentOptionWrapper wrapper = new MonthlyPaymentOptionWrapper();
            
            if(jsonData.containsKey('IsMonthlyIsntallmentPlan') && (Boolean)jsonData.get('IsMonthlyIsntallmentPlan')){
                wrapper.isMonthlyInstallmentPlan = (Boolean)jsonData.get('IsMonthlyIsntallmentPlan');
                wrapper.numberOfMonths = (string)jsonData.get('NumberOfMonths');
                wrapper.percentForMonthlyInstallment = (string)jsonData.get('PercentForMonthlyInstallment');
                System.debug('monthlypaymentoption Wrapper only ::::: '+ wrapper);
                if(wrapper.isMonthlyInstallmentPlan){
                    System.debug('paymentPlanList before insert 1 '+ paymentPlan);
                    //paymentPlan.Number_of_Months_for_Monthly_Installment__c = Integer.valueOf(wrapper.numberOfMonths);
                    //paymentPlan.Percent_for_Monthly_Installments__c = Integer.valueOf(wrapper.percentForMonthlyInstallment);
                }
            }
            
            if(paymentPlan.Default_Plan__c == true){
                system.debug('paymentPlan.Building__c '+paymentPlan.Other_Charge__c );
                List<Other_Charges_Payment_Plan__c > paymentPlanList = [SELECT Id, Default_Plan__c 
                                                                        FROM Other_Charges_Payment_Plan__c  
                                                                        WHERE Other_Charge__c =:paymentPlan.Other_Charge__c 
                                                                        AND Default_Plan__c= true];
                System.debug('paymentPlanList ::::: '+ paymentPlanList);
                for(Other_Charges_Payment_Plan__c  pmtPlanRec : paymentPlanList){
                    System.debug('paymentPlanList before insert '+ pmtPlanRec);
                    pmtPlanRec.Default_Plan__c = false;
                    paymentPlanListToUpsert.add(pmtPlanRec);
                }
            }
            System.debug('paymentPlanListToUpsert ::::: '+ paymentPlanListToUpsert);
            paymentPlanListToUpsert.add(paymentPlan);
            if(!Test.isRunningTest()) upsert paymentPlanListToUpsert;
            System.debug(paymentStructure);
            List<Other_Charges_Payment_Schedule__c > listOfRecords = (List<Other_Charges_Payment_Schedule__c >) JSON.deserialize(paymentStructure, List<Other_Charges_Payment_Schedule__c >.class);
            System.debug(listOfRecords);
            List<Other_Charges_Payment_Schedule__c > recsToInsert= new List<Other_Charges_Payment_Schedule__c >();
            Set<String> milestoneEventNamesSet = new Set<String>();
            for (Other_Charges_Payment_Schedule__c  rec : listOfRecords) {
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
            for (Other_Charges_Payment_Schedule__c  rec : listOfRecords) {
                Payment_Milestones__c milestonerec = paymentMilestoneMap.get(rec.Milestone_Event__c);
                if(!Test.isRunningTest()){
                    rec.Other_Charges_Payment_Plan__c = paymentPlan.Id;
                }
                if(milestonerec != NULL){
                    rec.Payment_Milestone__c = milestonerec.Id;
                    rec.Milestone_Event__c = milestonerec.Milestone_Event__c;
                    rec.Milestone_Event_Arabic__c = milestonerec.Milestone_Event_Arabic__c;
                }
                recsToInsert.add(rec);
            }
            
            if (!recsToInsert.isEmpty()) {
                insert recsToInsert;
            }
        }catch(Exception e){
            system.debug('error at line number ==> ' + e.getLineNumber());
            system.debug('error at line number ==> ' + e.getMessage());
        }
    }
    
    public with sharing class customValueWrapper {
        @auraEnabled public string label {GET;SET;}
        @auraEnabled public string value {GET;SET;}
    }
    
    public with sharing class monthlypaymentoptionWrapper {
        @AuraEnabled public Boolean isMonthlyInstallmentPlan {get; set;}
        @AuraEnabled public string numberOfMonths {get; set;}
        @AuraEnabled public string percentForMonthlyInstallment {get; set;}
        @AuraEnabled public Boolean isProceedDisabled {get; set;}
    }
    
    
}