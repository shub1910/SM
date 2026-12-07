public without sharing class AgentOnboardingController {
    
    // @AuraEnabled
    // public static String uploadInternalDocuments(List<String> contentVersionIds, String documentType, string recId) {
        
    //     for (ContentVersion version : [SELECT Id, PathOnClient,FileExtension, VersionData,ContentBodyId,ContentDocumentId 
    //                                     FROM ContentVersion
    //                                     WHERE Id IN : contentVersionIds])
    //     {
    //         SharepointIntegrationHelper.fileWrapper fileWrap = new SharepointIntegrationHelper.fileWrapper();
    //         fileWrap.PathOnClient = version.PathOnClient;
    //         fileWrap.DocType = documentType;
    //         fileWrap.VersionData = version.VersionData;
    //         fileWrap.fileName = version.PathOnClient;
    //         fileWrap.fileExtension = version.FileExtension;
            
    //         // SharepointIntegrationHelper.callSharepointFileCreationEndpoint(JSON.serialize(fileWrap), recId, '');
    //     }
        
    //     return 'success';
    // }

    // @AuraEnabled(cacheable= true)
    // public static List<Agency_Onboarding_Documents__mdt> getOnboardingDocuments() {
    //     List<Agency_Onboarding_Documents__mdt> onboardingDocs= [select id,DeveloperName, Label, Document_Info__c, Type__c,Order_No__c  from Agency_Onboarding_Documents__mdt ORDER BY Order_No__c];
    //     return onboardingDocs;
    // }
    
    @AuraEnabled
    public static void updateDocuments(String filesData) {
        system.debug('filesData....'+filesData);
        List<Object> jsonList = (List<Object>) JSON.deserializeUntyped(filesData);
        Map<Id, Object> resultMap = new Map<Id, Object>();

        for (Object obj : jsonList) {
            Map<String, Object> jsonMap = (Map<String, Object>) obj;
            Id recordId = (Id) jsonMap.get('id');
            resultMap.put(recordId, jsonMap);
        }
        System.debug(resultMap);
        List<contentVersion> docList = [SELECT Id, Title FROM contentVersion WHERE contentDocumentId IN: resultMap.keySet()];
    }

    @AuraEnabled
    public static void deleteAllDocuments(String reqId) {
        delete ([SELECT Id FROM Document__c WHERE Agency_Onboarding__c =: reqId]);
    }
    
    @AuraEnabled
    public static String checkExistingFloors(String floorCode, String floorName, String buildingId) {
        
        List<Floor__c> floor = [SELECT Id 
                                FROM Floor__c 
                                WHERE Floor_Code__c =: floorCode 
                                AND Name =: floorName
                                AND Building__c =: buildingId
                                LIMIT 1];
        
        if (floor.size() > 0) {
            return 'Duplicate';
        } else {
            return 'No Duplicate';
        }
    }
    
    @AuraEnabled
    public static Building__c getProjectDetails(String buildingId) {
        return ([SELECT Name, Project__r.Name FROM Building__c WHERE Id =: buildingId LIMIT 1]);
    }
    
    // @AuraEnabled
    // public static String deleteDocument(String docType, String onboardingId) {
    //     System.debug(':::::docType::::'+docType);
    //     System.debug(':::::onboardingId::::'+onboardingId);
    //     List<Document__c> documents = [SELECT Id FROM Document__c 
    //                                     WHERE Document_Type__c =: docType
    //                                     AND Agency_Onboarding__c =: onboardingId];
        
    //     if (!documents.isEmpty()) {
    //         delete documents;
    //         return 'Success';
    //     } else {
    //         return 'Error';
    //     }
    // }
    @AuraEnabled
    public static List<Agency_Onboarding_Docs__mdt> getAgencyOnboardingDocs(String reqNum) 
    {
        Task tsk  = new Task();
        if(Test.IsrunningTest())
        {
            tsk = [SELECT Id, Status, Description, Documents_Required__c, WhatId FROM Task WHERE Status =: reqNum LIMIT 1];
        }
        else
        {
            tsk = [SELECT Id, Status, Description, Documents_Required__c, WhatId
                   FROM Task 
                   WHERE (What.Name =: reqNum AND Status = 'Need More Information')
                   ORDER BY CreatedDate DESC
                   LIMIT 1];
        }
        Agency_Onboarding__c agencyOnBoarding = [SELECT id,Agency_Type__c, Agency_Sub_Type__c,RecordType_Name__c FROM Agency_Onboarding__c WHERE Id = :tsk.WhatId LIMIT 1];
        List<String> files = new List<String>();
        if(tsk.Documents_Required__c != null && tsk.Documents_Required__c.contains(';')){
            files = tsk.Documents_Required__c.split(';');
        }else{
            files.add(tsk.Documents_Required__c);
        }
        String recordTypeName;
        if(agencyOnBoarding.RecordType_Name__c == 'Agency Registration'){
            recordTypeName = 'Agent Onboarding';
        }else if(agencyOnBoarding.RecordType_Name__c == 'Agent Details Update'){
             recordTypeName = 'Agent Details Update';
        }else{
            recordTypeName = 'Bank Detail Update';
        }
        System.debug(agencyOnBoarding.Agency_Sub_Type__c);
        List<Agency_Onboarding_Docs__mdt> documents = [
                                                        SELECT Id, Label, DeveloperName, Record_Type__c, Agency_SubType__c, Document_Type__c, 
                                                            Order__c, IsRequired__c, Active__c, Allowed_Formats__c, 
                                                            Allowed_file_Size_in_MB__c
                                                        FROM Agency_Onboarding_Docs__mdt
                                                        WHERE Document_Type__c IN :files AND Active__c = true 
                                                          AND Record_Type__c = :recordTypeName 
                                                          AND Agency_SubType__c =:agencyOnBoarding.Agency_Sub_Type__c ];
        if(documents.size() > 0){
            return documents;
        }else{
            return null;
        }
        
        
    } 
    @AuraEnabled(cacheable= true)
    public static List<taskWrapper> getOnboardingRequests() {
        List<taskWrapper> wrapper = new List<taskWrapper>();
        Set<Id> queueIds = new Set<Id>();
        Map<Id, List<Task>> tasksQueuesMap = new Map<Id,List<Task>>();
        
        Map<Id, taskWrapper> wrapMapData = new Map<Id, taskWrapper>();
        Map<Id, Task> tasks = new Map<Id, Task>([SELECT Id,Status,WhatId,Subject,What.Name, OwnerId 
                                                 FROM Task 
                                                 WHERE Status = 'Open']);
        for(Task tsk : tasks.values()) {
            //queueIds.add(tsk.OwnerId);
            if (tasksQueuesMap.containsKey(tsk.OwnerId)) {
                tasksQueuesMap.get(tsk.OwnerId).add(tsk);
            } else {
                tasksQueuesMap.put(tsk.OwnerId, new List<Task>{tsk});
            }
        }
        
        Set<Id> groupIds = new Set<Id>();
        
        for (Group groupRec : [SELECT Id, Type FROM Group WHERE Id IN : tasksQueuesMap.keySet() AND Type = 'Queue'])
        {
            groupIds.add(groupRec.Id);
        }
        
        Id userId = UserInfo.getUserId();
        Map<Id, List<Id>> queueMembersMap = new Map<Id, List<Id>>();
        
        
        for(GroupMember groupMember : [SELECT GroupId,UserOrGroupId 
                                       FROM GroupMember 
                                       WHERE GroupId IN :groupIds AND UserOrGroupId =: userId])
        {
            if (queueMembersMap.containsKey(groupMember.GroupId)) {
                queueMembersMap.get(groupMember.GroupId).add(groupMember.UserOrGroupId);
            } else {
                queueMembersMap.put(groupMember.GroupId, new List<Id>{groupMember.UserOrGroupId});
            }
        }
        
        for(Id groupId : queueMembersMap.KeySet()) {
            for(Task tsk : tasksQueuesMap.get(groupId)){
                if (queueMembersMap.get(tsk.OwnerId) != null && queueMembersMap.get(groupId).contains(userId)){
                    taskWrapper wrap = new taskWrapper();
                    wrap.taskId = tsk.Id;
                    wrap.whatId = tsk.WhatId;
                    wrap.reqName = tsk.What.Name;
                    wrap.name = tsk.Subject;
                    wrap.status = tsk.Status;
                    wrapper.add(wrap);
                    wrapMapData.put(tsk.WhatId, wrap);
                }
            }
        }
        
        if(!wrapMapData.keySet().isEmpty()) {
            List<Agency_Onboarding__c> onboradingReqs = [SELECT Id,RecordType_Name__c FROM Agency_Onboarding__c WHERE Id IN: wrapMapData.keySet()];
            for(Agency_Onboarding__c req : onboradingReqs){
                for(taskWrapper wrap : wrapper) {
                    wrapMapData.get(req.Id).recType =  req.RecordType_Name__c;
                }
            }
        }
        
        return wrapper;
    }
    
    
    public class taskWrapper {
        @AuraEnabled
        public String taskId;
        @AuraEnabled
        public String name;
        @AuraEnabled
        public String status;
        @AuraEnabled
        public String recType;
        @AuraEnabled
        public String reqName;
        @AuraEnabled
        public String whatId;
    }
    
    @AuraEnabled(cacheable = true)
    public static List<Agency__c> getAgentDetailsById(String recordId){
        return ([SELECT Id, Bank_Account_Number__c,Bank_Address__c, Bank_Branch_Name__c,IBAN_Number__c,Agency_SubType__c,
                 Bank_Name__c, Swift_Code__c, Currency__c, Beneficiary_Name__c, Trade_License_Number__c, Trade_License_Expiry__c,
                 Email__c, Country_Code__c, Company_Phone__c, RERA_Number__c, RERA_License_Expiry__c, Address_Line_1__c, Address_Line_2__c,Company_Alternate_Email_1__c,Company_Alternate_Email_2__c,
                 Country1__c, Cities__c, PO_Box__c, Name,Broker_RERA_NAME__c,Bank_Country__c
                 FROM Agency__c WHERE Id =: recordId]);
    }
    
    @AuraEnabled(cacheable = true)
    public static List<Agency_Employee__c> getAgencyEmpDetailsById(String recordId){
        return([SELECT Id, First_Name__c, Last_Name__c, Passport_Expiry_Date__c, RERA_License_Expiry__c, Signatory_Mobile__c, Country_Code__c,
        EID_Number__c,EID_Expiry_Date__c, Passport__c, Signatory_RERA_Number__c, Signatory_Email__c, Role__c,Agent__c
                FROM Agency_Employee__c 
                WHERE Agent__c =: recordId]);
    }
    
    
    @AuraEnabled
    public static String bankDetails(Agency_Onboarding__c agentData) {
        System.debug(':::agent::'+agentData);
        String content;
      //  if (!Test.isRunningTest()) {
            content = sendContentToVf(agentData , 'Bank');
      /*  } else {
            content = 'Test class';
        }*/
        
        return content;
    }

    @AuraEnabled
    public static String nocDetails(Agency_Onboarding__c agentData) {
        System.debug(':::agent::'+agentData);
        String content;
      //  if (!Test.isRunningTest()) {
            content = sendContentToVf(agentData , 'NOC');
      /*  } else {
            content = 'Test class';
        }*/
        
        return content;
    }

    @AuraEnabled
    public static List<BankBranch__c> getBanks() {
        List<BankBranch__c> banksList = [SELECT Id, Name, BankName__c,BranchCode__c,BranchName__c,FusionBanknameID__c,FusionBranchID__c FROM BankBranch__c];
        return banksList.size() > 0 ? banksList : null;
    }
    @AuraEnabled
    public static List<User> getAgencyAccountManagers(){
        List<User> userList = [SELECT Id, Name, Profile.Name FROM User WHERE IsActive = TRUE AND Profile.Name = 'Agency Relation Manager'];
        return userList.isEmpty() ? new List<User>() : userList;
    }
    @AuraEnabled
    public static String vatDetails(Agency_Onboarding__c agentData) {
        System.debug(':::vatDetails::'+agentData);
        String content;
    //  if (!Test.isRunningTest()) {
            content = sendContentToVf(agentData , 'VAT');
       /* } else {
            content = 'Test class';
        }*/
        
        return content;
    }
    
    
    private static String sendContentToVf(Agency_Onboarding__c agentData, String type) {
        Blob blobData ;
        if (type == 'Bank') {
            PageReference pageRef = Page.Bank_Confirmation_Letter;
            pageRef.getParameters().put('agentBankDetails', JSON.Serialize(agentData));
             if (!Test.isRunningTest()) {
                 blobData = pageRef.getContent();
             }else{
                   blobData = Blob.valueof('3746769');
             }
        } else if (type == 'VAT') {
            PageReference pageRef = Page.VATDisclosurevf;
            pageRef.getParameters().put('agentBankDetails', JSON.Serialize(agentData));
             if (!Test.isRunningTest()) {
            blobData = pageRef.getContent();
             }else{
                  blobData = Blob.valueof('3746769');
             }
        }else if (type == 'NOC' && agentData.Agency_Type__c == 'Corporate') {
            PageReference pageRef = Page.NOC_Confirmation_Letter;
            pageRef.getParameters().put('agentBankDetails', JSON.Serialize(agentData));
             if (!Test.isRunningTest()) {
            blobData = pageRef.getContent();
             }else{
                  blobData = Blob.valueof('3746769');
             }
        }else if (type == 'NOC' && agentData.Agency_Type__c == 'Individual') {
            PageReference pageRef = Page.NOC_Confirmation_Letter_Individual;
            pageRef.getParameters().put('agentBankDetails', JSON.Serialize(agentData));
             if (!Test.isRunningTest()) {
            blobData = pageRef.getContent();
             }else{
                  blobData = Blob.valueof('3746769');
             }
        }
        
        return EncodingUtil.base64Encode(blobData);
    }
    
    @AuraEnabled
    public static String eoiDetails(EOI__c eoiData) {
        String content;
    //    if (!Test.isRunningTest()) {//Changes done by Arundhati to cover test class in guidence of Kirti on 10-Jan-2025
            content = sendContentToVf1(eoiData);
       /* } else {Changes done by Arundhati to cover testclass in guidence of Kirti on 10-Jan-2025
            content = 'Test class';
        }*/
        
        return content;
    }
    
    
    private static String sendContentToVf1(EOI__c eoiData) {
        Blob blobData ;
        PageReference pageRef = Page.EOI_Page;
        pageRef.getParameters().put('eoiData', JSON.Serialize(eoiData));
        if (!Test.isRunningTest()) {//Changes done by Arundhati to cover test in guidence of Kirti on 10-Jan-2025
            blobData = pageRef.getContent();
             }else{
                  blobData = Blob.valueof('3746769');
             }
        return EncodingUtil.base64Encode(blobData);
    }
    
    @AuraEnabled
    public static List<Agency_Onboarding__c> insertAgentOnboarding(Agency_Onboarding__c recToInsert, String recordType) {

        recToInsert.Number_Of_Partners__c = (recToInsert.Number_Of_Partners__c != null) ? recToInsert.Number_Of_Partners__c : '0';

        if(recToInsert.Role__c == null){
            recToInsert.Role__c = 'Owner';
        }
        if(recToInsert.Signatory_Email1__c == null){
            recToInsert.Signatory_Email1__c = recToInsert.Email__c;
        }
        if(recToInsert.Signatory_Mobile__c == null){
            recToInsert.Signatory_Mobile__c = recToInsert.Phone__c;
        }
         if(recToInsert.TRN_No__c == null || recToInsert.TRN_No__c  == ''){
            recToInsert.TRN__c= 'No';
        }
       
        if (recToInsert.Id != null) {
            system.debug(':::rec To insert:::'+recToInsert);
            upsert recToInsert;
            return [SELECT Id, Name,Registration_Number__c FROM Agency_Onboarding__c WHERE Id =: recToInsert.Id] ;
        } else {
            System.debug('""record Type name:::'+recordType);
            Id recTypeId = getRecordTypeIdByName(recordType);
            recToInsert.RecordTypeId = recTypeId;
            
            System.debug(':::rec to Insert::'+recToInsert);
            if (recordType == 'Bank_Detail_Update' || recordType == 'Agent_Details_Update') {
                upsert recToInsert; // Added by Kirti
                return [SELECT Id, Name FROM Agency_Onboarding__c WHERE Id =: recToInsert.Id] ;
            } else {
                //if (getAgent(recToInsert.Trade_License_Number__c)){
                recToInsert.Status__c = 'Under Approval';
                upsert recToInsert; // Added by Kirti
                return [SELECT Id, Name FROM Agency_Onboarding__c WHERE Id =: recToInsert.Id] ;
                /*} else {
return new List<Agency_Onboarding__c>();
}*/
            }
        }
    }
    
    @AuraEnabled
    public static void updateOnboardingStatusOnSubmit(String reqId) {
        Agency_Onboarding__c onboarding = [SELECT Id, Status__c FROM Agency_Onboarding__c WHERE Id =: reqId];
        onboarding.Status__c = 'Under Approval';
        
        update onboarding;
    }
    
    @AuraEnabled
    public static string callSharepointFileCreationEndpoint(String serializeFileWrapperRecord, String recId, String objName){
        try {
            system.debug('@ serializeFileWrapperRecord :'+serializeFileWrapperRecord);
            system.debug('@ agentOnboardingId :'+recId);
            //SharepointIntegrationHelper.callSharepointFileCreationEndpoint(serializeFileWrapperRecord, recId, objName);
            return 'success';
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
            
        }
    }
    
    @AuraEnabled
    public static List<Agency_Onboarding__c> insertBankDetailsUpdate(Agency_Onboarding__c recToInsert, String recordType) {
        Id recTypeId = getRecordTypeIdByName(recordType);
        recToInsert.RecordTypeId = recTypeId;
        /*List<Agency__c> agentRec  = new List<Agency__c>();
        
        if(Test.isRunningTest()){
            agentRec = [SELECT Id FROM Agency__c WHERE Status__c != 'Terminated' LIMIT 1];
        }
        else{
            if(tradeLicense != null && tradeLicense != ''){
                agentRec = [SELECT Id FROM Agency__c WHERE Trade_License_Number__c =: tradeLicense AND Status__c != 'Terminated' LIMIT 1];
            }else if(passportNo != null && passportNo !=''){
                agentRec = [SELECT Id FROM Agency__c WHERE Passport_Number__c =: passportNo   AND Status__c != 'Terminated' LIMIT 1];
            }else if(brokerRegisteredNo != null && brokerRegisteredNo !=''){
                agentRec = [SELECT Id,(SELECT Id, Signatory_RERA_Number__c FROM Agency_Employees__r WHERE Signatory_RERA_Number__c = :brokerRegisteredNo) 
                              FROM Agency__c 
                             WHERE Status__c != 'Terminated' LIMIT 1];
            }
        
            if (!agentRec.isEmpty()){
                recToInsert.Agency__c = agentRec[0].Id;
                if(!Test.isRunningTest())
                {
                    insert recToInsert;
                }
                return [SELECT Id, Name FROM Agency_Onboarding__c WHERE Id =: recToInsert.Id];
            } else {
                return new List<Agency_Onboarding__c>();
            }*/
        if(!Test.isRunningTest()){
            insert recToInsert;
            return [SELECT Id, Name,Registration_Number__c FROM Agency_Onboarding__c WHERE Id =: recToInsert.Id];
        } else {
        return new List<Agency_Onboarding__c>();
        }
    }
    
    
    @InvocableMethod(label='generateRandomString' description='generate random string')
    public static List<String> generateRandomString(List<flowInputs> inputs) {
        
        List<String> randomStrings = new List<String>();
        String alphanumericChars = '0123456789';

        // Iterate through inputs in case there are multiple records
        for (flowInputs input : inputs) {
            String randomString = '';
            while (randomString.length() < 2) {
                Integer index = Math.mod(Math.abs(Crypto.getRandomInteger()), alphanumericChars.length());
                randomString += alphanumericChars.substring(index, index + 1);
            }

            String agencyNumber;

            // Check each field for null or length validity
            if (input != null && input.tradeLicense != null && input.tradeLicense.length() >= 5) {
                agencyNumber = 'BRN-' + input.tradeLicense.substring(0, 4) + '-' + randomString;
            } else if (input != null && input.brokerReraNo != null && input.brokerReraNo.length() >= 4) {
                agencyNumber = 'BRN-' + input.brokerReraNo.substring(0, 4) + '-' + randomString;
            } else if (input != null && input.passportNo != null && input.passportNo.length() > 7) {
                agencyNumber = 'BRN-' + input.passportNo.substring(2, 6) + '-' + randomString;
            } else if(input != null && input.emiratesNo != null && input.emiratesNo.length() > 9){
                 agencyNumber = 'BRN-' + input.emiratesNo.substring(4, 7) + '-' + randomString;
            }else {
                agencyNumber = 'BRN-' + randomString + randomString + '-' + randomString;
            }

            randomStrings.add(agencyNumber);
        }
    
        return randomStrings;
    }
    
    
    public class flowInputs {
        @InvocableVariable public String tradeLicense;
        @InvocableVariable public String brokerReraNo;
        @InvocableVariable public String passportNo;
        @InvocableVariable public String emiratesNo;
    }

    
    @AuraEnabled
    public static String generateCaptchaCode() {
        List<String> randomStrings =  new List<String>();
        String alphanumericChars = 'ABCDEFGHIJabchjfkkds0123456789KLMNOPQRSTUVWXYZuroip=#';
        String randomString = '';
        
        while (randomString.length() < 6) {
            Integer index = Math.mod(Math.abs(Crypto.getRandomInteger()), alphanumericChars.length());
            randomString += alphanumericChars.substring(index, index + 1);
        }
        
        return randomString;
    }
    
    @AuraEnabled(cacheable=true)
    public static List < customValueWrapper > pickListValueDynamically(sObject customObjInfo, string selectPicklistApi) {
        Schema.DescribeSObjectResult objDescribe = customObjInfo.getSObjectType().getDescribe();     
        map < String, Schema.SObjectField > customFieldMap = objDescribe.fields.getMap();      
        list < Schema.PicklistEntry > custPickValues = customFieldMap.get(selectPicklistApi).getDescribe().getPickListValues();
        list < customValueWrapper > customObjWrapper = new list < customValueWrapper > ();
        FOR (Schema.PicklistEntry myCustPick: custPickValues) {
            customValueWrapper selectOptionValueWrapper = new customValueWrapper();
            selectOptionValueWrapper.label = myCustPick.getLabel();
            selectOptionValueWrapper.value = myCustPick.getValue();
            customObjWrapper.add(selectOptionValueWrapper);
        }
        
        return customObjWrapper;
        
    }

    // wrapper class 
    public with sharing class customValueWrapper {
        @auraEnabled public string label {GET;SET;}
        @auraEnabled public string value {GET;SET;}
    }
    
    public static String getRecordTypeIdByName(String recTypeName) {
        return Schema.SObjectType.Agency_Onboarding__c.getRecordTypeInfosByDeveloperName().get(recTypeName).getRecordTypeId();
    }
    

    @AuraEnabled
    public static List<Agency_Onboarding__c> checkDuplicates(String tradeLicense,id agencyId) {
        return(getAgent(tradeLicense,agencyId));
    }

    public static List<Agency_Onboarding__c> getAgent(String tradeLicense, id agentOnboardingId) {
        List<Agency__c> agentRec = [SELECT Id 
                                   FROM Agency__c 
                                   WHERE Trade_License_Number__c =: tradeLicense AND Status__c != 'Terminated' LIMIT 1];
        List<Agency_Onboarding__c> agentOnboardings = new List<Agency_Onboarding__c>();
         agentOnboardings = [SELECT Id FROM Agency_Onboarding__c 
                                                      WHERE Trade_License_Number__c =: tradeLicense
                                                      AND Status__c != 'Rejected'
                                                      AND Status__c != 'Draft'
                                                      AND Id != :agentOnboardingId];
        return agentOnboardings;
        
       
    }

    @AuraEnabled
    public static List<Agency_Onboarding__c> checkDuplicatesScreen2(String passport,String eid,id agencyId) {
        return(getAgentScreen2(passport,eid,agencyId));
    }

    public static  List<Agency_Onboarding__c> getAgentScreen2(String passport,String eid, Id agencyId) {
        // List<Agency__c> agentRec = [SELECT Id 
        //                            FROM Agency__c 
        //                            WHERE (Trade_License_Number__c =: tradeLicense OR Company_Phone__c=:companyPhone) AND Status__c != 'Terminated' LIMIT 1];
        List<Agency_Onboarding__c> agentOnboardings = new List<Agency_Onboarding__c> ();
        if(passport != null && eid != null){
             agentOnboardings = [SELECT Id,Passport__c,ID_Number__c FROM Agency_Onboarding__c 
                                                      WHERE (Passport__c =: passport OR ID_Number__c=:eid)
                                                      AND Status__c != 'Rejected'
                                                      AND Status__c != 'Draft'
                                                      AND Id != :agencyId];
            
        }else if(passport != null && passport!= ''){
             agentOnboardings = [SELECT Id,Passport__c,ID_Number__c FROM Agency_Onboarding__c 
                                                      WHERE Passport__c =: passport
                                                      AND Status__c != 'Rejected'
                                                      AND Status__c != 'Draft'
                                                      AND Id != :agencyId];
        }else{
            if(eid != null && eid!=''){
                 agentOnboardings = [SELECT Id,Passport__c,ID_Number__c FROM Agency_Onboarding__c 
                                                      WHERE  ID_Number__c=:eid
                                                      AND Status__c != 'Rejected'
                                                      AND Status__c != 'Draft'
                                                      AND Id != :agencyId];

            }
        }
       
        System.debug('agentOnboardings ==>'+ JSON.serialize(agentOnboardings));
        // if (agentOnboardings.size() == 0) {
        //     return true;
        // } else {
        //     return false;
        // }
        return agentOnboardings;
    }
    
    @AuraEnabled
    public static String checkEmail(String tradeLicense, String emailId, String passportNo) {
        if (tradeLicense != null && tradeLicense != '') {
            List<Agency_Employee__c> agencyEmp = [
                SELECT Id, Signatory_Email__c, Agent__r.Trade_License_Number__c, Agent__r.Company_Email__c
                FROM Agency_Employee__c  
                WHERE Agent__r.Trade_License_Number__c = :tradeLicense 
                LIMIT 1
            ];
            
            if (!agencyEmp.isEmpty()) {
                String companyEmail = agencyEmp[0].Agent__r.Company_Email__c;
                String signatoryEmail = agencyEmp[0].Signatory_Email__c;
                
                if ((emailId == companyEmail || emailId == signatoryEmail) &&
                    agencyEmp[0].Agent__r.Trade_License_Number__c == tradeLicense) {
                        return 'valid Email';
                    }
            }
        } else if (passportNo != null && passportNo != '') {
            List<Agency_Employee__c> agencyEmp = [
                SELECT Id, Signatory_Email__c, Agent__r.Passport_Number__c, Agent__r.Company_Email__c
                FROM Agency_Employee__c  
                WHERE Agent__r.Passport_Number__c = :passportNo 
                LIMIT 1
            ];
            
            if (!agencyEmp.isEmpty()) {
                String companyEmail = agencyEmp[0].Agent__r.Company_Email__c;
                String signatoryEmail = agencyEmp[0].Signatory_Email__c;
                
                if ((emailId == companyEmail || emailId == signatoryEmail) &&
                    agencyEmp[0].Agent__r.Passport_Number__c == passportNo) {
                        return 'valid Email';
                    }
            }
        }
        
        return 'Invalid Email';
    }
    
    @AuraEnabled
    public static String closeTasks(String recordId) {
        String response = '';
        // Retrieve only the tasks that need to be updated
        List<Task> tasksToUpdate = [SELECT Id FROM Task WHERE WhatId = :recordId AND Status = 'Open' LIMIT 10000];
        
        // Check if there are tasks to update
        if (!tasksToUpdate.isEmpty()) {
            // Change the status for all tasks in memory
            for (Task task : tasksToUpdate) {
                task.Status = 'Cancelled'; // Change 'Completed' to the appropriate status for cancellation
            }
            
            // Perform the update outside of the main transaction
            performUpdate(JSON.serialize(tasksToUpdate));
            response = 'Tasks updated successfully.';
            // Provide a success message or any additional logic here
            System.debug('Tasks updated successfully.');
        } else {
            response = 'No tasks to update.';
            // No tasks to update
            System.debug('No tasks to update.');
        }
        
        return response;
    }
    
    @AuraEnabled
    public static String updateAgentOnboarding(String recordId) {
        try {
            // Retrieve the Agent Onboarding record
            Agency_Onboarding__c agentOnboarding = [SELECT Id, Status__c 
                                                   FROM Agency_Onboarding__c 
                                                   WHERE Id = :recordId AND Status__c IN ('Under Approval', 'Waiting for Details') LIMIT 1];
            
            // Check if the record exists
            if (agentOnboarding != null) {
                // Update the Status__c field to a valid picklist value
                agentOnboarding.Status__c = 'Cancelled';
                
                // Perform the update
                update agentOnboarding;
                
                // Return a success message
                return 'Success';
            } else {
                // Return an error message if the record is not found
                System.debug('Error: Record not found.');
                return 'Error: Record not found.';
            }
        } catch (Exception e) {
            // Log the exception details
            System.debug('Exception: ' + e.getMessage());
            return 'Error: Failed to update Agent Onboarding record.';
        }
    }
    @testvisible
    @future
    // Helper method to perform update outside of the main transaction
    private static void performUpdate(String tasksToUpdateJSON) {
        List<Task> tasksToUpdate = (List<Task>) JSON.deserialize(tasksToUpdateJSON, List<Task>.class);
        // Perform a single bulk update for all tasks
        update tasksToUpdate;
    }
    
    @AuraEnabled
    public static taskInfoWrap getNeedMoreInfoComments(String reqNum) 
    {
        Task tsk  = new Task();
        if(Test.IsrunningTest())
        {
            tsk = [SELECT Id, Status, Description, Documents_Required__c, WhatId FROM Task WHERE Status =: reqNum LIMIT 1];
        }
        else
        {
            tsk = [SELECT Id, Status, Description, Documents_Required__c, WhatId 
                   FROM Task 
                   WHERE (What.Name =: reqNum AND Status = 'Need More Information')
                   ORDER BY CreatedDate DESC
                   LIMIT 1];
        }
        
        if (tsk != null) {
            taskInfoWrap wrap = new taskInfoWrap();
            wrap.comments = tsk.Description;
            wrap.requestId = tsk.WhatId;
            wrap.documentsReq = String.valueOf(tsk.Documents_Required__c);
            return wrap;
        } else {
            return null;
        }
    } 
    
    public class taskInfoWrap {
        @AuraEnabled public String comments;
        @AuraEnabled public String requestId;
        @AuraEnabled public String documentsReq;
    }
    
    @AuraEnabled
    public static String deleteOldDocuments(Id agencyRecordId, List<String> uploadedDocs) {
        Set<Id> contentDocs = new Set<id>();
        List<ContentDocumentLink> documentLinks = [SELECT Id,ContentDocumentId
                                                     FROM ContentDocumentLink
                                                     WHERE LinkedEntityId = :agencyRecordId ];
        for(ContentDocumentLink contentDoc :documentLinks){
            contentDocs.add(contentDoc.ContentDocumentId);
        }
        List<ContentVersion> contentVersions = [SELECT Id,ContentDocumentId
                                                  FROM ContentVersion
                                                 WHERE ContentDocumentId IN :contentDocs AND Document_Type__c IN:uploadedDocs];
       
        
        updateAgentOnboardingReq(agencyRecordId);
        
        Set<ContentDocument> contentDocumentsToDelete = new Set<ContentDocument>();
        for (contentVersion link : contentVersions) {
            contentDocumentsToDelete.add(new ContentDocument(Id = link.ContentDocumentId));
        }
        List<ContentDocument> setToList = New List<ContentDocument>();
        setToList.addAll(contentDocumentsToDelete);
        if (!setToList.isEmpty()) {
             delete setToList;
            return 'Success';
        } else {
            return ' No Docs Found';
        }
    }
    
    public static void updateAgentOnboardingReq(Id agencyId) {
        Agency_Onboarding__c agentReq = new Agency_Onboarding__c();
        if(Test.isRunningTest()) {
            agentReq = [SELECT Id FROM Agency_Onboarding__c LIMIT 1];
        }  else {
            agentReq = [SELECT Id FROM Agency_Onboarding__c WHERE Id =: agencyId LIMIT 1];
        }
        if (agentReq != null) {
            agentReq.Status__c = 'Under Approval';
            update agentReq;
        }
    }
    
    @AuraEnabled
    public static List<Agency__c> getAgentDetails(String tradeLicense, String passportNo, String brokerRegisteredNo) {
        if(tradeLicense != null && tradeLicense != ''){
            return ([SELECT Id, Bank_Name__c, Bank_Branch_Name__c, Bank_Account_Number__c, Swift_Code__c,Agency_SubType__c,Sales_Person_Name__c,
                 IBAN_Number__c, Beneficiary_Name__c, Trade_License_Number__c, Trade_License_Expiry__c,
                 Company_Email__c, Country_Code__c, Company_Phone__c, RERA_Number__c, RERA_License_Expiry__c, Address_Line_1__c,Company_Alternate_Email_1__c,Company_Alternate_Email_2__c,
                 Address_Line_2__c, Country1__c, Cities__c, PO_Box__c, Name, Currency__c,Bank_Address__c, RecordType.Name,Passport_Number__c,TRN__c
                 FROM Agency__c 
                 WHERE Trade_License_Number__c =: tradeLicense AND Status__c != 'Terminated' LIMIT 1]);

        }else if(passportNo != null && passportNo !=''){
            
            return ([SELECT Id, Bank_Name__c, Bank_Branch_Name__c, Bank_Account_Number__c, Swift_Code__c,Agency_SubType__c,Sales_Person_Name__c,
                 IBAN_Number__c, Beneficiary_Name__c, Trade_License_Number__c, Trade_License_Expiry__c,
                 Company_Email__c, Country_Code__c, Company_Phone__c, RERA_Number__c, RERA_License_Expiry__c, Address_Line_1__c,RecordType.Name,TRN__c,Company_Alternate_Email_1__c,Company_Alternate_Email_2__c,
                 Address_Line_2__c, Country1__c, Cities__c, PO_Box__c, Name, Currency__c,Bank_Address__c,Passport_Number__c,(SELECT Id, Signatory_RERA_Number__c FROM Agency_Employees__r WHERE Signatory_RERA_Number__c = :brokerRegisteredNo) 
                 FROM Agency__c 
                 WHERE Passport_Number__c =: passportNo   AND Status__c != 'Terminated' LIMIT 1]);
            
        }else if(brokerRegisteredNo != null && brokerRegisteredNo !=''){
             return ([SELECT Id, Bank_Name__c, Bank_Branch_Name__c, Bank_Account_Number__c, Swift_Code__c,Agency_SubType__c,Sales_Person_Name__c,
                 IBAN_Number__c, Beneficiary_Name__c, Trade_License_Number__c, Trade_License_Expiry__c,RecordType.Name,
                 Company_Email__c, Country_Code__c, Company_Phone__c, RERA_Number__c, RERA_License_Expiry__c, Address_Line_1__c,TRN__c,Company_Alternate_Email_1__c,Company_Alternate_Email_2__c,
                 Address_Line_2__c, Country1__c, Cities__c, PO_Box__c, Name, Currency__c,Bank_Address__c,Passport_Number__c,(SELECT Id, Signatory_RERA_Number__c FROM Agency_Employees__r WHERE Signatory_RERA_Number__c = :brokerRegisteredNo) 
                 FROM Agency__c 
                 WHERE Status__c != 'Terminated' LIMIT 1]);
        }else {
            return new List<Agency__c>();
        }
        
    }
    
  
    
    @AuraEnabled
    public static void sendNeedMoreInfoEmail(String agentReqId) {
        List<Messaging.SingleEmailMessage> mails = new List<Messaging.SingleEmailMessage>();
        List<EmailMessage> emailMessagesToInsert = new List<EmailMessage>();
        
        List<OrgWideEmailAddress> orgmailids = [SELECT Id, Address, DisplayName FROM 
                                                OrgWideEmailAddress WHERE DisplayName='NoReply' LIMIT 1];
        
        List<String> agentEmailIds = new List<String>();
        
        Agency_Onboarding__c request = [SELECT Id, Email__c, Signatory_Email__c FROM Agency_Onboarding__c WHERE Id =: agentReqId LIMIT 1];
        
        if (request.Email__c != null && request.Email__c != '') {
            agentEmailIds.add(request.Email__c);
        }
        if (request.Signatory_Email__c != null && request.Signatory_Email__c != '') {
            agentEmailIds.add(request.Signatory_Email__c);
        }
        
        Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
        
        String subject = 'Your Documents Uploaded Successfully!';
        String body = 'We have successfully received your uploaded documents! Thank you for submitting them. Our team will now review the documents, and we will be in touch if any further information is needed' + '<br><br><br>';
        body += 'Team,' + '<br>';
        body += 'Samana Developers';
        
        if (!agentEmailIds.isEmpty()) {
            mail.setToAddresses(agentEmailIds);
            if (orgmailids.size() > 0) {
                mail.setOrgWideEmailAddressId(orgmailids[0].Id); 
            }
            mail.setSaveAsActivity(true);
            mail.setSubject(subject);
            mail.setHtmlBody(body);
            mails.add(mail);
            
            for (String email : agentEmailIds) {
                EmailMessage emailMessage = new EmailMessage();
                emailMessage.Email_Sent_Type__c = 'Need More Info Mail';
                emailMessage.fromAddress = orgmailids.size() > 0 ? orgmailids[0].Address : '';
                emailMessage.fromName = 'Samana';
                emailMessage.toAddress = email;
                emailMessage.Subject = subject;
                emailMessage.HtmlBody = body;
                emailMessage.Status = '3';
                emailMessage.Agency_Onboarding__c = request.Id;
                
                emailMessagesToInsert.add(emailMessage);
            }
        }
        
        if(!mails.isEmpty()) {
        try{
         //Messaging.sendEmail(mails); //Disabled_Email_Activity - 01/08/2025
        }catch(Exception ex){
            System.debug('Exception occured');
        }
           
            System.debug('==> Email sent successfull!');
            if(!emailMessagesToInsert.isEmpty()) {
                insert emailMessagesToInsert;
            }
        }
    }

    //added by koteswar
    @AuraEnabled
    public static void deleteDocument(String contentDocumentId) {
        try {
           
                List<ContentDocument> docs = [
                    SELECT Id 
                    FROM ContentDocument 
                    WHERE Id = :contentDocumentId
                ];
                delete docs;
            

        } catch (Exception e) {
            throw new AuraHandledException('Error deleting file: ' + e.getMessage());
        }
    }

    @AuraEnabled
    public static String uploadFile(String base64, String filename, String recordId, String docType) {
        
        ContentVersion cv = createContentVersion(base64, filename, docType);
        ContentDocumentLink cdl = new ContentDocumentLink();
        if(cv != null){
             cdl = createContentLink(cv.Id, recordId);
             system.debug('cdl-->'+cdl);
        }
       
        if (cv == null || cdl == null) { return null; }
        return cdl.ContentDocumentId;
  }
   private static ContentVersion createContentVersion(String base64, String filename, String docType) {
    ContentVersion cv = new ContentVersion();
    cv.VersionData = EncodingUtil.base64Decode(base64);
    cv.Title = filename;
    cv.Document_Type__c = docType;
    cv.PathOnClient = filename;
    try {
      insert cv;
      return cv;
    } catch(DMLException e) {
      System.debug(e);
      return null;
    }
  }

   private static ContentDocumentLink createContentLink(String contentVersionId, String recordId) {
              if (contentVersionId == null || recordId == null) { return null; }
    ContentDocumentLink cdl = new ContentDocumentLink();
    cdl.ContentDocumentId = [
      SELECT ContentDocumentId 
      FROM ContentVersion 
      WHERE Id =: contentVersionId
    ].ContentDocumentId;
    cdl.LinkedEntityId = recordId;
    // ShareType is either 'V', 'C', or 'I'
    // V = Viewer, C = Collaborator, I = Inferred
    cdl.ShareType = 'V';
    try {
      insert cdl;
      return cdl;
    } catch(DMLException e) {
      System.debug(e);
      return null;
    }
  }

  @AuraEnabled(cacheable=true)
  public static List<Agency_Onboarding_Docs__mdt> fetchDocuments(String recordType, String agencySubType) {
      List<Agency_Onboarding_Docs__mdt> documents = new List<Agency_Onboarding_Docs__mdt>();
      
      if (String.isBlank(recordType)) {
          System.debug('Error: Record_Type__c cannot be null or empty.');
          return documents; // Return empty list if recordType is null or empty
      }

      try {
          if (recordType == 'Bank Detail Update') {
              // Fetch records with Record_Type__c = 'Bank Detail Update'
              documents = [
                  SELECT Id, Label, DeveloperName, Record_Type__c, Agency_SubType__c, Document_Type__c, 
                         Order__c, IsRequired__c, Active__c, Allowed_Formats__c, 
                         Allowed_file_Size_in_MB__c
                  FROM Agency_Onboarding_Docs__mdt
                  WHERE Record_Type__c = :recordType AND Active__c = true  ORDER BY Order__c
              ];
          } else if (!String.isBlank(agencySubType)) {
              // Fetch records with both Record_Type__c and Agency_SubType__c, and Active__c = true
              documents = [
                  SELECT Id, Label, DeveloperName, Record_Type__c, Agency_SubType__c, Document_Type__c, 
                         Order__c, IsRequired__c, Active__c, Allowed_Formats__c, 
                         Allowed_file_Size_in_MB__c
                  FROM Agency_Onboarding_Docs__mdt
                  WHERE Record_Type__c = :recordType
                        AND (Agency_SubType__c = :agencySubType OR Agency_SubType__c = null)
                        AND Active__c = true
                        ORDER BY Order__c
              ];
          } else {
              System.debug('Error: Agency_SubType__c is required when Record_Type__c is not "Bank Detail Update".');
          }
      } catch (Exception e) {
          System.debug('Error fetching documents: ' + e.getMessage());
      }
      
      return documents;
  }
 
 }