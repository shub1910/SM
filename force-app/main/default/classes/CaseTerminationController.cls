public with sharing class CaseTerminationController {
    @AuraEnabled
    public static void updateCaseRemarks(Id caseId, String remarks) {
        try {

            List<Case> lstCase = [Select Id,Existing_Customer_Unit__c,Calling_List__c,Sales_Booking__c,Existing_Customer_Unit__r.Inventory__c from Case Where Id = : caseId ];
            if(!lstCase.isEmpty()){
                
                lstCase[0].Termination_Remarks__c = remarks;
                update lstCase;

                if(lstCase[0].Existing_Customer_Unit__c != null){
                    Customer_Unit__c customerUnit = new Customer_Unit__c(Id = lstCase[0].Existing_Customer_Unit__c);
                    customerUnit.Status__c = 'Terminated';
                    update customerUnit;
                }
                if(lstCase[0].Calling_List__c != null){
                    Calling_List__c callinglist = new Calling_List__c(Id = lstCase[0].Calling_List__c);
                    callinglist.Call_Outcome__c = 'Terminated';
                    update callinglist;
                }
                if(lstCase[0].Sales_Booking__c != null){
                    Sales_Booking__c sb = new Sales_Booking__c(Id = lstCase[0].Sales_Booking__c);
                    sb.Deal_Status__c = 'Terminated';
                    update sb;
                }
                if(lstCase[0].Existing_Customer_Unit__r.Inventory__c != null){
                    Inventory__c inv = new Inventory__c(Id = lstCase[0].Existing_Customer_Unit__r.Inventory__c);
                    inv.Inventory_Status__c = 'Cancelled Bin';
                    update inv;
                }
            }

            Case caseToUpdate = new Case(
                Id = caseId,
                Status = 'Terminated',
                Termination_Remarks__c = remarks
            );
            update caseToUpdate;


        } catch (Exception e) {
            throw new AuraHandledException('Error updating case: ' + e.getMessage());
        }
    }
}