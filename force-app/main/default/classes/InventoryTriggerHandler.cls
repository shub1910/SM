/********************************************************************************
 * Class Name   : InventoryTriggerHandler
 * Created date : 
 * Created by   : 
 * Description  : Trigger handler for Inventory__c object
 * 
 * Version  | Modified Date | Modified By      |  Description
 * ------------------------------------------------------------------------------
 * 1.1      | 15-10-2025    | Adarsh Puthalath | for by passing the trigger
 *************************************************************************************/
public without sharing class InventoryTriggerHandler {
    
    public static boolean checkFlag=true;
    public static Boolean byPassInventoryTrigger = false; //v1.1
        
    public static void getApprovalCommentOnUpdate(list<Inventory__c> inventList, Map<Id,Inventory__c> inventOldMap){
        
        set<id> inventIds= new set<id>();
        Map<Id,Inventory__c> inventCommentsMap= new Map<Id,Inventory__c>();
        for(Inventory__c inv:inventList){
            //Adarsh - 19/01/2025 - Inventory status change approval Earlier if logic | if(((inventOldMap.get(inv.Id).Approval_Check__c !=inv.Approval_Check__c)&& inv.Approval_Check__c==true) || ((inventOldMap.get(inv.id).Inventory_Status__c!=inv.Inventory_Status__c)&& (inv.Inventory_Status__c == 'Restricted' ||inv.Inventory_Status__c == 'Available')) ||(inventOldMap.get(inv.id).Unit_Price_Number__c!=inv.Unit_Price_Number__c && inv.Unit_Price_Number__c > 0) ){
            if(((inventOldMap.get(inv.Id).Approval_Check__c !=inv.Approval_Check__c)&& inv.Approval_Check__c==true) || 
                ((inventOldMap.get(inv.id).Inventory_Status__c!=inv.Inventory_Status__c) && (inv.Inventory_Status__c == 'Restricted' || inv.Inventory_Status__c == 'Available')) || 
                (inventOldMap.get(inv.id).Unit_Price_Number__c!=inv.Unit_Price_Number__c && inv.Unit_Price_Number__c > 0) || 
                (inventOldMap.get(inv.id).Inventory_Status_To_Be_Updated__c != inv.Inventory_Status_To_Be_Updated__c && inv.Inventory_Status_To_Be_Updated__c == null) 
            ){
                inventIds.add(inv.Id);
                inventCommentsMap.put(inv.Id, inv); //Adarsh
            }
        } 
        Map<Id, String> inventoryRejectionCommentsMap = new Map<Id, String>();
        if (!inventIds.isEmpty()) {
            List<ProcessInstance> processInstances = [SELECT Id, TargetObjectId, (SELECT Id, StepStatus, Comments FROM Steps WHERE StepStatus = 'Rejected') 
                                                      FROM ProcessInstance WHERE TargetObjectId IN :inventIds ORDER BY CreatedDate DESC limit 1];
            
            for (ProcessInstance pi : processInstances) {
                Inventory__c invObj = inventCommentsMap.get(pi.TargetObjectId);//Adarsh
                String existRejComments = invObj.Rejection_Due_To__c != null ? invObj.Rejection_Due_To__c + '\n' : '';//Adarsh
                String rejectionComments = '';
                for (ProcessInstanceStep step : pi.Steps) {
                    if (step.Comments != null) {
                        rejectionComments = invObj.Approval_Process_For__c != null ? invObj.Approval_Process_For__c + ' : ' : '';//Adarsh
                        rejectionComments += step.Comments; //Adarsh
                        break;
                    }
                }
                if (!String.isBlank(rejectionComments) && !existRejComments.contains(rejectionComments)) {
                    existRejComments += rejectionComments;
                    inventoryRejectionCommentsMap.put(pi.TargetObjectId, existRejComments);
                }
            }
        }
        
        for (Inventory__c inv : inventList) {
            if (inventoryRejectionCommentsMap.containsKey(inv.Id)) {
                inv.Rejection_Due_To__c = inventoryRejectionCommentsMap.get(inv.Id);
            }
            inv.Approval_Check__c = false;
        }
        
        system.debug('Updated Inventory List: ' + inventList);
    }

    public static void handleRejectionReset(List<Inventory__c> newList, Map<Id, Inventory__c> oldMap) {
        Set<Id> changedIds = new Set<Id>();
        
        for (Inventory__c rec : newList) {
            if (oldMap.get(rec.Id).IS_REJECTION_EVENT__c == false && rec.IS_REJECTION_EVENT__c == true) {
                changedIds.add(rec.Id);
            }
            
        }
        
        if (!changedIds.isEmpty()) {
            handleRejectionEvent(changedIds);
        }
    }

    public static void handlePriceRejectEvnet(List<Record_Trigger_Event__e> events) {
        Set<Id> inventoryIds = new Set<Id>();

        for (Record_Trigger_Event__e evt : events) {

            if ( String.isNotBlank(evt.Set_of_Ids__c)) {
                for (String idStr : evt.Set_of_Ids__c.split(',')) {
                    inventoryIds.add((Id) idStr.trim());
                }
            }
        }
        if (!inventoryIds.isEmpty()) {

            InventoryTriggerHandler.byPassInventoryTrigger = true;
            try {
                List<Inventory__c> updates = new List<Inventory__c>();
                for (Id invId : inventoryIds) {
                    updates.add(new Inventory__c(Id = invId, IS_REJECTION_EVENT__c = false));
                }
                update updates;
            } finally {
                InventoryTriggerHandler.byPassInventoryTrigger = false;
            }

        }
    }

    
    public static void handleRejectionEvent(Set<Id> inventoryIds) {
        if (inventoryIds.isEmpty()) return;
    
        List<String> idStrings = new List<String>();
        for (Id invId : inventoryIds) {
            idStrings.add(String.valueOf(invId));
        }
    
        String idString = String.join(idStrings, ',');
    
        Record_Trigger_Event__e evt = new Record_Trigger_Event__e(
            Type__c = 'INVENTORY_REJECTION_RESET',
            Set_of_Ids__c = idString
        );
    
        EventBus.publish(new List<Record_Trigger_Event__e>{ evt });
    }
    
    
    public static void validateInvetory(List<Inventory__c> newList, Map<Id, Inventory__c> oldMap) {
        for (Inventory__c inv : newList) {
            if (oldMap.get(inv.Id).IS_REJECTION_EVENT__c == true && inv.IS_REJECTION_EVENT__c == true) {
                inv.addError(Constants.REJECTION_EVENT_ERROR);
            }
        }
    }
    

    
    public static void sendApproverEmail(List<Inventory__c> newList, Map<Id, Inventory__c> oldMap) {
        Set<Id> invIds = new Set<Id>();
        for (Inventory__c inv : newList) {
            Inventory__c oldInv = oldMap.get(inv.Id);
            if (inv.Approval_Status_with_Profile__c != oldInv.Approval_Status_with_Profile__c) {
                invIds.add(inv.Id);
            }
        }
        System.debug('invIds ' + invIds);
        
        if (!invIds.isEmpty()) {
            System.enqueueJob(new InventoryApprovalEmailJob(invIds));
        }
    }  
    
    public static void handleInventorySyncToPropertyMaster() {
        if(trigger.isInsert && !Test.isRunningTest()) {
            IntegrationService.handleIntegrations('PropertyMaster_Callout', Trigger.New);
        }
        if(trigger.isUpdate){
            Set<Inventory__c> InventorySet = new Set<Inventory__c>();
            for(Inventory__c inv :(List<Inventory__c>) Trigger.New) {
                Inventory__c newRec = inv;
                Inventory__c oldRec = (Inventory__c)Trigger.oldMap.get(inv.Id);
                for(Schema.FieldSetMember f : SObjectType.Inventory__c.FieldSets.Sync_To_Oracle_On_Update.getFields()) {
                    if(inv.get(f.getFieldPath()) != oldRec.get(f.getFieldPath())) {
                        InventorySet.add(inv);
                    } 
                }
                
                if(newRec.Sync_To_Oracle__c == true && oldRec.Sync_To_Oracle__c == false) {
                    InventorySet.add(inv);
                }
            }
            
            if( InventorySet.size() > 0 && !Test.isRunningTest()) {
               IntegrationService.handleIntegrations('PropertyMaster_Callout', new List<Inventory__c> (InventorySet));
            }
        }
    }

    public static void checkUnvoidedSBStatus(Map<Id, Inventory__c> inventOldMap, List<Inventory__c> inventoryList, Map<Id, Inventory__c> inventoryMap) {
        Map<Id, List<dfsle__EnvelopeStatus__c>> inventoryWithEnvelopeStatus = new Map<Id, List<dfsle__EnvelopeStatus__c>>();
        Map<Id, dfsle__EnvelopeStatus__c> envelopeStatus = new Map <Id, dfsle__EnvelopeStatus__c> ([SELECT Id, dfsle__Status__c, dfsle__SourceId__c, Customer_unit__c, Customer_unit__r.Sales_Booking__r.Name, Customer_unit__r.Inventory__c, dfsle__EmailSubject__c FROM dfsle__EnvelopeStatus__c WHERE Customer_unit__r.Inventory__c IN :inventoryMap.keySet()]);
        if(!envelopeStatus.keyset().isEmpty()) {
            for(dfsle__EnvelopeStatus__c es :envelopeStatus.values()) {
                if(inventoryWithEnvelopeStatus.containsKey(es.Customer_unit__r.Inventory__c)) {
                    List<dfsle__EnvelopeStatus__c> tempEnvStatus = inventoryWithEnvelopeStatus.get(es.Customer_unit__r.Inventory__c);
                    tempEnvStatus.add(es);
                    inventoryWithEnvelopeStatus.put(es.Customer_unit__r.Inventory__c, tempEnvStatus);
                } else {
                    inventoryWithEnvelopeStatus.put(es.Customer_unit__r.Inventory__c, new List<dfsle__EnvelopeStatus__c>{es});
                }
            }
        }

        if(!inventoryWithEnvelopeStatus.keyset().isEmpty()) {
            Set<String> invStatus = new Set<String> {'Available', 'Assigned'};
            for(Inventory__c inv :inventoryList) {
                if(inventoryWithEnvelopeStatus.get(inv.Id) != null) {
                    for(dfsle__EnvelopeStatus__c es :inventoryWithEnvelopeStatus.get(inv.Id)) {
                        if(es.dfsle__Status__c != 'Voided' && es.dfsle__Status__c != 'Completed' && invStatus.contains(inv.Inventory_Status__c) && !invStatus.contains(inventOldMap.get(inv.Id).Inventory_Status__c)) { 
                            if(es.dfsle__EmailSubject__c.contains('Sign Your Sales and Purchase Agreement') && !inv.By_Pass_SPA_Voiding__c)  {
                                inv.addError('Please void the DocuSign envelope for the SPA on the Sales Booking ' + es.Customer_unit__r.Sales_Booking__r.Name + ' before assigning the Inventory or marking it as Available');
                            } else if (es.dfsle__EmailSubject__c.contains('Sign Your Booking Form') && !inv.By_Pass_URRF_Timeout__c) {
                                inv.addError('Please void the DocuSign envelope for the URRF on the Sales Booking ' + es.Customer_unit__r.Sales_Booking__r.Name + ' before assigning the Inventory or marking it as Available');
                            }
                        }
                    }
                }
            }
        }
    }
}