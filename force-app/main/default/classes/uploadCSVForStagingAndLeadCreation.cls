public with sharing class uploadCSVForStagingAndLeadCreation  {
    
    @AuraEnabled
    public static string uploadFile(String base64Data , String batchName){
        
        try {
            Staging_Batch__c stagingBatchObj = new Staging_Batch__c();
            stagingBatchObj.Batch_Name__c = batchName;
            Insert stagingBatchObj;
            String data = JSON.deserializeUntyped(base64Data).toString();
            system.debug('data ====> ' + data);
            list<String> lstCSVLines = data.split('\n');
            
            List<sObject> listOfPeapareCSVData = uploadCSVForStagingAndLeadCreation.prepairCSVData(lstCSVLines , batchName , stagingBatchObj.Id);
            uploadCSVForStagingAndLeadCreationBatch stagingBatch = new uploadCSVForStagingAndLeadCreationBatch(listOfPeapareCSVData,stagingBatchObj);
            
            Id jobId = Database.executeBatch(stagingBatch,50);
            stagingBatchObj.Batch_Job_Id__c = jobId;
            upsert stagingBatchObj;
            return JSON.serialize(listOfPeapareCSVData);
        }catch(Exception e){
            system.debug('error on line number inside upload file==> ' + e.getLineNumber());
            throw new AuraHandledException(e.getMessage()); 
           
        }
    }
    /**
     * preparing csv uploaded data for the staging and lead object creation
     */
    @TestVisible private static List<sObject> prepairCSVData(List<String> csvData , String batchName , String batchId){
        try{
            SObject sobjectInstance;
            Map<String, Schema.SObjectType> gd;
            List<Staging__c> listOfStaging = new List<Staging__c>();
            Map<String,String> fieldLabelToAPI = new Map<String,String>();
            map<String,String> stagingFieldLabelToAPI = uploadCSVForStagingAndLeadCreation.getStagingFieldsAPI();
            List<sObject> listOfStagingObject = new List<sObject>();
            if(csvData.size()>0) {
                
                SObjectType sObj;
                gd = Schema.getGlobalDescribe();
                sObj = gd.get('Staging__c');
                for(Integer i = 1; i <csvData.size(); i++){
                    Staging__c stagingObj = new Staging__c();
                    sobjectInstance = sObj.newSObject();
                    List<String> labelList = csvData[0].split(',');
                    list<String> csvRowData  = csvData[i].split(',');
                    for(Integer j=0;j<csvRowData.size();j++){
                        String fieldLabel = (labelList[j].contains('**')) ? labelList[j].substring(0,labelList[j].length()-2) : ((labelList[j].contains('\r')) ? labelList[j].substring(0,labelList[j].length()-1): labelList[j]);//(labelList[j].contains('**')) ? labelList[j].substring(0,labelList[j].length()-2) : 
                        if(stagingFieldLabelToAPI.containsKey(fieldLabel)){
                            sobjectInstance.put(stagingFieldLabelToAPI.get(fieldLabel) , csvRowData[j]);
                        }
                    }
                    sobjectInstance.put('Batch_Name__c' , batchName);
                    sobjectInstance.put('Staging_Batch__c' , batchId);
                    sobjectInstance.put('Staging_status__c' , 'New');
                    sobjectInstance.put('Index__c' , i);
                    listOfStagingObject.add(sobjectInstance);
                    listOfStaging.add(stagingObj);
                }
            }
            return listOfStagingObject;
        }catch(Exception e){
            system.debug('error on line number inside prepare csv data ==> ' + e.getLineNumber());
            throw new AuraHandledException(e.getMessage()); 
        }
        
    }
    public static Map<String,String> getStagingFieldsAPI(){
        map<String,String> stagingFieldLabelToAPI = new Map<String,String>();
        Map<String, Schema.SObjectType> detail = Schema.getGlobalDescribe();
        for(Schema.SObjectField fields :detail.get('Staging__c').getDescribe().fields.getMap().Values()) {
            stagingFieldLabelToAPI.put(fields.getDescribe().getLabel(),fields.getDescribe().getName());
        }
        return stagingFieldLabelToAPI;
    }
    @AuraEnabled
    public static List<Staging__c> getStagingData(String stagingBatchId, String stagingStatus){
        try {
            String query = 'SELECT Id,Name,FirstName__c,LastName__c,Email__c,Mobile__c,Status__c,Staging_Batch__c,Failure_reason__c from Staging__c where Staging_Batch__c =: stagingBatchId';
            if(stagingStatus != 'All'){
                query = query + ' AND Status__c =:stagingStatus';
            }
            return database.query(query);
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
}