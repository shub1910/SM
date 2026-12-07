/********************************************************************************
 * Class Name   : PaymentPlanTrigger
 * Created date : 15-10-2025
 * Created by   : Adarsh Puthalath
 * Description  : Trigger for Payment_Plan__c object
 * 
 * Version  | Modified Date | Modified By      |  Description
 * ------------------------------------------------------------------------------
 * 1.1      | 15-10-2025    | Adarsh Puthalath | Added for Field History Tracking
 *************************************************************************************/

trigger PaymentPlanTrigger on Payment_Plan__c (before Update, after insert, after update) {

    //For trigger bypass
    if(PaymentPlanTriggerHandler.byPassPaymentPlanTrigger) {
        return;
    }   

    // if(trigger.isInsert){
    //     if(trigger.isAfter){
    //         FieldTrackingHandler.logChanges(Trigger.New, Trigger.oldMap); //v1.1
    //     }
    // }

if(trigger.isUpdate){
        if(trigger.isBefore){
            PaymentPlanTriggerHandler.getPaymentPlanRejectionComments(trigger.new,trigger.oldMap);
        }

        // if(trigger.isAfter){
        //     FieldTrackingHandler.logChanges(Trigger.New, Trigger.oldMap); //v1.1
        // }
    }
   
}