/******************************************************************************************************************************
 * Classname        : LeadDuplicateCheck
 * TestClasses      :
 * Author           : Athira (DXFT)
 * ==================================================================================================================
 * ver      Date           Author           Description
 * 1.0      26-Sep-2025    Athira           Class Creation and Added the logic for duplicate identification
 *******************************************************************************************************************************/

public with sharing class LeadDuplicateCheck {
    
    @testVisible private static Boolean isTriggerActive = false;
    @testVisible private static Boolean bypassTrigger = System.Label.Bypass_Lead_Trigger == 'true';
    @testVisible public static Boolean bypassLoadBalancing = false;

    public static void findDuplicateLead(List<Lead> leadList) {
        if (leadList.isEmpty()) return;
        if (isTriggerActive || bypassTrigger) return;     
        
        try {
            Set<String> phoneList = new Set<String>();
            Set<String> countryCodeList = new Set<String>();
            Set<String> emailList = new Set<String>();
            for (Lead l : leadList) {
                if(l.Sales_Category__c == 'Indirect Sales') continue;
                if (String.isNotBlank(l.MobilePhone)) phoneList.add(l.MobilePhone);
                if (String.isNotBlank(l.Email)) emailList.add(l.Email);
                if (String.isNotBlank(l.Mobile_Country_Code__c)) countryCodeList.add(l.Mobile_Country_Code__c);
                l.Assigned_Date__c=System.Now();
                // This needs to be moved to Before Trigger - Comments By Deepak
                // Moved this logic to before trigger as this is redundant here
                // if (l.RecordTypeId != null) {   
                //     l.Record_Type__c = Lead.SObjectType.getDescribe().getRecordTypeInfosById().get(l.RecordTypeId).getName();
                // }
            }

            Id currentUserId = UserInfo.getUserId();
            User currentUser = [SELECT Catogory__c FROM User WHERE Id =:currentUserId LIMIT 1];        
            List<Lead> existingLeadsList = new List<Lead>();
           // if (currentUser.Catogory__c == 'Direct Sales') {
                existingLeadsList = LeadQueryUtilDirectSales.getExistingLeads(phoneList, countryCodeList, emailList);
            //} else {
            //  existingLeadsList = LeadQueryUtil.getExistingLeads(phoneList, countryCodeList, emailList); 
           // }
            
            System.debug('Existing lead '+existingleadsList);
            Map<String, Lead> phoneToLead = new Map<String, Lead>();
            Map<String, Lead> emailToLead = new Map<String, Lead>();
            Set<String> leadStatus=new Set<String>();
            for (Lead l : existingLeadsList) {
                if (String.isNotBlank(l.MobilePhone)) phoneToLead.put(l.MobilePhone, l);
                if (String.isNotBlank(l.Email)) emailToLead.put(l.Email, l);
            }
            
            Set<Id> agedLeadIdSet = new Set<Id> ();
            Decimal LeadAge = Decimal.valueOf(System.Label.LeadAge);
            Map<String,String> dupMap = new Map<String,String>();
            Id duplicateQueueId = [SELECT Id FROM Group WHERE Type ='Queue' AND DeveloperName =:LeadQueryUtilDirectSales.DUPLICATE_QUEUE LIMIT 1].Id;
            for (Lead l : leadList) {
                if(l.Sales_Category__c == 'Indirect Sales') continue;

                Lead existingLead;
                existingLead = phoneToLead.containsKey(l.MobilePhone) ? phoneToLead.get(l.MobilePhone):emailToLead.containsKey(l.Email)?emailToLead.get(l.Email):null;
                string emailMobileData = l.Email+l.Mobile_Country_Code__c+l.MobilePhone;
               
                if(existingLead != null) {
                      system.debug('existing ' + existingLead);
                    if(l.TeleSalesLead__c == null){
                        l.Duplicate_Lead__c = true;
                        l.Existing_Lead__c = existingLead.Id; 
                        //l.OwnerId = duplicateQueueId;
                    } else {
                       l.Existing_Lead__c = existingLead?.Id; 
                    }
                    dupMap.put(l.Email+l.Mobile_Country_Code__c+l.MobilePhone,l.Id);
                } else {
                    system.debug('no existing' + dupMap);
                    l.Duplicate_Lead__c = !dupMap.containsKey(emailMobileData) ? false : true;
                }
            }
        } finally {
            isTriggerActive = false;
        }
    }
   
}