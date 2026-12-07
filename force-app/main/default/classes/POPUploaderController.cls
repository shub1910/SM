public without sharing class POPUploaderController {

    @AuraEnabled(cacheable=true)
    public static String getObjectName(String recordId) {
        String prefix = recordId != null ? recordId.substring(0, 3) : null;
        if (prefix == null) return null;
        Map<String, Schema.SObjectType> globalDescribe = Schema.getGlobalDescribe();
        for (String objectName : globalDescribe.keySet()) {
            if (globalDescribe.get(objectName).getDescribe().getKeyPrefix() == prefix) {
                return objectName;
            }
        }
        return null; // Object not found
    }

    @AuraEnabled(cacheable = true)
    public static List<ModeOfPayment> getPicklistValuesModeOfPayment(String recordId){
        try {
            String objectName = POPUploaderController.getObjectName(recordId);
            String fieldAPIName;
            if(objectName == 'Sales_Booking__c'){
                fieldAPIName = 'Mode_of_Payment__c';
            }else if(objectName == 'Case'){
                fieldAPIName = 'Mode_of_payment__c';
            }
            Schema.SObjectType sfObject = Schema.getGlobalDescribe().get(objectName);
            List<ModeOfPayment> mopList = new List<ModeOfPayment> ();
            for(String picVal : CommonUtility.getPicklistLabelsAndValues(sfObject , fieldAPIName).keySet()) {
                ModeOfPayment mop = new ModeOfPayment();
                mop.label = picVal;
                mop.value = picVal;
                mopList.add(mop);
            }
            return mopList;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    @AuraEnabled
    public static string getMopFromSB(String recordId){
        try {
            String objectName = POPUploaderController.getObjectName(recordId);
            if(objectName == 'Sales_Booking__c'){
                return [SELECT Id, Mode_of_Payment__c FROM Sales_Booking__c WHERE Id =:recordId LIMIT 1].Mode_of_Payment__c;
            }else if(objectName == 'Case'){
                return [SELECT Id, Mode_of_Payment__c FROM Case WHERE Id =:recordId LIMIT 1].Mode_of_Payment__c;
            }
            return '';
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    @AuraEnabled
    public static Decimal getTokenAmount(Id salesBookingId) {
        List<Customer_Unit__c> customerUnits = [
            SELECT Id, Inventory__r.Token_Amount_Number__c 
            FROM Customer_Unit__c 
            WHERE Sales_Booking__c = :salesBookingId
            LIMIT 1
        ];
        
        if (!customerUnits.isEmpty() && customerUnits[0].Inventory__r != null) {
            return customerUnits[0].Inventory__r.Token_Amount_Number__c;
        }
        throw new AuraHandledException('No token amount found for this booking');
    }

    @AuraEnabled
    public static Map<String, Object> getInitValues(Id recordId){
        try {
            Map<String, Object> result = new Map<String, Object>();

            Case caseObj = [SELECT Id,  Cheque_Number__c, Cheque_Date__c FROM Case WHERE Id =:recordId LIMIT 1];
            result.put('chequeNumber', caseObj.Cheque_Number__c);
            result.put('chequeDate', caseObj.Cheque_Date__c);
            return result;
            
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    @AuraEnabled
    public static Map<String, String> getUploadedFilesSize(List<String> contentVersionIds) {
        Map<String, String> fileSizes = new Map<String, String>();
        
        for(ContentVersion cv : [SELECT Id, ContentSize FROM ContentVersion WHERE Id IN :contentVersionIds]) {
            Decimal sizeMB = cv.ContentSize / (1024.0 * 1024.0);
            String sizeStr = sizeMB >= 1 ? 
                String.valueOf(sizeMB.setScale(2)) + ' MB' : 
                String.valueOf((cv.ContentSize / 1024.0).setScale(2)) + ' KB';
            fileSizes.put(cv.Id, sizeStr);
        }
        
        return fileSizes;
    }

    @AuraEnabled
    public static String savePOPDetails(
        Id recordId, 
        Decimal popAmount, 
        String paymentMode, 
        String chequeNumber, 
        String chequeDate, 
        List<Map<String, String>> fileData
    ) {
        Savepoint sp = Database.setSavepoint();
        try {
            String objectName = POPUploaderController.getObjectName(recordId);
            if(objectName == 'Sales_Booking__c'){
                Sales_Booking__c booking = new Sales_Booking__c(
                    Id = recordId,
                    No_POP_EOI__c = false,
                    Mode_of_Payment__c = paymentMode,
                    Total_Token_Amount_Paid_Number__c = Double.ValueOf(popAmount)

                );// POP_Token_Amount__c = popAmount,                Payment_Mode__c = paymentMode
                
                update booking;
            }else if(objectName == 'Case'){
                Case caseObj = new Case(Id = recordId, Mode_of_Payment__c = paymentMode);
                if(String.isNotBlank(chequeNumber)){
                    caseObj.Cheque_Number__c = chequeNumber;
                    caseObj.Cheque_Date__c = chequeDate;
                }
                update caseObj;
            }
            /* commented by teja
            Task[] uploadPOPtask=[SELECT Id,Status FROM task where Subject =: Samana_Constants.TOKEN_POP And WhatId =: recordId AND Status = 'Open'];
            User systemUser=[SELECT Id,Profile.Name  FROM user where Name= 'System User' And Profile.Name ='System Administrator' limit 1];
            if(!uploadPOPTask.isEmpty()){
                uploadPOPtask[0].Status = 'Completed';
                uploadPOPtask[0].OwnerId=systemUser.Id;
                update uploadPOPtask[0];
            }
            */
            List<ContentDocumentLink> cdLinks = new List<ContentDocumentLink>();
            
            for(Map<String, String> file : fileData) {
                String cvId = file.get('contentVersionId');
                if(String.isBlank(cvId)) continue;
                
                ContentVersion cv = [
                    SELECT ContentDocumentId 
                    FROM ContentVersion 
                    WHERE Id = :cvId
                    LIMIT 1
                ];
                ContentManagerController.updateDocTypeOnCV(cv.Id, 'Proof of Payment');
                
                ContentDocumentLink cdl = new ContentDocumentLink(
                    ContentDocumentId = cv.ContentDocumentId,
                    LinkedEntityId = recordId,
                    ShareType = 'V',
                    Visibility = 'AllUsers'
                );
                cdLinks.add(cdl);
            }
            
            if(!cdLinks.isEmpty()) {
                insert cdLinks;
            }
            
            return 'Success';
        } catch(Exception e) {
            Database.rollback(sp);
            throw new AuraHandledException(e.getMessage());
        }
    }


    public class ModeOfPayment {
        @AuraEnabled public String label { get; set; }
        @AuraEnabled public String value { get; set; }
    }
}