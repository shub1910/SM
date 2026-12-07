public class MarkMilestoneCompleteLwcController { 
    
    @AuraEnabled(cacheable = true)
    public static List<Payment_Plan__c> getProjectPlans(Id buildingId) {
        return([SELECT Id, Name FROM Payment_Plan__c WHERE Building__c =: buildingId]);
    }
    
    @AuraEnabled
    public static List<Payment_Schedule__c> getPaymentScheduleForPaymentPlan(String projectPlanId) {
        /*return([SELECT Id, Name, Date__c, Milestone_Event__c,Payment_Milestone__r.Name, Payment_Milestone__r.Type__c 
                FROM Payment_Schedule__c 
                WHERE Payment_Plan__c =: projectPlanId AND  Payment_Milestone__r.Type__c ='Construction Based']);*/
        
        return([SELECT Id, Name, Date__c, Milestone_Event__c ,Payment_Milestone__c,Payment_Milestone__r.Name,Payment_Milestone__r.Milestone_Event__c, Payment_Milestone__r.Type__c,Due_Type__c,Payment_Plan__c
                FROM Payment_Schedule__c 
                WHERE Payment_Plan__c =: projectPlanId and Payment_Milestone__r.Type__c ='Construction Based']);
    }
    /* 
    Created By  : Rahul Salunke
    Date        : 15/7/24
    Desc        : fetching all the construction based unit milestones to update the datea
    */
    @AuraEnabled
    public static List<Payment_Schedule__c> getUniqueMilestonesForTheBuilding(String buildingId){
        try {
            List<Payment_Schedule__c> paymentScheduleList = [SELECT id,Payment_Milestone__c,Payment_Milestone__r.Milestone_Event__c,Payment_Milestone__r.Type__c,  Payment_Plan__r.Building__c,Payment_Plan__r.Active__c,Date__c
                                                            from Payment_Schedule__c 
                                                             where Payment_Plan__r.Building__c =: buildingId 
                                                             AND Payment_Plan__r.Active__c = true 
                                                             AND Payment_Milestone__r.Type__c = 'Construction Based'];
            return paymentScheduleList.size() > 0 ? paymentScheduleList : null;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
    
    @AuraEnabled
    public static List<Other_Charges_Payment_Schedule__c> getUniqueMilestonesForTheProject(String buildingId){
        try {
            string projectId = [SELECT Id,Project__c FROM Building__c WHERE Id =: buildingId].Project__c;
            list<Other_Charges_Payment_Schedule__c> paymentScheduleList = [SELECT Id,Payment_Milestone__c,Payment_Milestone__r.Milestone_Event__c,Payment_Milestone__r.Type__c,Other_Charges_Payment_Plan__c,
                                                                           Other_Charges_Payment_Plan__r.Active__c, Other_Charges_Payment_Plan__r.Project__c
                                                                           FROM Other_Charges_Payment_Schedule__c 
                                                                           WHERE Other_Charges_Payment_Plan__r.Other_Charge__r.Project__c = : projectId 
                                                                           AND Other_Charges_Payment_Plan__r.Active__c = true 
                                                                           AND Payment_Milestone__r.Type__c = 'Construction Based'];
            
            return paymentScheduleList.size() > 0 ? paymentScheduleList : null;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
    
    @AuraEnabled
    public static String updatePaymentSchedules(List<Payment_Schedule__c> paymentSchedules , String buildingId,list<Other_Charges_Payment_Schedule__c> otherChargePaymentSchedules){
        try {
            System.debug('paymentSchedules ==> ' + paymentSchedules);
            Map<Id,Date> milestoneIdCompDate = new Map<Id,Date>();
            List<Payment_Line_Item__c> listOfPayLineItemsToBeUpdate = new List<Payment_Line_Item__c>();
            for(Payment_Schedule__c paySchedule : paymentSchedules){
                if(!milestoneIdCompDate.containsKey(paySchedule.Payment_Milestone__c)){
                    milestoneIdCompDate.put(paySchedule.Payment_Milestone__c, paySchedule.Date__c);
                }
            }
            for(Payment_Line_Item__c paymentLineItems :   [SELECT Id, Installment__c,Milestone__c, Milestone__r.Type__c, Milestone__r.Name, Milestone__r.Milestone_Event__c,Payment_Date__c,Selected_Payment_Plan__r.Payment_Plan__r.Building__c,
                                                            Selected_Payment_Plan__c, Selected_Payment_Plan__r.Payment_Plan__c
                                                            FROM Payment_Line_Item__c where Milestone__r.Type__c ='Construction Based' 
                                                            AND Selected_Payment_Plan__r.Payment_Plan__r.Building__c  =: buildingId]){

                if(milestoneIdCompDate.containsKey(paymentLineItems.Milestone__c)){
                    paymentLineItems.Payment_Date__c = milestoneIdCompDate.get(paymentLineItems.Milestone__c);
                    listOfPayLineItemsToBeUpdate.add(paymentLineItems);
                }
            }
            
            if(paymentSchedules.size() > 0){
                UPDATE paymentSchedules;
            }
            system.debug('otherChargePaymentSchedules > '+otherChargePaymentSchedules);
            system.debug('otherChargePaymentSchedules size '+otherChargePaymentSchedules.size());
            if(listOfPayLineItemsToBeUpdate.size() > 0){
                UPDATE listOfPayLineItemsToBeUpdate;
            }
            if(otherChargePaymentSchedules.size() > 0){
                update otherChargePaymentSchedules;
            }
            
            set<Id> otIds = new set<Id>();
            map<string, date> planToDateMap = new map<string, date>();
            for(Other_Charges_Payment_Schedule__c oc :[SELECT ID,Payment_Milestone__c ,Date__c,Other_Charges_Payment_Plan__r.Other_Charge__c FROM Other_Charges_Payment_Schedule__c WHERE Id IN : otherChargePaymentSchedules]){
                otIds.add(oc.Other_Charges_Payment_Plan__r.Other_Charge__c);
                planToDateMap.put(oc.Payment_Milestone__c,oc.Date__c);
                
            }
            list<Additional_Charge_Line_Item__c> adList = new list<Additional_Charge_Line_Item__c>(); 
            for(Additional_Charge_Line_Item__c ad : [SELECT Id,Payment_Milestone_ID__c,Payment_Date__c,Due_Type__c FROM Additional_Charge_Line_Item__c WHERE Additional_Charges__r.Other_Charge__c IN :otIds AND Payment_Milestone_ID__c IN :planToDateMap.keyset() AND Due_Type__c = 'Construction Based' ]){
                if(planToDateMap.containsKey(ad.Payment_Milestone_ID__c)){
                    ad.Payment_Date__c  = planToDateMap.get(ad.Payment_Milestone_ID__c);
                    adList.add(ad);
                }
            }
            
            if(!adList.isEmpty()){
                update adList;
            }
            
            return 'success';
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
    @AuraEnabled
    public static void updatePaymentSchedulesDate(List<Payment_Schedule__c> lstPaymentSchedule, String projectPlanId){
        //System.debug('Check Id '+buildingId);
        List<Payment_Line_Item__c> paymentTermsListToUpdate = new List<Payment_Line_Item__c>();
        Set<Id> paymentScheduleIdSet = new Set<Id>();
        Map<Id,String> milestoneIdCompDate = new Map<Id,String>();
        //Id projectId = [Select Id, Project__c from Building__c where Id = :buildingId limit 1][0].Project__c;
        if(lstPaymentSchedule != null && lstPaymentSchedule.size() > 0){
            System.debug(lstPaymentSchedule.size());
            try{
                update lstPaymentSchedule;
            }catch(exception e){
            	throw new AuraHandledException(e.getMessage());
            }
            
            for(Payment_Schedule__c ps: lstPaymentSchedule){
                paymentScheduleIdSet.add(ps.Id);
                //milestoneIdCompDate.put(ps.Payment_Milestone__c, String.valueOf(ps.Date__c));
            }
            for(Payment_Schedule__c ps : [SELECT Id, Name, Date__c,Payment_Milestone__r.Name, Payment_Milestone__c
                                          FROM Payment_Schedule__c WHERE Id in: paymentScheduleIdSet]){
                milestoneIdCompDate.put(ps.Payment_Milestone__c, String.valueOf(ps.Date__c));                               
            }
            List<Payment_Line_Item__c> paymentTermsList = [SELECT Id, Installment__c, Payment_Date__c,Milestone__c, Milestone__r.Type__c, Milestone__r.Name, 
                                                           Selected_Payment_Plan__c, Selected_Payment_Plan__r.Payment_Plan__c
                                                           FROM Payment_Line_Item__c where Milestone__r.Type__c ='Construction Based' 
                                                           and Selected_Payment_Plan__r.Payment_Plan__c =: projectPlanId];
            if(paymentTermsList.size()>0){
                for(Payment_Line_Item__c pt: paymentTermsList){
                    if(milestoneIdCompDate.containsKey(pt.Milestone__c)){
                        pt.Payment_Date__c = Date.valueOf(milestoneIdCompDate.get(pt.Milestone__c));
                        paymentTermsListToUpdate.add(pt);
                    }      
                }
                if(paymentTermsListToUpdate.size()>0){
                    update paymentTermsListToUpdate;
                }
                
            }
         }
        
    }
   
}