public with sharing class CustomLookupLwcController {

    @AuraEnabled(cacheable=true)
    public static list<sObject> fetchLookupData(string searchKey , string sObjectApiName , boolean isManager , boolean isDealsSplit,Boolean isSalesExecutive, String role , String selectedProjectId , Boolean isSalesDirector , String leadId ,String condition, Boolean isSalesBooking) { 
        System.debug('isManager == > ' + isManager + 'isDealsSplit ==> ' + isDealsSplit + 'projectId ==> ' + selectedProjectId);   
        System.debug('Condition '+condition);
        List < sObject > returnList = new List < sObject > ();
        string sWildCardText = '%' + searchKey + '%';
        //string sWildCardTextTest = searchKey + '%';
        String fieldAPIName =  'Name';
        String leadqueryApi =  ' Name, Lead_Id__c ';
        String salesManagerString = 'Sales Manager%';
        String headOfSalesString = 'Head Of Sales%';
        String salesDirectorString = 'Sales Director%';
        String propertyConsultant = 'Property Consultant%';
        String salesVPProfileName = 'Sales VP';
        String sQuery = '';
        Id currentUserId = userInfo.getUserId();
        List<String> eoiStatus = new List<String>{'EOI Confirmed'};
        if (sObjectApiName == 'User') {
        sQuery = 'SELECT Id, ' + fieldAPIName + ' FROM User ' + 
                 'WHERE Profile.Name = :salesVPProfileName AND Name LIKE :sWildCardText ' + 
                 'ORDER BY CreatedDate DESC LIMIT 5';
        }
        else if(isDealsSplit == true && isSalesExecutive == false && isManager == true && isSalesDirector == false) {
            sQuery = 'SELECT Id,'+fieldAPIName+' FROM ' + sObjectApiName + ' WHERE '+fieldAPIName+' Like : sWildCardText AND UserRole.Name Like : salesManagerString order by createdDate DESC LIMIT 5';
        } else if(isDealsSplit == true && isSalesExecutive == false && isManager == false && isSalesDirector == false){
             sQuery = 'SELECT Id,'+fieldAPIName+' FROM ' + sObjectApiName + ' WHERE '+fieldAPIName+' Like : sWildCardText AND UserRole.Name Like : headOfSalesString order by createdDate DESC LIMIT 5';
        } else if(isDealsSplit == true && isSalesExecutive == false && isManager == false && isSalesDirector == true){
            sQuery = 'SELECT Id,'+fieldAPIName+' FROM ' + sObjectApiName + ' WHERE '+fieldAPIName+' Like : sWildCardText AND UserRole.Name Like : salesDirectorString order by createdDate DESC LIMIT 5';
        } else if(isDealsSplit == true && isSalesExecutive == true){
            sQuery = 'SELECT Id,'+fieldAPIName+' FROM ' + sObjectApiName + ' WHERE '+fieldAPIName+' Like : sWildCardText AND UserRole.Name Like : propertyConsultant order by createdDate DESC LIMIT 5';
        } else if(sObjectApiName == 'EOI__c'){
            String leadPhone = (leadId != null && leadId != '') ? [SELECT id,MobilePhone FROM Lead WHERE id =: leadId].MobilePhone : null;
            if(leadPhone != null){
                sQuery = 'SELECT Id,'+fieldAPIName+' FROM ' + sObjectApiName + ' WHERE '+fieldAPIName+' Like : sWildCardText AND CreatedById =: currentUserId AND Project__c =: selectedProjectId AND Status__c IN : eoiStatus AND Account__r.Mobile_Number__c =: leadPhone order by createdDate DESC LIMIT 5';
            }else if(String.isBlank(leadId)){
                sQuery = 'Select Id,'+fieldAPIName+' From ' + sObjectApiName + ' Where '+fieldAPIName+' Like : sWildCardText AND (CreatedById =:currentUserId OR OwnerId = :currentUserId) AND (Project__c =:selectedProjectId OR Project__c = null) AND Status__c IN : eoiStatus  order by createdDate DESC LIMIT 5'; 
            }
        } else if(sObjectApiName == 'Lead'){
            if(!String.isBlank(leadId)){
            // sQuery = 'SELECT Id,'+fieldAPIName+' FROM ' + sObjectApiName + ' WHERE '+fieldAPIName+' Like : sWildCardText AND (Id =:leadId) order by createdDate DESC LIMIT 5';
            sQuery = 'SELECT Id,'+leadqueryApi+' FROM ' + sObjectApiName + ' WHERE '+fieldAPIName+' Like : sWildCardText AND (Id =:leadId) AND Status = \'Qualified\' AND Lead_Sub_Status__c = NULL order by createdDate DESC LIMIT 5';
            } else {
                // sQuery = 'SELECT Id,'+fieldAPIName+' FROM ' + sObjectApiName + ' WHERE '+fieldAPIName+' Like : sWildCardText order by createdDate DESC LIMIT 5';
                sQuery = 'SELECT Id,'+leadqueryApi+' FROM ' + sObjectApiName + ' WHERE '+fieldAPIName+' Like : sWildCardText AND Status = \'Qualified\' AND Lead_Sub_Status__c = NULL order by createdDate DESC LIMIT 5';
            }
        }

        String fields = (sObjectApiName == 'Lead') ? leadqueryApi : fieldAPIName;

        //adarsh
        if(sObjectApiName == 'User' && isSalesBooking){
            Set<String> eligibleProfiles = BookingCreatorConstants.SALES_BOOKING_ELIGIBLE_PROFILES;
            condition += condition != '' ? ' AND ' : '';
            
            String category = [select Catogory__c from User where id =: UserInfo.getUserId()].Catogory__c;
            Set<String> categorySet;
            if(category == null || category.equalsIgnoreCase('indirect sales')){
                categorySet = new Set<String>{'Direct Sales','Indirect Sales'};
            }else{
                categorySet = new Set<String>{'Direct Sales'};
            }
            condition += ' Profile.Name IN :eligibleProfiles AND isActive = true AND Catogory__c IN :categorySet ';
        }

        // Base WHERE clause — common for all objects
        String whereClause = '';
        
        if (condition != '') {
            whereClause = condition + ' AND ';
        }

        // Add search filters
        if (sObjectApiName == 'Lead') {
            whereClause += '(' + fieldAPIName + ' LIKE :sWildCardText OR Lead_Id__c LIKE :sWildCardText)';
        } else {
            whereClause += fieldAPIName + ' LIKE :sWildCardText';
        }

        // Final query
            sQuery = 'SELECT Id, ' + fields + 
                     ' FROM ' + sObjectApiName + 
                     ' WHERE ' + whereClause + 
                     ' ORDER BY CreatedDate DESC LIMIT 5';


        System.debug('sQuery > '+sQuery);
        for (sObject obj: database.query(sQuery)) {
            returnList.add(obj);
        }
        if(isDealsSplit == true && isManager == true){
            Id managerId = [SELECT Id,ManagerId FROM user WHERE id =:  UserInfo.getUserId()].managerId;
            if(managerId != null){
                returnList.add([SELECT Id,Name FROM user WHERE id =:managerId]);
            }
        }
        if(isDealsSplit == true && isSalesExecutive == true && role == 'Sales Executive 1'){
            returnList.add([SELECT Id,Name FROM user WHERE id =: UserInfo.getUserId()]);
        }
        return returnList;
    }
    
    // Method to fetch lookup default value 
    @AuraEnabled
    public static sObject fetchDefaultRecord(string recordId, string sObjectApiName) {
        string sRecId = recordId;
        string sQuery = 'SELECT Id,';
        if(sObjectApiName =='Staging_Batch__c'){
            sQuery = sQuery +' Batch_Name__c';
        }else{
            sQuery = sQuery +' Name';
        }
        sQuery = sQuery +' FROM ' + sObjectApiName + ' WHERE Id = : sRecId LIMIT 1';
        for (sObject obj: database.query(sQuery)) {
            return obj;
        }
        return null;
    }

    public class customlookupWrapper{
        @AuraEnabled public String Id{get;set;}
        @AuraEnabled public String Name{get;set;}
    }
}