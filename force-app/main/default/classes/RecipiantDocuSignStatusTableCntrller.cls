public with sharing class RecipiantDocuSignStatusTableCntrller {

    @AuraEnabled(cacheable=true)
    public static List<dfsle__RecipientStatus__c> getRecipantList(String recId , String filterString) {

        List<dfsle__RecipientStatus__c> recList = new List<dfsle__RecipientStatus__c>();

        //get docusign status rec id from customer Unit
        String envStatusId;

        filterString = '%' + filterString + '%';

        for(dfsle__EnvelopeStatus__c envStatus : [select id from dfsle__EnvelopeStatus__c 
        where Customer_Unit__r.Sales_Booking__c =:recId and dfsle__EmailSubject__c like :filterString order by createdDate asc])
        {
            envStatusId = envStatus.Id;
        }

        if(envStatusId != null){
            recList = [select id,Name,dfsle__Status__c,dfsle__Completed__c,dfsle__Sent__c,dfsle__Email__c from dfsle__RecipientStatus__c where dfsle__EnvelopeStatus__c =:envStatusId 
            order by dfsle__RoutingOrder__c asc];
        }

        return recList;
    }
}