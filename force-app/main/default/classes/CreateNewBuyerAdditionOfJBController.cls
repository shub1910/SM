public with sharing class CreateNewBuyerAdditionOfJBController {
    
    @AuraEnabled(cacheable=true)
    public static Boolean isSalesAdmin() {
        String userProfileId = UserInfo.getProfileId();
        Profile userProfile = [SELECT Name FROM Profile WHERE Id =:userProfileId];
        System.debug('userProfile ==>'+ userProfile);
        Set<String> profileList = Constants.AllowedProfilesForJB;
        System.debug('profileList ==>'+ profileList);
        return profileList.contains(userProfile.Name);
    }

    @AuraEnabled
    public static Customer_Unit__c getSalesBookingSPAStatus(String salesBookingRecId) {
     //   Sales_Booking__c salesbookingId = [Select Id,Account__r.Id from Sales_Booking__c where Id =: salesBookingRecId];
    //  Customer_Unit__C unit=[SELECT Id,Sales_Booking__c,Account__c FROM Customer_Unit__C WHERE Sales_Booking__c=: salesBookingRecId AND Unit_Active__c = 'Yes' AND Sales_Booking__r.SPA_Generated__c = false AND Sales_Booking__r.OQOOD__c = false
    //  LIMIT 1];
    List<Customer_Unit__c> unit=[SELECT Id,Sales_Booking__c,Account__c FROM Customer_Unit__C WHERE Sales_Booking__c=: salesBookingRecId AND Sales_Booking__r.SPA_Signed_By_Buyer__c = false 
    LIMIT 1];
     system.debug('SPA not genrated and Unit not Active==>'+unit);
     if(unit.isEmpty()){
        throw new AuraHandledException('No Eligible Unit Found for this Sales Booking, Please create a SR for this.');
     }
     return !unit.isEmpty() ? unit[0] : null;
    }
    @AuraEnabled
    public static String getAccountRecordType(String salesBookingRecId) {
     //   Sales_Booking__c salesbookingId = [Select Id,Account__r.Id from Sales_Booking__c where Id =: salesBookingRecId];
        List<Account> accRec = [SELECT Id, RecordType.DeveloperName 
                          FROM Account 
                          WHERE Id IN (Select Account__c from Sales_Booking__c where Id =:salesBookingRecId)];

        return !accRec.isEmpty() ? accRec[0].RecordType.DeveloperName : null;
    }
    @AuraEnabled
    public static Customer_Unit__c getAccountIdAndUnitId(String salesBookingRecId) {

     //   Sales_Booking__c salesbookingId = [Select Id,Account__r.Id from Sales_Booking__c where Id =: salesBookingRecId];
     List<Customer_Unit__c> unit=[SELECT Id,Sales_Booking__c,Account__c FROM Customer_Unit__C WHERE Sales_Booking__c=: salesBookingRecId AND Unit_Active__c = 'Yes' AND Sales_Booking__r.SPA_Signed_By_Buyer__c = false LIMIT 1];
     if(unit.isEmpty()){
        throw new AuraHandledException('No Eligible Unit Found for this Sales Booking, Please create a SR for this.');
     }
        return !unit.isEmpty() ? unit[0] :null;
       
    }
    
    @AuraEnabled
    public static List<PicklistFieldDetails> getPicklistValueSet(){
        
        List<PicklistFieldDetails> lstPicklistField = new List<PicklistFieldDetails>();
        Schema.DescribeFieldResult fieldResult; 
        List<Schema.PicklistEntry> ple; 
        
        PicklistFieldDetails buyerType = new PicklistFieldDetails('buyerType');
        fieldResult = Buyer__c.Buyer_Type__c.getDescribe();
        ple = fieldResult.getPicklistValues();
        for( Schema.PicklistEntry pe : ple) {
            buyerType.picklistValueSet.add(new pickListValueSet(pe.getLabel(), pe.getValue()));
        }
        lstPicklistField.add(buyerType);
        PicklistFieldDetails nationality = new PicklistFieldDetails('nationality');
        fieldResult = Buyer__c.Nationality__c.getDescribe();
        ple = fieldResult.getPicklistValues();
        for( Schema.PicklistEntry pe : ple) {
            nationality.picklistValueSet.add(new pickListValueSet(pe.getLabel(), pe.getValue()));
        }
        lstPicklistField.add(nationality);
        PicklistFieldDetails country = new PicklistFieldDetails('country');
        fieldResult = Buyer__c.Country_of_Residence__c.getDescribe();
        ple = fieldResult.getPicklistValues();
        for( Schema.PicklistEntry pe : ple) {
            country.picklistValueSet.add(new pickListValueSet(pe.getLabel(), pe.getValue()));
        }
        lstPicklistField.add(country);
        PicklistFieldDetails mobileCodes = new PicklistFieldDetails('mobileCodes');
        fieldResult = Buyer__c.Country_Code__c.getDescribe();
        ple = fieldResult.getPicklistValues();
        for( Schema.PicklistEntry pe : ple) {
            mobileCodes.picklistValueSet.add(new pickListValueSet(pe.getLabel(), pe.getValue()));
        }
        lstPicklistField.add(mobileCodes);
        // PicklistFieldDetails type = new PicklistFieldDetails('requestType');
        // fieldResult = Case.Request_Type__c.getDescribe();
        // ple = fieldResult.getPicklistValues();
        // for( Schema.PicklistEntry pe : ple) {
        //     type.picklistValueSet.add(new pickListValueSet(pe.getLabel(), pe.getValue()));
        // }
        // lstPicklistField.add(type);
        // PicklistFieldDetails rst = new PicklistFieldDetails('requestSubType');
        // fieldResult = Case.Request_Sub_Type__c.getDescribe();
        // ple = fieldResult.getPicklistValues();
        // for( Schema.PicklistEntry pe : ple) {
        //     rst.picklistValueSet.add(new pickListValueSet(pe.getLabel(), pe.getValue()));
        // }
        // lstPicklistField.add(rst);
        PicklistFieldDetails relationType = new PicklistFieldDetails('relationType');
        fieldResult = Case.Relation_Type__c.getDescribe();
        ple = fieldResult.getPicklistValues();
        for( Schema.PicklistEntry pe : ple) {
            relationType.picklistValueSet.add(new pickListValueSet(pe.getLabel(), pe.getValue()));
        }
        lstPicklistField.add(relationType);
        PicklistFieldDetails title = new PicklistFieldDetails('title');
        fieldResult = Buyer__c.Title__c.getDescribe();
        ple = fieldResult.getPicklistValues();
        title.picklistValueSet.add(new pickListValueSet('None', ''));
        for( Schema.PicklistEntry pe : ple) {
            title.picklistValueSet.add(new pickListValueSet(pe.getLabel(), pe.getValue()));
        }
        lstPicklistField.add(title);
        PicklistFieldDetails jbCount = new PicklistFieldDetails('jbCount');
        for( Integer i =0; i<= 5; i++) {
            jbCount.picklistValueSet.add(new pickListValueSet(String.valueOf(i), String.valueOf(i)));
        }
        lstPicklistField.add(jbCount);
        PicklistFieldDetails channel = new PicklistFieldDetails('channel');
        fieldResult = Buyer__c.Channel__c.getDescribe();
        ple = fieldResult.getPicklistValues();
        for( Schema.PicklistEntry pe : ple) {
            channel.picklistValueSet.add(new pickListValueSet(pe.getLabel(), pe.getValue()));
        }
        lstPicklistField.add(channel);
        PicklistFieldDetails pfs = new PicklistFieldDetails('platformSource');
        fieldResult = Buyer__c.Platform_Source__c.getDescribe();
        ple = fieldResult.getPicklistValues();
        for( Schema.PicklistEntry pe : ple) {
            pfs.picklistValueSet.add(new pickListValueSet(pe.getLabel(), pe.getValue()));
        }
        lstPicklistField.add(pfs);
        PicklistFieldDetails medium = new PicklistFieldDetails('medium');
        fieldResult = Buyer__c.Medium__c.getDescribe();
        ple = fieldResult.getPicklistValues();
        for( Schema.PicklistEntry pe : ple) {
            medium.picklistValueSet.add(new pickListValueSet(pe.getLabel(), pe.getValue()));
        }
        lstPicklistField.add(medium);
        return lstPicklistField;
    }

    @AuraEnabled
    public static list<string> getDependantValuesOfChannel(string channelValue){
        map<string, set<string>> controllingInfo = new map<string, set<string>>();
        Schema.SObjectType objType = Schema.getGlobalDescribe().get('Buyer__c');
        Schema.DescribeSObjectResult describeResult = objType.getDescribe();
        Schema.DescribeFieldResult controllingFieldInfo = describeResult.fields.getMap().get('Channel__c').getDescribe();
        Schema.DescribeFieldResult dependentFieldInfo = describeResult.fields.getMap().get('Platform_Source__c').getDescribe();
        List<Schema.PicklistEntry> controllingValues = controllingFieldInfo.getPicklistValues();
        List<Schema.PicklistEntry> dependentValues = dependentFieldInfo.getPicklistValues();
        for(Schema.PicklistEntry currControllingValue : controllingValues){
            controllingInfo.put(currControllingValue.getValue(), new Set<String>());
        }
        for(Schema.PicklistEntry currDependentValue : dependentValues){
            String jsonString = JSON.serialize(currDependentValue);
            MyPickListInfo info = (MyPickListInfo) JSON.deserialize(jsonString, MyPickListInfo.class);
            String hexString = EncodingUtil.convertToHex(EncodingUtil.base64Decode(info.validFor));
            Integer baseCount = 0;
            for(Integer curr : hexString.getChars()){
                Integer val = (curr >= 65)?(curr - 65 + 10):(curr - 48);
                    if((val & 8) == 8){
                        controllingInfo.get(controllingValues[baseCount + 0].getValue()).add(currDependentValue.getLabel());
                    }
                if((val & 4) == 4){
                    controllingInfo.get(controllingValues[baseCount + 1].getValue()).add(currDependentValue.getLabel());
                }
                if((val & 2) == 2){
                    controllingInfo.get(controllingValues[baseCount + 2].getValue()).add(currDependentValue.getLabel());
                }
                if((val & 1) == 1){
                    controllingInfo.get(controllingValues[baseCount + 3].getValue()).add(currDependentValue.getLabel());
                }
                baseCount += 4;
            }
            system.debug('controllingInfo '+controllingInfo);
        }
        set<string> pickLists = new set<string>();
        list<string> pickListss = new list<string>();
        for(set<string> s : controllingInfo.values()){
            if(controllingInfo.containsKey(channelValue)){
                pickLists = (controllingInfo.get(channelValue));
            }
        }
        pickListss.addAll(pickLists);
        system.debug('ssssss > '+pickLists);
        if(!pickListss.isEmpty())
            return pickListss;
        else
            return null;
    }

    @AuraEnabled
    public static list<string> getDependantValuesOfPlatformSource(string sourceValue){
        map<string, set<string>> controllingInfo = new map<string, set<string>>();
        Schema.SObjectType objType = Schema.getGlobalDescribe().get('Buyer__c');
        Schema.DescribeSObjectResult describeResult = objType.getDescribe();
        Schema.DescribeFieldResult controllingFieldInfo = describeResult.fields.getMap().get('Platform_Source__c').getDescribe();
        Schema.DescribeFieldResult dependentFieldInfo = describeResult.fields.getMap().get('Medium__c').getDescribe();
        List<Schema.PicklistEntry> controllingValues = controllingFieldInfo.getPicklistValues();
        List<Schema.PicklistEntry> dependentValues = dependentFieldInfo.getPicklistValues();
        for(Schema.PicklistEntry currControllingValue : controllingValues){
            controllingInfo.put(currControllingValue.getValue(), new Set<String>());
        }
        for(Schema.PicklistEntry currDependentValue : dependentValues){
            String jsonString = JSON.serialize(currDependentValue);
            System.debug('jsonString ::::: '+ jsonString);
            MyPickListInfo info = (MyPickListInfo) JSON.deserialize(jsonString, MyPickListInfo.class);
            System.debug('info ::::: '+ info);
            String hexString = EncodingUtil.convertToHex(EncodingUtil.base64Decode(info.validFor));
            Integer baseCount = 0;
            for(Integer curr : hexString.getChars()){
                Integer val = (curr >= 65)?(curr - 65 + 10):(curr - 48);
                    if((val & 8) == 8){
                        controllingInfo.get(controllingValues[baseCount + 0].getValue()).add(currDependentValue.getLabel());
                    }
                if((val & 4) == 4){
                    controllingInfo.get(controllingValues[baseCount + 1].getValue()).add(currDependentValue.getLabel());
                }
                if((val & 2) == 2){
                    controllingInfo.get(controllingValues[baseCount + 2].getValue()).add(currDependentValue.getLabel());
                }
                if((val & 1) == 1){
                    controllingInfo.get(controllingValues[baseCount + 3].getValue()).add(currDependentValue.getLabel());
                }
                baseCount += 4;
            }
            system.debug('controllingInfo '+controllingInfo);
        }
        set<string> pickLists = new set<string>();
        list<string> pickListss = new list<string>();
        for(set<string> s : controllingInfo.values()){
            if(controllingInfo.containsKey(sourceValue)){
                system.debug('here');
                pickLists = (controllingInfo.get(sourceValue));
            }
        }
        system.debug('pickLists '+pickLists);
        pickListss.addAll(pickLists);
        system.debug('ssssss > '+pickLists);
        if(!pickListss.isEmpty())
            return pickListss;
        else
            return null;
    }

    public class MyPickListInfo{
        public String validFor;
    }
    
    @AuraEnabled
    public static DocumentsWrapper getDocumentsToUpload(){
        DocumentsWrapper obj = new DocumentsWrapper();
obj.lstIndividual = [SELECT Id, MasterLabel, Support_Process__c, Document_Type__c, Is_Required__c, Buyer_Type__c, Label,
                             Language, Person_Type__c 
                             FROM CRM_Mandatory_Document__mdt where Buyer_Type__c = 'Individual' AND Support_Process__c = 'Addition of Joint Buyer'];
         
        obj.lstCorporate = [SELECT Id, MasterLabel, Support_Process__c, Document_Type__c, Is_Required__c, Buyer_Type__c, Label,
                             Language, Person_Type__c
                             FROM CRM_Mandatory_Document__mdt where Buyer_Type__c = 'Corporate' AND Support_Process__c = 'Addition of Joint Buyer'];
obj.lstAdditionalDocs = [SELECT Id, MasterLabel, Support_Process__c, Document_Type__c, Is_Required__c, Buyer_Type__c, Label,
                                 Language, Person_Type__c
                                 FROM CRM_Mandatory_Document__mdt  where
                                 Support_Process__c = 'Addition of Joint Buyer' AND Buyer_Type__c = '' AND Document_Type__c = 'CRF'];

        return obj;
    }
    
    public class DocumentsWrapper{
        @AuraEnabled public List<CRM_Mandatory_Document__mdt> lstIndividual;
@AuraEnabled public List<CRM_Mandatory_Document__mdt> lstCorporate;
@AuraEnabled public List<CRM_Mandatory_Document__mdt> lstAdditionalDocs;
        
    }
    
    @AuraEnabled
    public static BuyersDetails getExistingBuyers(Id recId){
        
        BuyersDetails obj = new BuyersDetails();
Customer_Unit__c cu = [Select Id, Sales_Booking__c from Customer_Unit__c where Id = : recId limit 1];
obj.sb = [Select Id, SPA_Status__c from Sales_Booking__c where Id = : cu.Sales_Booking__c limit 1];
obj.lstJointBuyer = new List<Buyer__c>();
for(Buyer__c byr : [SELECT Id, Name, Buyer_Type__c, City__c, Date_of_Birth__c, Email__c, First_Name__c, Mobile__c, Primary_Party__c,
                            Party_Type__c, Last_Name__c, Company__c, Country_Code__c, Nationality__c, Country_of_Residence__c,
                            Passport_Number__c, Visa_Number__c, Trade_License_Expiry_Date__c, Trade_License_Number__c,
                            Country_of_Registration__c, Address_Line_1__c, Address_Line_2__c, Case__c, Action_Type__c, In_Process__c,
                            Ownership_Percentage__c, Passport_Expiry_Date__c, Visa_Expiry_Date__c
                            from Buyer__c where Sales_Booking__c = :obj.sb.Id ]){
                                
                                if(byr.Primary_Party__c){
                                    obj.primaryBuyer = byr;
                                }else{
                                    obj.lstJointBuyer.add(byr);  
                                }
                                
                            }
        
        return obj;
    }
    
    @AuraEnabled
    public static BuyersDetails createBuyer(BuyerWrapper primaryBuyer, List<BuyerWrapper> lstJointBuyers, SRInfo srInfoObj, List<String> lstDlt, List<JointBuyerWrapper> joinBuyerUpdateList){
    /*    try {
            System.debug('primaryBuyer ==>'+ JSON.serialize(primaryBuyer));
            System.debug('lstJointBuyers ==>'+ JSON.serialize(lstJointBuyers));
            System.debug('srInfoObj ==>'+ JSON.serialize(srInfoObj));
            System.debug('lstDlt ==>'+ JSON.serialize(lstDlt));
            System.debug('joinBuyerUpdateList ==>'+ JSON.serialize(joinBuyerUpdateList));
            BuyersDetails obj = new BuyersDetails();
            return obj;
        } catch (Exception ex) {
            System.debug('exception createBuyers =>'+ ex.getMessage());
            throw new AuraHandledException(ex.getMessage());
        }*/
        
        
        
        try{
            List<Sales_Booking__c> sbToUpdate =new List<Sales_Booking__c>();
           

            System.debug('primaryBuyer ==>'+ JSON.serialize(primaryBuyer));
            System.debug('lstJointBuyers ==>'+ JSON.serialize(lstJointBuyers));
            System.debug('srInfoObj ==>'+ JSON.serialize(srInfoObj));
            System.debug('lstDlt ==>'+ JSON.serialize(lstDlt));
            System.debug('joinBuyerUpdateList ==>'+ JSON.serialize(joinBuyerUpdateList));
          //  System.debug('check sr '+srInfoObj);
            
            if(lstDlt != null && lstDlt.size() > 0){
                Database.delete(lstDlt);
            }
            
            // creation of case record
          /*  RecordType caseRT = [Select Id , name from RecordType where name = 'Addition of Joint Buyer' limit 1];   
            Id accId;
            
            for(Account acc : [Select Id from Account where
                               Email_Address__c = : primaryBuyer.buyer.Email__c OR
                               Mobile_Number__c =: primaryBuyer.buyer.Mobile__c limit 1]){
                                   accId = acc.Id; 
                                   System.debug('Account found');
                               }
            
            Id recTypeId = null;
            system.debug('accID===> '+accId);

        
                Map<String, Id> accountRecordTypeMap = new Map<String, Id>();
                // Query RecordType object for Account record types
                List<RecordType> recordTypes = [
                    SELECT DeveloperName, Id 
                    FROM RecordType 
                    WHERE SObjectType = 'Account'
                ];
                // Populate the map with DeveloperName as key and Id as value
                for (RecordType rt : recordTypes) {
                    accountRecordTypeMap.put(rt.DeveloperName, rt.Id);
                }
        
            
            if(accId == null){
                Account acc = new Account();
                
                if(srInfoObj.buyerType == 'Individual'){
                  recTypeId =  accountRecordTypeMap.get('PersonAccount');
                  system.debug('Record Type == '+recTypeId);
                   // recTypeId = [SELECT Id, Name FROM RecordType WHERE SObjectType = 'Account' and Name = 'Person Account' limit 1][0].Id;
                        
                    acc.FirstName =  primaryBuyer.buyer.First_Name__c;
                    acc.LastName =  primaryBuyer.buyer.Last_Name__c;
                    acc.Date_of_Birth__c = primaryBuyer.buyer.Date_of_Birth__c;
                    acc.Country_of_Residence__c = primaryBuyer.buyer.Country_of_Residence__c;
                    acc.Passport_Number__c = primaryBuyer.buyer.Passport_Number__c;
                    acc.Nationality__c = primaryBuyer.buyer.Nationality__c;
                    acc.RecordTypeId = recTypeId;
                }else if(srInfoObj.buyerType == 'Corporate'){
                     recTypeId =  accountRecordTypeMap.get('Business_Account');
                  system.debug('Record Type == '+recTypeId);
                    //recTypeId = [SELECT Id, Name FROM RecordType WHERE SObjectType = 'Account' and Name = 'Business Account' limit 1][0].Id;
                    
                    acc.Name =  primaryBuyer.buyer.Name;
                    acc.Company_Registration_Date__c =primaryBuyer.buyer.Company_Registration_Date__c;
                    acc.Country_of_Registration__c = primaryBuyer.buyer.Country_of_Registration__c;
                    acc.Trade_License_Number__c = primaryBuyer.buyer.Trade_License_Number__c;
                    acc.Trade_License_Expiry_Date__c = primaryBuyer.buyer.Trade_License_Expiry_Date__c;
                    
                    acc.RecordTypeId = recTypeId;
                }
                
                acc.Email_Address__c =  primaryBuyer.buyer.Email__c;
                acc.Mobile_Country_Code__c = primaryBuyer.buyer.Country_Code__c;
                acc.Mobile_Number__c =  primaryBuyer.buyer.Mobile__c;
                
                acc.Address_Line_1__c = primaryBuyer.buyer.Address_Line_1__c;
                acc.Address_Line_2__c = primaryBuyer.buyer.Address_Line_2__c;
                acc.City__c = primaryBuyer.buyer.City__c;
                
                insert acc;
                System.debug('Creating Account '+acc);
                
                accId = acc.Id;
            }*/
            
             
            List<Customer_Unit__c> lstCUToUpsert = new List<Customer_Unit__c>();
            if(String.isBlank(srInfoObj.customerUnitId)){
                throw new AuraHandledException('Customer Unit Id is blank, Pleaes contact your system admin');
            }
            Customer_Unit__c cu = getCustomerUnit(srInfoObj.customerUnitId);
            lstCUToUpsert.add(cu);
            cu.Status__c = 'Assignment Pending with CRM';

            //New Sales Booking 
            Sales_Booking__c sb = getSalesBooking(cu.Sales_Booking__c);
            List<Document__c> documentLst = new List<Document__c>();
            Set<Id> alreadyProceededDocIdSet = new Set<Id>();   
            for(String docId : srInfoObj.additinalDocs){
                if(docId!=null){
                  /*  Document__c doc = new Document__c(Id = (Id)docId, Case__c = cse.Id);
                    System.debug('Check DOcument Id >>>>>>>> '+doc.Id);
                    alreadyProceededDocIdSet.add(doc.Id);
                    documentLst.add(doc);*/
                }
              
            }
            
            List<Buyer__c> existJbList = new List<Buyer__c>();
            existJbList = [SELECT Id FROM Buyer__c WHERE Sales_Booking__c =:sb.Id AND Primary_Party__c = FALSE];
            Decimal countofJb = existJbList.size() + 1;

            
            
          //  primaryBuyer.buyer.Account__c = accId;
           // primaryBuyer.buyer.Case__c = cse.Id;//Commented by Arundhati as case creation not needed on 30-Jan-2025
            primaryBuyer.buyer.Primary_Party__c = false;
            
            if(String.isEmpty(primaryBuyer.buyer.Id)){
                primaryBuyer.buyer.Buyer_Seq__c = 'JB'+countofJb;
                countofJb ++;
            }

            if(srInfoObj.buyerType == 'Individual'){
                primaryBuyer.buyer.Name = primaryBuyer.buyer.First_Name__c +' '+primaryBuyer.buyer.Last_Name__c;
            }else{
                primaryBuyer.buyer.Name = primaryBuyer.buyer.Authorized_Person_Name__c ;
            }
            System.debug('check buyer name >>>> '+primaryBuyer.buyer.Name);
            primaryBuyer.buyer.Sales_Booking__c = sb.Id;//Added by Arundhati on 30-Jan-2025
            Map<String,Decimal> existigBuyerId =new Map<String,Decimal>();
            system.debug('joinBuyerUpdateList====> '+joinBuyerUpdateList);
            //Process updated Ownership percent
            for(JointBuyerWrapper joinBuyerWrapperRec : joinBuyerUpdateList) {
                if(joinBuyerWrapperRec.actionType == 'Added' && 
                   joinBuyerWrapperRec.EmailId == primaryBuyer.buyer.Email__c &&
                   joinBuyerWrapperRec.OwnershipPercent != primaryBuyer.buyer.Ownership_Percentage__c) 
                {
                    primaryBuyer.buyer.Ownership_Percentage__c = joinBuyerWrapperRec.OwnershipPercent;
                    primaryBuyer.buyer.Status__c = 'Active';
                    primaryBuyer.buyer.New_Buyer__c = true;
                    Sales_Booking__c updateSb=new Sales_Booking__c();
                    updateSb.Id =sb.Id;
                    updateSb.New_Buyer_Added__c = true;
                    updateSb.New_Buyer_KYC_Done__c =false;
                    updateSb.New_Buyer_SPA_Generated__c =false;
                    sbToUpdate.add(updateSb);

                   // primaryBuyer.buyer.Sales_Booking__r.New_Buyer_Added__c = true;
                }  
                 if(joinBuyerWrapperRec.actionType == 'Retained' ) 
             {
                existigBuyerId.put(joinBuyerWrapperRec.buyerId,joinBuyerWrapperRec.OwnershipPercent);
               
             }
            }
            List<Buyer__c> buyerListToUpdate = new List<Buyer__c>();
            List<Buyer__c> buyerListToUpdateforJB = new List<Buyer__c>();
            list<buyer__c> buyerToUpdatePercentage = [Select id,Ownership_Percentage__c,Status__c from Buyer__c where Id In:existigBuyerId.keyset()];
            for(Buyer__c buyerPercent : buyerToUpdatePercentage){
                if(existigBuyerId.Containskey(buyerPercent.Id)){
                    buyerPercent.Ownership_Percentage__c =existigBuyerId.get(buyerPercent.Id);
                    buyerListToUpdate.add(buyerPercent);
                }
                
            }
           update buyerListToUpdate;
            upsert primaryBuyer.buyer;
            System.debug(primaryBuyer.buyer.Id);
            // Changes Added by Arundhati on 11-Nov-2024 to attach document to associated buyer
            List<ContentDocumentLink> newLinks = new List<ContentDocumentLink>();
        if(primaryBuyer.docList != null){
            for(DocList doc : primaryBuyer.docList){
                System.debug('>> '+doc);
                if(!String.isBlank(doc.docId) && !alreadyProceededDocIdSet.contains(doc.documentId)){
                
                 /*   Document__c docu = new Document__c();
                    docu.Buyer__c = primaryBuyer.buyer.Id;
                    docu.Id = doc.documentId;
                    //docu.Document_Type__c = doc.docName;
                    documentLst.add(docu);*/
                    //Chnages Commented by Arundhati on 20-Jan-2024
                    alreadyProceededDocIdSet.add(doc.documentId);
                    // Changes Added by Arundhati on 11-Nov-2024 to attach document to associated buyer
                    ContentDocumentLink linkForBuyer = new ContentDocumentLink();
                    linkForBuyer.ContentDocumentId = doc.docId;
                    linkForBuyer.LinkedEntityId = primaryBuyer.buyer.Id;
                    linkForBuyer.ShareType = 'V';
                    linkForBuyer.Visibility = 'AllUsers';
                    newLinks.add(linkForBuyer);
                    system.debug('Doc links=====>'+newlinks);
                    
                }
                
            }
        }          
            // logic for account creations jb
            Set<String> mobileNo = new Set<String>();
            Set<String> email = new Set<String>();
            
            for(BuyerWrapper jb : lstJointBuyers){
                if(!String.isBlank(jb.buyer.Email__c)){
                    email.add(jb.buyer.Email__c);
                }
                if(!String.isBlank(jb.buyer.Mobile__c)){
                    mobileNo.add(jb.buyer.Mobile__c);
                }
                
            }
            
            Map<String, Account> emailToAccountMap = new Map<String, Account>();
            Map<String, Account> phoneToAccountMap = new Map<String, Account>();
            
            for (Account acc : [SELECT Id, Email_Address__c, Mobile_Number__c FROM Account WHERE Email_Address__c IN :email OR Mobile_Number__c in :mobileNo]) {
                if(!String.isBlank(acc.Email_Address__c)){
                    emailToAccountMap.put(acc.Email_Address__c, acc);
                }
                if(!String.isBlank(acc.Mobile_Number__c)){
                    phoneToAccountMap.put(acc.Mobile_Number__c, acc);
                }
                
            }
            
          /*  List<Account> accJbs = new List<Account>();
            
            for(BuyerWrapper jb : lstJointBuyers){
                if(jb.buyer.Email__c != null && emailToAccountMap.containsKey(jb.buyer.Email__c)){
                    jb.acc = emailToAccountMap.get(jb.buyer.Email__c);
                }else if(jb.buyer.Mobile__c != null && phoneToAccountMap.containsKey(jb.buyer.Mobile__c)){
                    jb.acc = phoneToAccountMap.get(jb.buyer.Mobile__c);
                }else{
                    Account acc = new Account();
                    if(srInfoObj.buyerType == 'Individual'){
                         recTypeId =  accountRecordTypeMap.get('PersonAccount');
                        system.debug('Record Type == '+recTypeId);
                        acc.FirstName =  jb.buyer.First_Name__c;
                        acc.LastName =  jb.buyer.Last_Name__c;
                        acc.Date_of_Birth__c = jb.buyer.Date_of_Birth__c;
                        acc.Country_of_Residence__c = jb.buyer.Country_of_Residence__c;
                        acc.Passport_Number__c = jb.buyer.Passport_Number__c;
                        acc.Nationality__c = jb.buyer.Nationality__c;
                        System.debug('Record typeID===> '+recTypeId);
                        acc.RecordTypeId = recTypeId;

                    }else if(srInfoObj.buyerType == 'Corporate'){
                        recTypeId =  accountRecordTypeMap.get('Business_Account');
                        system.debug('Record Type == '+recTypeId);
                        acc.LastName =  jb.buyer.Name;
                        acc.Company_Registration_Date__c =jb.buyer.Company_Registration_Date__c;
                        acc.Country_of_Registration__c = jb.buyer.Country_of_Registration__c;
                        acc.Trade_License_Number__c = jb.buyer.Trade_License_Number__c;
                        acc.Trade_License_Expiry_Date__c = jb.buyer.Trade_License_Expiry_Date__c;
                        
                        acc.RecordTypeId = recTypeId;
                    }
                    
                    acc.Email_Address__c =  jb.buyer.Email__c;
                    acc.Mobile_Country_Code__c = jb.buyer.Country_Code__c;
                    acc.Mobile_Number__c =  jb.buyer.Mobile__c;
                    
                    acc.Address_Line_1__c = jb.buyer.Address_Line_1__c;
                    acc.Address_Line_2__c = jb.buyer.Address_Line_2__c;
                    acc.City__c = jb.buyer.City__c;
                    
                    
                    jb.acc = acc;
                    accJbs.add(acc);
                }
            }
	
            if(accJbs.size() > 0){
                insert accJbs;
            }            */
            
            // joint buyers
            List<Sales_Booking__c> sbToUpdateforJB=new List<Sales_Booking__c>();
            List<Buyer__c> jbList = new List<Buyer__c>();
          //  Map<String,Decimal> existigJBBuyerId =new Map<String,Decimal>();
            for(BuyerWrapper jb : lstJointBuyers){
                //Process updated Ownership percent
                for(JointBuyerWrapper joinBuyerWrapperRec : joinBuyerUpdateList) {
                    if(joinBuyerWrapperRec.actionType == 'Added' && 
                       joinBuyerWrapperRec.EmailId == jb.buyer.Email__c &&
                       joinBuyerWrapperRec.OwnershipPercent != jb.buyer.Ownership_Percentage__c) 
                    {
                        jb.buyer.Ownership_Percentage__c = joinBuyerWrapperRec.OwnershipPercent;
                        jb.buyer.Status__c = 'Active';
                        jb.buyer.New_Buyer__c =true;
                        Sales_Booking__c updateSb=new Sales_Booking__c();
                        updateSb.Id =sb.Id;
                        updateSb.New_Buyer_Added__c = true;
                        updateSb.New_Buyer_KYC_Done__c =false;
                        updateSb.New_Buyer_SPA_Generated__c =false;
                        sbToUpdateforJB.add(updateSb);
                       // jb.buyer.Sales_Booking__r.New_Buyer_Added__c = true;
                    }
                    if(joinBuyerWrapperRec.actionType == 'Retained' ) 
                    {
                       existigBuyerId.put(joinBuyerWrapperRec.buyerId,joinBuyerWrapperRec.OwnershipPercent);
                      
                    }
                }
                list<buyer__c> JbbuyerToUpdatePercentage = [Select id,Ownership_Percentage__c,Status__c from Buyer__c where Id In:existigBuyerId.keyset()];
                for(Buyer__c buyerPercent : JbbuyerToUpdatePercentage){
                    if(existigBuyerId.Containskey(buyerPercent.Id)){
                        buyerPercent.Ownership_Percentage__c =existigBuyerId.get(buyerPercent.Id);
                        buyerListToUpdateforJB.add(buyerPercent);
                    }
                    
                }
               
                
                if(srInfoObj.buyerType == 'Individual'){
                    jb.buyer.Name = jb.buyer.First_Name__c +' '+jb.buyer.Last_Name__c;
                }else{
                    jb.buyer.Name = jb.buyer.Authorized_Person_Name__c;
                }
               // jb.buyer.Account__c = jb.acc.Id;
              //  jb.buyer.Case__c = cse.Id;//Added by Arundhati on 13-Dec-2024
              //Commented by Arundhati as case creation not needed on 30-Jan-2025
                jb.buyer.Sales_Booking__c = sb.Id;//Added by Arundhati on 30-Jan-2025
                

                if(String.isEmpty(jb.buyer.Id)){
                    jb.buyer.Buyer_Seq__c = 'JB'+countofJb;
                    countofJb ++;
                }

                jbList.add(jb.buyer);
            }
           
            update sbToUpdate;
            update sbToUpdateforJB;
            update buyerListToUpdateforJB;
            upsert jbList;
            
            for(BuyerWrapper jb : lstJointBuyers){
               
                if(jb.docList != null){
                    for(DocList doc : jb.docList){
                        
                        if(!String.isBlank(doc.docId) && !alreadyProceededDocIdSet.contains(doc.documentId)){
                          /*  Document__c docu = new Document__c();
                            docu.Buyer__c = jb.buyer.Id;
                            docu.Id = doc.documentId;
                            System.debug('Check DOcument Id >>>>>>>> '+ docu.Id);
                            
                            documentLst.add(docu);*/
                            alreadyProceededDocIdSet.add(doc.documentId);
                            // Changes Added by Arundhati on 11-Nov-2024 to attach document to associated buyer
                            ContentDocumentLink linkForJointBuyer = new ContentDocumentLink();
                            linkForJointBuyer.ContentDocumentId = doc.docId;
                            linkForJointBuyer.LinkedEntityId = jb.buyer.Id;
                            linkForJointBuyer.ShareType = 'V';
                            linkForJointBuyer.Visibility = 'AllUsers';
                            newLinks.add(linkForJointBuyer);
                            system.debug('Doc links=====>'+newlinks);
                            
                        }
                    }
                }
            }
            if(documentLst!=null){
                update documentLst;

            }
            if (!newLinks.isEmpty()) {
                insert newLinks;
            }
            
            
            List<Joint_Buyer__c> jointBuyerInsertList = new List<Joint_Buyer__c>();
            Set<Id> buyerIds = new Set<Id>();
             for(JointBuyerWrapper joinBuyerWrapperRec : joinBuyerUpdateList) {
                 if(joinBuyerWrapperRec.actionType == 'Retained') {
                     buyerIds.add(joinBuyerWrapperRec.buyerId);
                 }
                 
            }
            Map<Id,Buyer__c> buyerMap;
            if(buyerIds.size() > 0){
                buyerMap = new Map<Id,Buyer__c>([SELECT id,name,Ownership_Percentage__c 
                                                                  FROM Buyer__c WHERE Id IN :buyerIds]);
               
            }
            //Process updated Ownership percent
            for(JointBuyerWrapper joinBuyerWrapperRec : joinBuyerUpdateList) {
              /*  if(joinBuyerWrapperRec.actionType == 'Retained') 
                {
                    Joint_Buyer__c jbForPrimary = new Joint_Buyer__c();
                    jbForPrimary.Buyer__c = joinBuyerWrapperRec.buyerId;
                    jbForPrimary.Case__c = cse.Id;//Commented by Arundhati as case creation not needed on 30-Jan-2025
                    jbForPrimary.Action_Type__c = 'Retained';
                    jbForPrimary.Ownership_Percentage__c = joinBuyerWrapperRec.OwnershipPercent;
                    if(buyerMap != null && buyerMap.containsKey(jbForPrimary.Buyer__c)){
                        jbForPrimary.Old_Ownership_Percentage__c = buyerMap.get(jbForPrimary.Buyer__c).Ownership_Percentage__c;
                    }
                    jointBuyerInsertList.add(jbForPrimary);
                } else if(joinBuyerWrapperRec.actionType == 'Added' && 
                          joinBuyerWrapperRec.EmailId == primaryBuyer.buyer.Email__c) 
                {
                    Joint_Buyer__c jbForPrimary = new Joint_Buyer__c();
                    jbForPrimary.Buyer__c = primaryBuyer.buyer.Id;
              //      jbForPrimary.Case__c = cse.Id;//Commented by Arundhati as case creation not needed on 30-Jan-2025
                    jbForPrimary.Action_Type__c = 'Added';
                    jbForPrimary.Ownership_Percentage__c = joinBuyerWrapperRec.OwnershipPercent;
                    jbForPrimary.Old_Ownership_Percentage__c = 0;
                    jointBuyerInsertList.add(jbForPrimary);
                }*/
                //Commented by Arundhati as case creation not needed on 30-Jan-2025
                
            }
            
            /*Joint_Buyer__c jbForPrimary = new Joint_Buyer__c();
			jbForPrimary.Buyer__c = primaryBuyer.buyer.Id;
            jbForPrimary.Case__c = cse.Id;
            jointBuyerInsertList.add(jbForPrimary);*/
            
            for(Buyer__c buyerRec : jbList) {
               /* for(JointBuyerWrapper joinBuyerWrapperRec : joinBuyerUpdateList) {
                    if(joinBuyerWrapperRec.actionType == 'Added' && 
                       joinBuyerWrapperRec.EmailId == buyerRec.Email__c) 
                    {
                        Joint_Buyer__c jbRec = new Joint_Buyer__c();
                        jbRec.Buyer__c = buyerRec.Id;
                      //  jbRec.Case__c = cse.Id;//Commented by Arundhati as case creation not needed on 30-Jan-2025
                        jbRec.Action_Type__c = 'Added';
                        jbRec.Ownership_Percentage__c = joinBuyerWrapperRec.OwnershipPercent;
                        jbRec.Old_Ownership_Percentage__c =0;
                        jointBuyerInsertList.add(jbRec);
                        system.debug(jbRec);
                    }
                }*/
            }
            
            if(!jointBuyerInsertList.isEmpty()) {
                INSERT jointBuyerInsertList;
            }
            
            BuyersDetails obj =new BuyersDetails();
          //  obj.caseId = cse.Id;//Commented by Arundhati as case creation not needed on 30-Jan-2025
            obj.success='success';
            
            return obj; 
        }catch(Exception e){
            System.debug('Exception Raised '+e.getLineNumber() +'     '+e.getMessage());
            
            BuyersDetails obj =new BuyersDetails();
            obj.success='error';
            
            return obj;
        }
        
    }
    
   
    
    public static Customer_Unit__c getCustomerUnit(Id recId){
        List<Customer_Unit__c> cu = [SELECT Id, Name, Building__c, Sales_Booking__c, Inventory__c, Status__c, 
                               Plot_No__c, Discount__c, Project__c, Project__r.Country__c, No_of_Bedrooms__c, Outstanding_Amont__c, Token_Amount_Paid_Date__c,
                               DP_Paid_Amount__c, Other_Charges__c, Parking_slot__c, Handover_Date__c, Dispute__c, Apartment_Type__c,
                               Unit_Type__c, Customer_Unit_Code__c, Mortgage__c, Account__c, Unit_Active__c, Furnitured__c, Floor_Code__c,
                               Sellable_Area_SQM__c, Plot_Area_in_Square_Meter__c, Master_Community__c, SPA_Status__c,
                               Actual_Snag_Completion_Date__c, Snag_Status__c, Snag_Submission_Date__c, EOI_Token_Amount__c, 
                               Snag_Received__c, Snag_Completion_Date__c, Agency_Name__c, Customer_Code__c, Registration_Fees_with_VAT__c, 
                               Sellable_Area_Sqft__c, Down_payment_amount__c, DLD_Fee_Number__c,
                               Discount_Amount_Number__c, Net_Amount_Number__c, Other_Charges_Number__c,
                               Selling_Price_Number__c, Token_Amount_Number__c, Unit_Price_Number__c, 
                               Registration_Fees_Number__c, Token_Amount_Paid_Number__c, VAT_Rate__c, VAT_Amount__c,
                               Signed_SPA_received_from_buyer__c, Balance_to_Pay__c, Paid_Amount__c, KYC_Done_Date__c, 
                               KYC_Done__c, Doc_OK__c, Agent_Email__c, DP_Balance_to_Pay__c, Selling_price_in_words__c, Selling_Price_Inclusive_VAT__c
                               FROM Customer_Unit__c
                               where Id = :recId limit 1
                              ];
        return !cu.isEmpty() ? cu[0] : null;
    }
    
    public static Sales_Booking__c getSalesBooking(Id recId){
        Sales_Booking__c sb = [SELECT Id, Name, Account_Number__c, Address__c, Address_2__c, Adminstrator__c, Agency__c, Unregistered_Agency_Name__c,
                                Agency_Type__c, Agent_Email__c, Agent_Short_Name__c, Agent_Representative__c, Agent_Type__c, Authorized_Officer__c,
                                Sales_Manager__c, Head_of_Sales__c, Approval_Level__c, Updated_Manager__c, Beneficiary_Name__c, Bulk_Deal__c, 
                                Created_by_Agent_Portal__c, Manager_Approved__c, Owner__c, Campaign_Name__c, City__c, Country__c, Country_of_Incorporation__c, 
                                Deal_Upload_Docs_Status__c, DER_No__c, First_Name__c, Document_Verification_Status__c, Last_Name__c, List_of_Units__c, 
                                Updated_HOS__c, Nationality__c, Passport_Number__c, Rejection_Reason__c, Sales_Person_Confirmation_Status__c, Token_Amount__c, 
                                Base_Price__c, Discount_Amount__c, Registration_Fees__c, Zip_Code_P_O_Box_No__c, Trade_License_Number__c, SPA_Generated__c, 
                                Deal_Status__c, Deal_Rejected_Date__c, Date_of_Incorporation__c, Deal_Submission_Date__c, Passport_Expiry_Date__c, 
                                Trade_License_Expiry_Date__c, Deal_Expired_Date_and_Time__c, Token_Acknowledgement__c, Email__c, Selling_Price__c,
                                No_of_Booked_Units__c, Shareholding__c, Time_available_until_timeout_hours__c, Mobile__c, Telephone__c, Net_Amount__c, 
                                Mode_of_Payment__c, Rejection_Status__c, Status__c, SPA_Status__c, Account__c, SPA_Verified_Date__c, Approval_Status__c, 
                                KYC_Done__c, Payment_Mode__c, Project__c, Project__r.Country__c, Sales_Type__c, AWB__c, Is_Request_For_Correction__c, Dispatch_Date__c, 
                                Delivery_Status__c, Assigned_Approver_1__c, Assigned_Approver_2__c, Downpayment_Due_Date__c, Commission_Eligibility__c, 
                                Sales_Executive_1__c, Sales_Executive_2__c, Verified__c, EOI__c, SPA_Verified__c, KYC_Done_Date__c, DP_Paid_Date__c, 
                                Exchange_Rate__c, SPA_Execution_Date__c, Legacy_Number__c, Dispatch_Type__c, Total_Booking_Amount_Number__c, 
                                Total_Token_Amount_Paid_Number__c, Currency__c, Exchange_Rate_BAM__c, Exchange_Rate_EUR__c, Exchange_Rate_USD__c, 
                                Exchange_Rate_GBP__c, ERP_ID__c, Exchange_Rate_QAR__c, Exchange_Rate_CNY__c, Other_Charges__c, Cancellation_Reason__c, 
                                Token_Amount_Paid_Date__c, SPA_Collected_By__c, Submitter_Comment__c, Sync_to_Broker_Portal__c, Project_Name__c, 
                                Account_Email__c, Response_Status__c, Courier_Name__c, Owner_Name__c, KYC_Rejected__c, KYC_Rejected_Date__c 
                                FROM Sales_Booking__c
                               where Id  = : recId limit 1
                              ];
        return sb;
    }
    
     
    @AuraEnabled
    public static List<JointBuyerWrapper> getJointBuyerForUnit(String salesBookingId){

      List<JointBuyerWrapper> response= new List<JointBuyerWrapper>();
      
      Customer_Unit__C unit=[SELECT Id,Sales_Booking__c FROM Customer_Unit__C WHERE Sales_Booking__c=: salesBookingId LIMIT 1];
                              
      try{
      for(Buyer__c b:[SELECT Id,Ownership_Percentage__c,Name,Email__c FROM Buyer__c WHERE Sales_Booking__c=: unit.Sales_Booking__c AND Status__c != 'Inactive']){
          JointBuyerWrapper wrapper= new JointBuyerWrapper();
          wrapper.buyerId= b.Id;
          wrapper.EmailId= b.Email__c;
          wrapper.OwnershipPercent= b.Ownership_Percentage__c;
          wrapper.Name=b.Name;
          wrapper.actionType = 'Retained';
          response.add(wrapper);

      }
      }catch(Exception e){
          System.debug(e.getMessage());
          System.debug(e.getStackTraceString());
      }

      return response;

  }

    @InvocableMethod(label='Add Buyer as per customer request' description='Add Buyer and Update Ownership Percentage on Buyers as per customer request.')
    public static void addOrdeleteJointBuyers(List<Id> caseIds) {
        List<Buyer__c> buyerListToUpsert = new List<Buyer__c>();
        List<Relationship__c> relationshipList = new List<Relationship__c>();
        try{
          /*  List<Joint_Buyer__c> jointBuyerList = [SELECT  Id, Ownership_Percentage__c, Buyer__c, 
                                                           Buyer__r.Ownership_Percentage__c, Action_Type__c, 
                                                           Case__r.Sales_Booking__c , Case__r.Sales_Booking__r.Account__c, Buyer__r.First_Name__c,Buyer__r.Last_Name__c,
                                                           Buyer__r.Country_of_Residence__c,Buyer__r.Country_Code__c,
                                                           Buyer__r.Nationality__c,Buyer__r.Passport_Number__c,
                                                           Buyer__r.Passport_Expiry_Date__c,Buyer__r.Sales_Booking__c,Buyer__r.Status__C,
                                                           Buyer__r.Email__c,Buyer__r.Mobile__c,Buyer__r.Id
                                                
                                                    FROM Joint_Buyer__c WHERE Case__c IN :caseIds AND Buyer__r.Status__C != 'Inactive'];*/
             List<Joint_Buyer__c> jointBuyerList = [SELECT  Id, Ownership_Percentage__c, Buyer__c, 
                                                    Buyer__r.Ownership_Percentage__c, Action_Type__c, 
                                                    Case__r.Sales_Booking__c , Case__r.Sales_Booking__r.Account__c, Buyer__r.First_Name__c,Buyer__r.Last_Name__c,
                                                    Buyer__r.Country_of_Residence__c,Buyer__r.Country_Code__c,
                                                    Buyer__r.Nationality__c,Buyer__r.Passport_Number__c,
                                                    Buyer__r.Passport_Expiry_Date__c,Buyer__r.Sales_Booking__c,Buyer__r.Status__C,
                                                    Buyer__r.Email__c,Buyer__r.Mobile__c,Buyer__r.Id
                                         
                                             FROM Joint_Buyer__c WHERE Case__c IN :caseIds AND Buyer__r.Status__C != 'Inactive'];
            for(Joint_Buyer__c jbRec : jointBuyerList){
                if(jbRec.Buyer__c != NULL && jbRec.Action_Type__c == 'Retained'){
                    Buyer__c buyerRec = new Buyer__c();
                    buyerRec.Id = jbRec.Buyer__c;
                    buyerRec.Ownership_Percentage__c = jbRec.Ownership_Percentage__c;
                    buyerListToUpsert.add(buyerRec);
                } else if(jbRec.Action_Type__c == 'Added'){
                    Buyer__c buyerRec = new Buyer__c();
                    buyerRec.Id = jbRec.Buyer__c;
                    buyerRec.Sales_Booking__c = jbRec.Case__r.Sales_Booking__c;
                    buyerRec.Ownership_Percentage__c = jbRec.Ownership_Percentage__c;
                    buyerRec.Status__c = 'Active';
                  
                    buyerListToUpsert.add(buyerRec);
                    Relationship__c relation = new Relationship__c();
                    relation.First_Name__c = jbRec.Buyer__r.First_Name__c;
                    relation.Last_Name__c = jbRec.Buyer__r.Last_Name__c;
                    relation.Country_of_Residence__c = jbRec.Buyer__r.Country_of_Residence__c;
                    relation.Country_Code__c = jbRec.Buyer__r.Country_Code__c;
                    relation.Nationality__c = jbRec.Buyer__r.Nationality__c;
                    relation.Passport_Number__c = jbRec.Buyer__r.Passport_Number__c;
                    relation.Passport_Expiry_Date__c = jbRec.Buyer__r.Passport_Expiry_Date__c;
                    relation.Buyer__c = jbRec.Buyer__r.Id;
                    relation.Sales_Booking_Id__c = jbRec.Buyer__r.Sales_Booking__c;
                    relation.Sales_Booking__c = jbRec.Buyer__r.Sales_Booking__c;
                    relation.Account__c = jbRec.Case__r.Sales_Booking__r.Account__c;
                    relation.Email__c = jbRec.Buyer__r.Email__c;
                    relation.Mobile__c = jbRec.Buyer__r.Mobile__c;
                   	relation.Role__c  = 'Joint Buyer';
                    relationshipList.add(relation);
                    }
                }
            
            upsert buyerListToUpsert;
			upsert  relationshipList;          
            
        } catch(Exception e){
            Exception__c ex = new Exception__c(Message__c = e.getMessage());
            insert ex;
            throw e;
        }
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
    public String buyerMobile{get; set;}
 	@AuraEnabled
    public String actionType{get; set;}
  }
    

    public class DraftedBuyerDetails{
        @AuraEnabled public Buyer__c primaryBuyer {get; set;}
        @AuraEnabled public List<Buyer__c> jointBuyers {get; set;}
        @AuraEnabled public List<Document__c> caseDocuments {get; set;}
        @AuraEnabled public Document__c buyerPOA {get; set;}
        @AuraEnabled public Document__c sellerPOA {get; set;}
        
    }
    
    public class PicklistFieldDetails{
        @AuraEnabled public String fieldLabel;
        @AuraEnabled public List<pickListValueSet> picklistValueSet= new List<pickListValueSet>();
        public PicklistFieldDetails(String fieldLabel){
            this.fieldLabel = fieldLabel;
        } 
    }
    
    public class pickListValueSet{
        @AuraEnabled public String label;
        @AuraEnabled public String value;
        public pickListValueSet(String label, String value){
            this.label = label;
            this.value = value;
        }
    }
    
    public class BuyersDetails{
        
        @AuraEnabled public List<Buyer__c> lstJointBuyer;
        @AuraEnabled public Buyer__c primaryBuyer;
        @AuraEnabled public Sales_Booking__c sb;
        @AuraEnabled public Id caseId;
        @AuraEnabled public String success;
    }
    
    public class SRInfo{
        @AuraEnabled public String cseId {get; set;}
        @AuraEnabled public String buyerType {get; set;}
        
        // @AuraEnabled
        // public String requestType {get; set;}
        
        // @AuraEnabled
        // public String suRequestType {get; set;}
        @AuraEnabled public String relation {get; set;}
        @AuraEnabled public Id customerUnitId {get; set;}
        @AuraEnabled public String caseRecordType {get; set;}
        @AuraEnabled public String buyerPOA {get; set;}
        @AuraEnabled public String sellerPOA {get; set;}
        @AuraEnabled public String untrackedAgency {get; set;}
        @AuraEnabled public String agencyId {get; set;}
        @AuraEnabled public Integer jointBuyersCount {get; set;}
        @AuraEnabled public Boolean isBuyerPOA {get; set;}
        @AuraEnabled public Boolean isSellerPOA {get; set;}
        @AuraEnabled public Boolean courtOrders {get; set;}
        @AuraEnabled public Boolean agencyAvailable {get; set;}
        @AuraEnabled public String caseStatus {get; set;} 
        
        @AuraEnabled public Decimal assignmentFee {get; set;}
        @AuraEnabled public Decimal balanceToPay {get; set;}
        @AuraEnabled public List<String> additinalDocs {get; set;}
        @AuraEnabled public Boolean assignmentFeeWaveOff {get; set;}
        @AuraEnabled public Boolean isCustomerPOA {get; set;}

        @AuraEnabled public Boolean isOqoodCopy {get; set;}
        
        
    }
    
    public class BuyerWrapper{
        @AuraEnabled public Buyer__c buyer {get; set;}
        @AuraEnabled public account acc {get; set;}
        @AuraEnabled public List<DocList> docList {get; set;}
    }
    
    public class DocList{
        @AuraEnabled public String docId {get; set;}
        @AuraEnabled public String docFileName {get; set;}
        @AuraEnabled public String docName {get; set;}
        @AuraEnabled public String documentId {get; set;}
        
    }
 
}