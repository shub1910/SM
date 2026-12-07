public class deleteJointBuyersController {

    @AuraEnabled
    public static InitValue getJointBuyerForUnit(String unitId){
        InitValue result = new InitValue();
        List<JointBuyerWrapper> response= new List<JointBuyerWrapper>();
        
        Customer_Unit__C unit=[SELECT Id,Sales_Booking__c FROM Customer_Unit__C WHERE Id=: unitId LIMIT 1];
        result.salesBookingId = unit.Sales_Booking__c;
        result.unitId = unit.Id;
        List<CRM_Mandatory_Document__mdt> myMetadataRecords = [SELECT Id, Document_Type__c, Is_Required__c, Buyer_Type__c, Support_Process__c, Mode_of_payment__c FROM CRM_Mandatory_Document__mdt where Support_Process__c='Deletion of Joint Buyer'];
        result.docList = new List<DocList>();
    
        for(CRM_Mandatory_Document__mdt record : myMetadataRecords) {
            DocList tempDoc = new DocList();
            tempDoc.docName = record.Document_Type__c;
            tempDoc.required = record.Is_Required__c;
            result.docList.add(tempDoc);
        }

        try{
            for(Buyer__c b:[SELECT Id, Ownership_Percentage__c,UAE_Residence__c,Action_Type__c, Name, Email__c, Primary_Party__c FROM Buyer__c WHERE Sales_Booking__c=: unit.Sales_Booking__c AND Status__c != 'Inactive' Order By Primary_Party__c DESC]){
                JointBuyerWrapper wrapper= new JointBuyerWrapper();
                wrapper.buyerId= b.Id;
                wrapper.EmailId= b.Email__c;
                wrapper.OwnershipPercent= b.Ownership_Percentage__c;
                wrapper.isPrimary = b.Primary_Party__c;
                wrapper.Name=b.Name;
                wrapper.isUAEResident=b.UAE_Residence__c;

                response.add(wrapper);
                System.debug('wrapper: '+JSON.serialize(wrapper));
            }
        }catch(Exception e){
            System.debug(e.getMessage());
            System.debug(e.getStackTraceString());
        }

        System.debug('response: '+JSON.serialize(response));
        result.buyers = response;
        return result;
    }

    @AuraEnabled
    public static Map<String, Object> insertJointBuyer(String buyerInfoStr, Id caseId){
      boolean BypasssFlag = True;
      Map<String, Object> result = new Map<String, Object>();
     if(BypasssFlag){
       
        List<BuyerWrapper> buyerdetails = (List<BuyerWrapper>)JSON.deserialize(buyerInfoStr, List<BuyerWrapper>.class);
        List<Joint_Buyer__c> jointBuyersToInsert = new List<Joint_Buyer__c>();
		Set<Id> buyerIds = new Set<Id>();
        for(BuyerWrapper itr : buyerdetails){
            buyerIds.add(itr.buyerId);
        }
        Map<Id,Buyer__c> buyerMap;
            if(buyerIds.size() > 0){
                buyerMap = new Map<Id,Buyer__c>([SELECT id,name,Ownership_Percentage__c 
                                                                  FROM Buyer__c WHERE Id IN :buyerIds]);
               
         }
        for(BuyerWrapper itr : buyerdetails){
            Joint_Buyer__c tempBuyer = new Joint_Buyer__c(Case__c = caseId);
            tempBuyer.Buyer__c = itr.buyerId;
            tempBuyer.Ownership_Percentage__c = itr.ownershipPercent;
            if(buyerMap != null && buyerMap.containsKey(tempBuyer.Buyer__c)){
                tempBuyer.Old_Ownership_Percentage__c = buyerMap.get(tempBuyer.Buyer__c).Ownership_Percentage__c;
            }
            if(itr.isAdded != null && itr.isAdded) tempBuyer.Action_Type__c = 'Added';
            if(itr.isDeleted != null && itr.isDeleted)   tempBuyer.Action_Type__c = 'Deletion';
            if(itr.isRetained != null && itr.isRetained)  tempBuyer.Action_Type__c = 'Retained';
            jointBuyersToInsert.add(tempBuyer);
        }
        try {
            if(jointBuyersToInsert != null && !jointBuyersToInsert.isEmpty())   insert jointBuyersToInsert;
            result.put('status', 'success');
            result.put('payload', jointBuyersToInsert);
        } catch (Exception e) {
            result.put('status', 'error');
            result.put('payload', e.getMessage());
        }
        Case caseObj = [SELECT Id, Subject, CaseNumber,Sales_Booking__r.Project__r.Property_Status__c, RecordTypeId, RecordType.Name FROM Case WHERE Id = :caseId ];
                if(caseObj.Subject == null){
                    update new Case(Id = caseId,Property_Status__c = caseObj.Sales_Booking__r.Project__r.Property_Status__c, Subject = 'SR-'+(caseObj.RecordTypeId != null ? caseObj.RecordType.Name : '') + ' : ' + caseObj.CaseNumber);
                    // result.put('status', 'success');
                  BypasssFlag = False;
                
                }
           
     }
     return result;
    }

    @InvocableMethod(label='Delete Buyer as per customer request' description='Delete Buyer and Update Ownership Percentage on Buyers as per customer request.')
    public static void addOrdeleteJointBuyers(List<Id> caseIds) {
        List<Buyer__c> buyerListToInsert = new List<Buyer__c>();
        List<Buyer__c> buyerListToDelete = new List<Buyer__c>();
        try{
           // List<Joint_Buyer__c> jointBuyerList = [SELECT Id, Buyer__c, Buyer__r.Ownership_Percentage__c, Action_Type__c FROM Joint_Buyer__c WHERE Case__c IN :caseIds];
            List<Joint_Buyer__c> jointBuyerList = [SELECT Id, Buyer__c,Ownership_Percentage__c, Action_Type__c FROM Joint_Buyer__c WHERE Case__c IN :caseIds];//Chnages done by arundhati on 29-Nov-2024 for ownership percentage

            for(Joint_Buyer__c jbRec : jointBuyerList){
                if(jbRec.Buyer__c != NULL && jbRec.Action_Type__c == 'Retained'){
                    Buyer__c buyerRec = new Buyer__c();
                    buyerRec.Id = jbRec.Buyer__c;
                    buyerRec.Ownership_Percentage__c = jbRec.Ownership_Percentage__c;
                    buyerListToInsert.add(buyerRec);
                } else if(jbRec.Action_Type__c == 'Deletion'){
                    Buyer__c buyerRec = new Buyer__c(Id = jbRec.Buyer__c);
                    buyerRec.Ownership_Percentage__c = jbRec.Ownership_Percentage__c;
                    buyerRec.Status__c = 'Inactive';
                    buyerListToDelete.add(buyerRec);
                }
            }
            List<Relationship__c> relationshipRecord = [SELECT Id, Buyer__c FROM Relationship__c WHERE Buyer__c IN :buyerListToDelete];
          //  insert buyerListToInsert;
          update buyerListToInsert;//Chnages done by Arundhati on 29-Nov-2024
            update buyerListToDelete;// Added by Kirti
            delete relationshipRecord;// Added by Kirti
        } catch(Exception e){
            Exception__c ex = new Exception__c(Message__c = e.getMessage());
            insert ex;

            // throw new AuraHandledException(e.getMessage());
            throw e;
            
        }
    }

    @AuraEnabled
    public static Map<String, Object> saveCaseNDocument(List<String> documents, Id caseId){
        Map<String, Object> result = new Map<String, Object>();
        try {
            if(documents != null && !documents.isEmpty()){
                List<Document__c> documentsToUpdate = new List<Document__c>();
                for(String docId : documents){
                    if(docId != NULL){
                      /*  Document__c doc = new Document__c(id = docId);
                        doc.Case__c = caseId;
                        documentsToUpdate.add(doc);*/
                    }
                }
                if(documentsToUpdate.size() > 0)
                    update documentsToUpdate;
                result.put('status', 'success');
                result.put('payload-extra', 'documents added as well.');
            }

            Case caseObj = [SELECT Id, Subject, CaseNumber, RecordTypeId, RecordType.Name FROM Case WHERE Id = :caseId ];

            update new Case(Id = caseId, Subject = (caseObj.RecordTypeId != null ? caseObj.RecordType.Name : '') + ' : ' + caseObj.CaseNumber);
            result.put('status', 'success');
        } catch (Exception e) {
            result.put('status', 'error');
            result.put('payload-extra', e.getMessage());
        }

        return result;
    }
    @AuraEnabled
    public static Boolean getOQOODDetails(String unitId){
        
    	Customer_Unit__C unit=[SELECT Id,OQOOD__c FROM Customer_Unit__C WHERE Id=: unitId LIMIT 1];
        if(unit != null){
            return unit.OQOOD__c;
                }else{
                    return false;
                }
    }
    public class BuyerWrapper{
        @AuraEnabled 
        public Id buyerId {get; set;}
        @AuraEnabled
        public Decimal ownershipPercent{get;set;}
        @AuraEnabled
        public Boolean isAdded{get;set;}
        @AuraEnabled
        public Boolean isDeleted{get;set;}
        @AuraEnabled
        public Boolean isRetained{get;set;}
    }
    
    public class DocList{
        @auraEnabled
        public String docName;
        @auraEnabled
        public Boolean required;
    }

    public class JointBuyerWrapper{
        @AuraEnabled 
        public String buyerId {get; set;}
        @AuraEnabled
        public String EmailId {get;set;}
        @AuraEnabled
        public Decimal OwnershipPercent{get;set;}
        @AuraEnabled
        public String Name{get; set;}
        @AuraEnabled
        public Boolean isPrimary{get; set;}
        @AuraEnabled
        public List<DocList> docList;
        @AuraEnabled
        public Boolean isUAEResident{get;set;}
    }

    public class InitValue {
        @AuraEnabled
        public List<JointBuyerWrapper> buyers;
        @AuraEnabled
        public List<DocList> docList;
        @AuraEnabled
        public Id salesBookingId;
        @AuraEnabled
        public Id unitId;
    }

}