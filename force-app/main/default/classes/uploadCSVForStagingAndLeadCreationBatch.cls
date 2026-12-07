public with sharing class uploadCSVForStagingAndLeadCreationBatch implements Database.Batchable<Staging__c>, Database.stateful {

    public List<Staging__c> listOfPreparedStaging = new List<Staging__c>();
    public Staging_Batch__c sbRec = new Staging_Batch__c();
    public String listOfErrorMessages = '';
    public Integer counterForErrorMessages = 0;
    public Integer counterForMapping = 0;
    public Map<Integer,String> indexToErrorMessage = new Map<Integer,String>();
    public uploadCSVForStagingAndLeadCreationBatch(List<Staging__c> listOfStagings , Staging_Batch__c stagingBatch) {
        this.listOfPreparedStaging = listOfStagings;
        this.sbRec = stagingBatch;
    }
    public Iterable<Staging__c> start(Database.BatchableContext BC) {
        return listOfPreparedStaging;
    }
    public void execute(Database.BatchableContext BC, List<Staging__c> stagingList) {
        List<String> errormsgs = new List<String>();
        try{
            Map<String,Id> userNameToIdMap = new Map<String,Id>();
            Map<String,Id> campaignNameToIdMap = new Map<String,Id>();
            Map<String,Id> projectNameToIdMap = new Map<String,Id>();
            Id leadQueueId = [SELECT Id,Type from Group where type = 'Queue' AND Name = 'Lead Queue'].Id;
            Id adminQueueId = [SELECT Id,Type from Group where type = 'Queue' AND Name = 'Admin Queue'].Id;
            for(User u : [SELECT id,name,IsActive from User where IsActive = true ]){
                userNameToIdMap.put(u.name , u.id);
            }
            for(Campaign__c camp : [SELECT Id,Name,Active__c from Campaign__c where Active__c = true]){
                campaignNameToIdMap.put(camp.Name, camp.Id);
            }
            for(Project__c proj : [SELECT Id, Name from Project__c]){
                projectNameToIdMap.put(proj.Name , proj.Id);
            }
            
            if(stagingList.size() > 0) {
                Database.SaveResult[] lsr = Database.Insert(stagingList,false);
                Set<Id> listOfStagingRecordsId = new Set<Id>();
                Integer recordid = 0;
                for (Database.SaveResult SR : lsr) {
                    if(SR.isSuccess()){
                        listOfStagingRecordsId.add(SR.getId());
                    }
                }
                //retrieving all the agencies and preparing map for agencyNametoId
                Map<String,Id> agencyNameToIdMap = new Map<String,Id>();
                for(Agency__c agency : [SELECT Id,Name from Agency__c]){
                    if(!agencyNameToIdMap.containsKey(agency.Name)){
                        agencyNameToIdMap.put(agency.Name,agency.Id);
                    }
                }
                Map<String,Staging__c> stagingIdToStaging = new Map<String,Staging__c>();
                Map<Id,Lead> stagingIdToLead = new Map<Id,Lead>();
                map<String,Id> ramdonStrToStageId = new map<String,Id>();
                map<String,Id> ramdonStrToLeadObj = new map<String,Id>();
                List<Lead> listOfLeads = new List<Lead>();
                for(Staging__c stagObj :    [select Id,Campaign_Name__c,Lead_Status__c,project__c,Propertry_Consultant__c,Channel__c,Medium__c,Platform_Source__c,Broker_Name__c,FirstName__c,LastName__c,Email__c,Mobile__c,Company__c,
                                            Alternate_Number_1__c,Remarks__c,Lead_ID__c,Rating__c,Lead_Sub_Status__c,Alternate_Number_2__c,Alternate_Number_3__c,Country_of_Residence__c , Mobile_Country_Code__c,Nationality__c,Passport__c,Index__c from Staging__c where Id IN : listOfStagingRecordsId]){
                    String randomString = generateRandomString(8);
                    stagingIdToStaging.put(randomString , stagObj);
                    ramdonStrToStageId.put(randomString ,stagObj.Id);
                    Lead leadObj = new Lead();
                    date mydate;
                    try{
                        // string[] RFQdate = (stagObj.Inquiry_Date__c != null && stagObj.Inquiry_Date__c != '') ? String.valueOf(stagObj.Inquiry_Date__c.trim()).split('/') : null; 
	                    // mydate = (RFQdate != null) ? date.valueOf(RFQdate[2] + '-' + RFQdate[0] + '-' + RFQdate[1]) : null;
                    }catch(Exception e) {
                        List<Staging__c> stagingToBeUpdate2 = new List<Staging__c>();
                        for(Staging__c stag : [SELECT Id,Status__c,Staging_status__c,Failure_reason__c,Staging_Batch__c from Staging__c where Staging_Batch__c =: sbRec.Id]){
                            Staging__c st = new Staging__c(Id = stag.Id);
                            st.Status__c = 'Failure';
                            st.Staging_status__c = 'New';
                            // st.Failure_reason__c = 'Invalid date '+stag.Inquiry_Date__c+ ' Expected date format is mm/dd/yyyy';
                            stagingToBeUpdate2.add(st);
                        }
                        if(stagingToBeUpdate2.size() > 0){
                            update stagingToBeUpdate2;
                        }
                        break;
                    }
                    
                    leadObj.Campaign__c = campaignNameToIdMap.containsKey(stagObj.Campaign_Name__c) ? campaignNameToIdMap.get(stagObj.Campaign_Name__c) : null; //campaignNameToIdMap.get(stagObj.Campaign_Name__c);
                    leadObj.Campaign_Name__c = stagObj.Campaign_Name__c != null ? stagObj.Campaign_Name__c : null;//campaignNameToIdMap.containsKey(stagObj.Campaign_Name__c) ? campaignNameToIdMap.get(stagObj.Campaign_Name__c) : null;
                    leadObj.Country_of_Residence__c = stagObj.Country_of_Residence__c;
                    leadObj.Interested_Project__c = (projectNameToIdMap.containsKey(stagObj.project__c)) ? projectNameToIdMap.get(stagObj.project__c) : null;
                    //leadObj.Property_Interested_In__c = stagObj.project__c;
                    leadObj.ownerId = (stagObj.Propertry_Consultant__c == 'Admin') ? adminQueueId : ((userNameToIdMap.containsKey(stagObj.Propertry_Consultant__c)) ? userNameToIdMap.get(stagObj.Propertry_Consultant__c) : leadQueueId);
                    // leadObj.Not_to_Trigger_Auto_Assignment_Rule__c = (userNameToIdMap.containsKey(stagObj.Propertry_Consultant__c)) ? true : false;
                    leadObj.LeadSource = (stagObj.Channel__c != null && stagObj.Channel__c != '') ? stagObj.Channel__c : '';
                    leadObj.Platform_Source__c = (stagObj.Platform_Source__c != '' && stagObj.Platform_Source__c != null) ? stagObj.Platform_Source__c : '';
                    leadObj.Medium__c = (stagObj.Medium__c != '' && stagObj.Medium__c != null) ? stagObj.Medium__c : '';
                    //leadObj.Interested_Property_Type__c = stagObj.Interested_Property_Type__c;
                    leadObj.FirstName = stagObj.FirstName__c;
                    leadObj.LastName = stagObj.LastName__c;
                    // leadObj.Inquiry_Date__c = (mydate != null) ?  mydate : null;
                    String mobileCountryCode = '';
                    String residenceCountry = '';
                    system.debug('stagObj.Country_of_Residence__c ==> ' + stagObj.Country_of_Residence__c + 'stagObj.Mobile_Country_Code__c ==> ' + stagObj.Mobile_Country_Code__c);
                    if(stagObj.Mobile_Country_Code__c != null)
                    mobileCountryCode = CommonUtility.fetchCountryCodeValueStandard(stagObj.Mobile_Country_Code__c,'Lead','Mobile_Country_Code__c');
                
                    if(stagObj.Country_of_Residence__c != null)
                    residenceCountry = CommonUtility.fetchCountryCodeValueStandard(stagObj.Country_of_Residence__c,'Lead','Mobile_Country_Code__c');
                    
                    leadObj.Mobile_Country_Code__c = (stagObj.Mobile_Country_Code__c != null)  ? stagObj.Mobile_Country_Code__c : ((stagObj.Country_of_Residence__c != null && residenceCountry != '') ? residenceCountry : stagObj.Country_of_Residence__c) ;//stagObj.Mobile_Country_Code__c;
                    leadObj.MobilePhone = stagObj.Mobile__c;
                    leadObj.Alternate_Mobile_Number__c = stagObj.Alternate_Number_1__c;
                    leadObj.Alternate_Mobile_Number_2__c = stagObj.Alternate_Number_2__c;
                    leadObj.Alternate_Mobile_Number_3__c = stagObj.Alternate_Number_3__c;
                    leadObj.Email = stagObj.Email__c;
                    leadObj.Status = stagObj.Lead_Status__c;
                    leadObj.Rating = stagObj.Rating__c;
                    leadObj.Lead_Sub_Status__c = stagObj.Lead_Sub_Status__c;
                    //leadObj.Legacy_Lead_ID__c = stagObj.Lead_ID__c;
                    //leadObj.Remarks_Box__c = stagObj.Remarks__c;
                    // leadObj.Import_from_Bulk_Lead__c = true;
                    //leadObj.hiddenUniqueIdentifier__c = randomString;
                    leadObj.Agency__c = ((stagObj.Broker_Name__c != null && stagObj.Broker_Name__c != '') && agencyNameToIdMap.containsKey(stagObj.Broker_Name__c)) ? agencyNameToIdMap.get(stagObj.Broker_Name__c) : null;
                    //leadObj.Unregistered_Broker_Name__c = (stagObj.Unregistered_Broker_Name__c != null && stagObj.Unregistered_Broker_Name__c != '') ? stagObj.Unregistered_Broker_Name__c : '';
                    stagingIdToLead.put(stagObj.Id,leadObj);
                    listOfLeads.add(leadObj);
                    //leadObj.Alternate_Mobile_Number__c = stagObj.alternate_mobile__c;
                }
                set<Id> successLeadIds = new set<Id>();
                if(listOfLeads.size() > 0){
                    Database.SaveResult[] leadsSR = Database.Insert(stagingIdToLead.values(),false);
                    for (Database.SaveResult SR : leadsSR) {
                        counterForErrorMessages = counterForErrorMessages + 1;
                        if(SR.isSuccess()){
                            successLeadIds.add(SR.getId());
                        }
                        else{
                            for(Database.Error err : SR.getErrors()) {
                                indexToErrorMessage.put(counterForErrorMessages,err.getMessage());
                                listOfErrorMessages = listOfErrorMessages + '"row('+counterForErrorMessages+')" : {"errorMesage" : "'+err.getMessage()+'"},';
                            }
                        }
                    }
                }
                Map<String,Id> leadRandomStringToLeadId = new Map<String,Id>();
                List<Staging__c> stagingToBeUpdate = new List<Staging__c>();
                if(successLeadIds.size() > 0){
                    // for(Lead ld : [SELECT Id,hiddenUniqueIdentifier__c from Lead where Id IN : successLeadIds]){
                    //     leadRandomStringToLeadId.put(ld.hiddenUniqueIdentifier__c , ld.Id);
                    // }
                }
                for(String str : ramdonStrToStageId.keySet()){
                    counterForMapping = counterForMapping + 1;
                    if(leadRandomStringToLeadId.containsKey(str)){
                        Staging__c stageInc = new Staging__c(Id = ramdonStrToStageId.get(str));
                        stageInc.Status__c = 'Success';
                        stageInc.Staging_status__c = 'Converted';
                        stageInc.Lead__c = leadRandomStringToLeadId.get(str);
                        stagingToBeUpdate.add(stageInc);
                    }else{
                        if(indexToErrorMessage.containsKey(counterForMapping)){
                            Staging__c stageInc2 = new Staging__c(Id = ramdonStrToStageId.get(str));
                            stageInc2.Status__c = 'Failure';
                            stageInc2.Staging_status__c = 'New';
                            stageInc2.Failure_reason__c = indexToErrorMessage.get(counterForMapping);
                            stagingToBeUpdate.add(stageInc2);
                        }
                        
                    }
                }
                if(stagingToBeUpdate.size() > 0){
                    update stagingToBeUpdate;
                }
                
            }
        }catch(Exception e) {
           
            System.debug('Exception '+e.getMessage());
            system.debug('batch line number => ' + e.getLineNumber());
        }
    }  
    public void finish(Database.BatchableContext BC) {

        AsyncApexJob a = [Select Id, Status, NumberOfErrors, JobItemsProcessed,
        TotalJobItems, CreatedBy.Email, ExtendedStatus
        from AsyncApexJob where Id = :bc.getJobId()];
        listOfErrorMessages = listOfErrorMessages.removeEnd(',');
        listOfErrorMessages = '{ '+listOfErrorMessages+' }';
        sbRec.Batch_Status__c = a.status;
        sbRec.Failed_Lead_Data__c = listOfErrorMessages;
        update sbRec;
    }
    public static String generateRandomString(Integer len) {
        final String chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789abcdefghijklmnopqrstuvwxyz';
        String randStr = '';
        while (randStr.length() < len) {
           Integer idx = Math.mod(Math.abs(Crypto.getRandomInteger()), chars.length());
           randStr += chars.substring(idx, idx+1);
        }
        return randStr; 
    }
}