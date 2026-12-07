public with sharing class FlowDemoClass {
    @invocableMethod(label='Lead Apex Class')
    public static void getLeadId(List<Id> leadList) {
        system.debug('Lead Id List '+leadList);
        LeadTriggerHandler.bypassLoadBalancing = true;
        List<Lead> leadlistnew =  [Select Id,Name,Preferred_Language__c,LeadSource,RecordTypeId,Record_Type__c,Priority__c from Lead where Id In:leadList];
        Map<Id, Lead> leadMapFromTrigger =  new  Map<Id, Lead>();
for(Lead ld:leadlistnew){
   if(!Constants.leadSource.contains(ld.LeadSource)){
    LeadTriggerHandler.performLoadBalancedAndRRAssignment(leadlistnew, leadMapFromTrigger);
   }
  

}
     
    }
}