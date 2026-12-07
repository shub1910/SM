/***************************************************************************************************************************************************************************************************
 * Classname      :CustomerDetailsSrController
 * TestClasses      :
 * Author           :
 * ========================================================================
 * Ver      Date            Author               Description
 * V1.0     29-Nov-2024     Arundhati Bhure      Changes for getting all customer unit irrespective of unit status
 * V1.1     28-Oct-2025     Adarsh Puthalath     Invoice item types moved to Constants.cls
 * V2       03-Nov-2-25     Venkatesh            Added method(createCaseForRequest) for Request SR creation.
 *
 ****************************************************************************************************************************************************************************************************/
public class CustomerDetailsSrController {
    
    @auraEnabled(cacheable=true)
    public static Boolean checkForActiveCases(String accountId,  String srType){
        String statusLabel = System.Label.Closing_Values_For_Case;
        List<String> statusValues = statusLabel.split(',');
        List<Case> caseList = [SELECT Id, CaseNumber, Status FROM Case WHERE AccountId =: accountId AND  Status NOT IN: statusValues AND RecordType.Name =: srType];
        Boolean activeCasesFound = caseList.size() > 0 ? true : false;
        String bypass = System.Label.bypass_active_case_validation;
        activeCasesFound = bypass == 'true' ? false : activeCasesFound;
        return activeCasesFound;
    }

    @AuraEnabled(cacheable=true)
    public static Boolean checkForActiveCasesWithCU(String accountId, String customerUnitId,String srType){
        String statusLabel = System.Label.Closing_Values_For_Case;
        List<String> statusValues = statusLabel.split(',');
        List<Case> caseList = [SELECT Id, CaseNumber, Status FROM Case WHERE AccountId =: accountId AND Existing_Customer_Unit__c = :customerUnitId AND Status NOT IN: statusValues AND RecordType.Name =: srType];
        if(srType == 'Early Settlement Discount'){
            caseList = [SELECT Id, CaseNumber, Status FROM Case WHERE Existing_Customer_Unit__c = :customerUnitId AND Status NOT IN: statusValues AND RecordType.Name =: srType];
        }

        Boolean activeCasesFound = caseList.size() > 0;
        String bypass = System.Label.bypass_active_case_validation;
        if(bypass == 'true'){
            activeCasesFound = false;
        }
        //activeCasesFound = bypass == 'true' ? false : activeCasesFound;
        return activeCasesFound;
    }

    @AuraEnabled(cacheable= true)
    public static Integer getPaidPercentageThreshold(String labelName){
        Integer labelValue = 0;
        try {
            labelValue = Integer.valueOf(System.Label.Paid_Percentage_Check_Assignment);
            System.debug('labelValue ::::: '+ labelValue);
        } catch (Exception e) {
            System.debug('e.getMessage ::::: '+ e.getMessage());
            throw new AuraHandledException(e.getMessage());
        }
        return labelValue;
    }
    
    @AuraEnabled(cacheable=true)
    public static Decimal getPaidPercentageForAssignment(String projectPropertyStatus) {
        if (String.isBlank(projectPropertyStatus)) {
            throw new AuraHandledException('The projectPropertyStatus parameter cannot be null or blank.');
        }
        
        try {
            List<Check_Paid_Percentage_for_Assignment__mdt> records = [
                SELECT Id, Label, Allow_Percent__c, Project_Property_Status__c
                FROM Check_Paid_Percentage_for_Assignment__mdt
                WHERE Project_Property_Status__c = :projectPropertyStatus
            ];
            
            return records[0].Allow_Percent__c;
        } catch (Exception e) {
            throw new AuraHandledException('An error occurred while retrieving the data: ' + e.getMessage());
        }
    }
    
    @AuraEnabled
    public static List<CRM_Mandatory_Document__mdt> getDocumentsListForRecordType(String requestType){
        try {
            List<CRM_Mandatory_Document__mdt> docList = [SELECT Id, MasterLabel, Support_Process__c, Document_Type__c, Is_Required__c, Buyer_Type__c, Label,
                                 Language
                                 FROM CRM_Mandatory_Document__mdt  where
                                 Support_Process__c = :requestType];
            return docList.size() > 0 ? docList : null;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
    @AuraEnabled
    public static InfoWrapper getDelayHandoverData(String requestType){
        try {
            List<CRM_Mandatory_Document__mdt> myMetadataRecords = [SELECT Id, MasterLabel, Support_Process__c, Document_Type__c, Is_Required__c, Buyer_Type__c, Label,
                                 Language
                                 FROM CRM_Mandatory_Document__mdt  where
                                 Support_Process__c = :requestType];
            
            InfoWrapper wrapper = new InfoWrapper();
            
            for(CRM_Mandatory_Document__mdt record : myMetadataRecords) {
                DocList tempDoc = new DocList();
                tempDoc.docName = record.Document_Type__c;
                tempDoc.required = record.Is_Required__c;
                wrapper.docList.add(tempDoc);
            }
            return wrapper;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    // @AuraEnabled
    // public static InitialDetails getCustomerUnitDetails(Id recId, string requestType){
    //     try {
    //         return getInitialDetails(recId, requestType);
    //     } catch (Exception e) {
    //         throw new AuraHandledException(e.getMessage());
    //     }
    // }
    
    @AuraEnabled
    public static InitialDetails getInitialDetails(Id recId, string requestType) {
        System.debug ('requestType ===>' + requestType);
        
        
        InitialDetails obj = new InitialDetails();        
        obj.account = [SELECT Id, name, Nationality__c, Country__c,Mobile_Number_Masked__c,Email_Address_Masked__c, Mobile_Number__c , Passport_Number__c, PersonEmail, Email_Address__c,
                       Phone, Mobile_Country_Code__c, Address_Line_1__c, Address_Line_2__c, Address_Line_3__c, Address_Line_4__c
                       FROM Account WHERE Id =:recId limit 1];
        
        Set<String> excludedRecordTypes = new Set<String> {'Email', 'Bounce_Cheque', 'Copy of SPA', 'Amending Layout',  'EOI Refund', 'Executed SPA', 'Layout Amendment', 'Merge Unit', 'Oqood copy', 'Repurchase of new unit', 'Unit Layout', 'Rebate', 'Project News and Updates','Fund Transfer','Amendment of Payment Term','Receipt Multi Allocation','Receipt under Due Diligence'};       
        obj.lstRecordType  = [SELECT Id, Name FROM RecordType WHERE SObjectType = 'Case' and Name != 'Email' AND isActive = True AND Name NOT IN :excludedRecordTypes  Order By Name Asc];
        
        if(requestType == 'Deletion of Joint Buyer') {
            set<id> SalesBookingId=new set<id>();
            list<AggregateResult> buy = [select Count(Id),Sales_Booking__c from buyer__c where Sales_Booking__c !=null group by Sales_Booking__c having count(id)>1 ];
            for (AggregateResult ar : buy) {
                SalesBookingId.add((Id)ar.get('Sales_Booking__c'));
            }
            obj.lstCustomerUnit = [Select Id, Name, Sales_Booking__c from  Customer_Unit__c where Account__c = :recId AND Status__c = 'Sold' AND Unit_Active__c ='Yes' AND Sales_Booking__c  In : SalesBookingId];
        } else if(requestType == 'Addition of Joint Buyer' || requestType == 'Complaint' || requestType == 'Request') {
            obj.lstCustomerUnit = [SELECT Id, Name FROM Customer_Unit__c WHERE Account__c =:recId AND Unit_Active__c = 'Yes' ];
        } else if(requestType == 'Assignment(Resale)') { //Venkatesh for resale module
            List <Customer_Unit__c> cuList = [SELECT Id, Name, Selling_Price_Inclusive_VAT__c, 
                                              (SELECT Id, Invoice_Description__c, BalanceToPay__c, Due_Amount__c, 
                                              Invoice_Status__c,Amount_Paid__c,Payment_Term__c,
                                              Transaction_Type__r.SF_Transaction_Type_Name__c
                                              FROM Invoices__r WHERE Invoice_Category__c = 'Actual') 
                                              FROM Customer_Unit__c 
                                              WHERE Account__c =:recId AND Unit_Active__c ='Yes' AND Sales_Booking__r.Deal_Status__c = 'Sold' AND Sales_Booking__r.SPA_Status__c = 'SPA Executed'];
            Set<String> invoiceIds = new Set<String> ();
            
            for(Customer_Unit__c cu : cuList) {
                for(Invoice__c inv : cu.Invoices__r) {
                    invoiceIds.add(inv.Id);
                }
            }
            
            Map<String, Invoice__c> invMap = new Map<String, Invoice__c> ([SELECT Id, (SELECT Id, Item_Type__c FROM Invoice_Items__r) FROM Invoice__c WHERE Id IN :invoiceIds]);
            
            List<Customer_unit__c> customerUnit = new List<Customer_Unit__c> ();
            for(Customer_Unit__c cu :cuList) {
                //customerUnit.add(cu); //venkatesh
                Decimal insPaidAmount = 0.0;
                Decimal sellingPrice = cu.Selling_Price_Inclusive_VAT__c;
                Boolean AdminFeePaid = false;
                Boolean OqoodFeePaid = false;
                if(cu.Invoices__r != null) {
                    for(Invoice__c inv :cu.Invoices__r) { 
                        //Venkatesh for resale module
                        //for(Invoice_Item__c invIt : invMap.get(inv.Id)?.Invoice_Items__r) {
                            if(Constants.invoiceItemTypeAdminFees.contains(inv.Transaction_Type__r.SF_Transaction_Type_Name__c) && inv.Invoice_Status__c == Constants.INV_PAID_STATUS) //v1.1
                                AdminFeePaid = true;
                            if(Constants.invoiceItemTypeOqoodFees.contains(inv.Transaction_Type__r.SF_Transaction_Type_Name__c) && Constants.INV_PAID_STATUS.equalsIgnoreCase(inv.Invoice_Status__c)) //v1.1
                                OqoodFeePaid = true;
                            if(Constants.invoiceItemTypeInstallment.contains(inv.Transaction_Type__r.SF_Transaction_Type_Name__c) || inv.Payment_Term__c != null) //v1.1
                                insPaidAmount = insPaidAmount + inv.Amount_Paid__c;
                        //} 
                        /*if(Constants.ADMIN_FEE_DESC.equalsIgnoreCase(inv.Invoice_Description__c) && inv.Invoice_Status__c == Constants.INV_PAID_STATUS) AdminFeePaid = true;
                        if(Constants.OQOOD_FEE_DESC.equalsIgnoreCase(inv.Invoice_Description__c) && Constants.INV_PAID_STATUS.equalsIgnoreCase(inv.Invoice_Status__c)) OqoodFeePaid = true;
                        if(Constants.INS_DESC.equalsIgnoreCase(inv.Invoice_Description__c) || Constants.DP_DESC.equalsIgnoreCase(inv.Invoice_Description__c) || inv.Payment_Term__c != null) {
                            insPaidAmount = insPaidAmount + inv.Amount_Paid__c;
                        }*/
                    }
                    Decimal paidPecent = (insPaidAmount / sellingPrice) * 100;
                    System.debug('paidPecent ==>'+ paidPecent);
                    System.debug('AdminFeePaid ==>'+ AdminFeePaid);
                    System.debug('OqoodFeePaid ==>'+ OqoodFeePaid);
                    if(AdminFeePaid && OqoodFeePaid && paidPecent >= 40) {
                        Customer_unit__c custUnit = new Customer_Unit__c();
                        custUnit.Id = cu.Id;
                        custUnit.Name = cu.Name;
                        customerUnit.add(custUnit); //venkatesh
                    }
                } else {
                    continue;
                }
                
            }
            System.debug('customerUnit ==>'+ JSON.serialize(customerUnit));
            obj.lstCustomerUnit = customerUnit;
        } else if(requestType == 'Early Settlement Discount'){
            obj.lstCustomerUnit = [ Select Id,Account__c,DP_Paid__c, Name from Customer_Unit__c WHERE Account__c =:recId AND Unit_Active__c = 'Yes' ];
        }
         else {
            //obj.lstCustomerUnit = [ Select Id,Account__c,DP_Paid__c, Name from Customer_Unit__c WHERE Account__c =:recId AND Unit_Active__c = 'Yes' ];
            obj.lstCustomerUnit = [Select Id, Name from Customer_Unit__c where Account__c = :recId AND Unit_Active__c ='Yes' AND Paid_Percentage__c >= 0];
        }
        obj.buyerTypeValueSet = new List<PicklistValueSet>();
        Schema.DescribeFieldResult fieldResult;
        List<Schema.PicklistEntry> ple;
        fieldResult = Buyer__c.Buyer_Type__c.getDescribe();
        ple = fieldResult.getPicklistValues();
        for( Schema.PicklistEntry pe : ple) {
            PicklistValueSet temp = new PicklistValueSet();
            temp.label = pe.getLabel();
            temp.value = pe.getValue();
            obj.buyerTypeValueSet.add(temp);
        }
        
        obj.buyerNationalityValueSet = new List<PicklistValueSet>();
        
        fieldResult = Buyer__c.Nationality__c.getDescribe();
        ple = fieldResult.getPicklistValues();
        for( Schema.PicklistEntry pe : ple) {
            PicklistValueSet temp = new PicklistValueSet();
            temp.label = pe.getLabel();
            temp.value = pe.getValue();
            obj.buyerNationalityValueSet.add(temp);
        }
        
        obj.buyerCountryValueSet = new List<PicklistValueSet>();
        
        fieldResult = Buyer__c.Country_of_Residence__c.getDescribe();
        ple = fieldResult.getPicklistValues();
        for( Schema.PicklistEntry pe : ple) {
            PicklistValueSet temp = new PicklistValueSet();
            temp.label = pe.getLabel();
            temp.value = pe.getValue();
            obj.buyerCountryValueSet.add(temp);
        }
        return obj;
    }

    @AuraEnabled
    public static updateWrapper  createCaseForComplaint(String accountId, String existingUnit, String description, String requestType, String requestSubType,String status,List<DocUploadList> docList, boolean isCustomerPOA, string recordTypeName){
        updateWrapper wr = new updateWrapper();
        try{
            String recordTypeID = Schema.SObjectType.Case.getRecordTypeInfosByName().get(recordTypeName).getRecordTypeId();
            Customer_Unit__C cuRec = [SELECT Id, Name, Sales_Booking__c FROM Customer_Unit__c WHERE Id =: existingUnit];
            
            System.debug('existingUnit @@--' +existingUnit);
            
            Case newCase = new Case();
            newCase.AccountId = accountId;
            if(string.isNotBlank(existingUnit))
                newCase.Existing_Customer_Unit__c = existingUnit;
            newCase.Sales_Booking__c = cuRec.Sales_Booking__c;
            newCase.Description= description;
            newCase.Status = status;
            if(status == 'Submitted'){
                if(!isCustomerPOA){
                    newCase.Status = getFirstCaseStatusBasedOnRecordType(recordTypeName);
                } else {
                    newCase.Status = 'Pending for POA Validation';
                }
            }
            newCase.Origin = 'Salesforce';
            newCase.Is_Customer_POA__c = isCustomerPOA;
            newCase.recordTypeId = recordTypeID;
            if(requestType != null && requestSubType != null ){
                newCase.Complaint_Type__c = requestType;
                newCase.Complaint_Sub_Type__c = requestSubType;
            }
            insert newCase;
            
            newCase = [Select Id, CaseNumber from Case where Id = : newCase.Id limit 1];
            newCase.Subject = (recordTypeName == 'Request' ? 'SR-Request' : 'SR-Complaint') + ' : ' + String.valueOf(newCase.CaseNumber);
            System.debug('Check case subject >> '+newCase.Subject);
            update newCase;
            
            List<Document__c> docListToUpdate = new List<Document__c>();
            for (DocUploadList doc : docList) {
                if(doc.documentId != null){
                /*    Document__c docToUpdate = new Document__c();
                    docToUpdate.Id = doc.documentId;
                    docToUpdate.case__c = newCase.Id;
                    docListToUpdate.add(docToUpdate);*/
                }
            }
            if(!docListToUpdate.isEmpty())
                update docListToUpdate;
            
            wr.cs = newCase;
            wr.status = 'Success';
        } catch(Exception e){
            wr.cs = null;
            wr.status = 'Failed:'+e.getmessage();
            system.debug('error--'+e.getmessage());
            //throw new AuraHandledException(e.getMessage());
        }
        return wr;
    }
    
    //Venkatesh
    @AuraEnabled
    public static updateWrapper createCaseForRequest(String accountId, String existingUnit, String description, String requestType, String requestSubType,String status,List<DocUploadList> docList, boolean isCustomerPOA, string recordTypeName){
        updateWrapper wr = new updateWrapper();
        try{
            String recordTypeID = Schema.SObjectType.Case.getRecordTypeInfosByName().get(recordTypeName).getRecordTypeId();
            Customer_Unit__C cuRec = [SELECT Id, Name, Sales_Booking__c FROM Customer_Unit__c WHERE Id =: existingUnit];
            
            System.debug('existingUnit @@--' +existingUnit);
            
            Case newCase = new Case();
            newCase.AccountId = accountId;
            if(string.isNotBlank(existingUnit))
            newCase.Existing_Customer_Unit__c = existingUnit;
            newCase.Sales_Booking__c = cuRec.Sales_Booking__c;
            newCase.Description= description;
            newCase.Status = status;
            if(status == 'Submitted'){
                if(!isCustomerPOA){
                    newCase.Status = getFirstCaseStatusBasedOnRecordType(recordTypeName);
                } else {
                    newCase.Status = 'Pending for POA Validation';
                }
            }
            newCase.Origin = 'Salesforce';
            newCase.Is_Customer_POA__c = isCustomerPOA;
            newCase.recordTypeId = recordTypeID;
            if(requestType != null && requestSubType != null ){
                newCase.Complaint_Type__c = requestType;
                newCase.Complaint_Sub_Type__c = requestSubType;
            }
            insert newCase;
            
            newCase = [Select Id, CaseNumber from Case where Id = : newCase.Id limit 1];
            newCase.Subject = 'SR-Request' + ' : ' + String.valueOf(newCase.CaseNumber);
            System.debug('Check case subject >> '+newCase.Subject);
            update newCase;
            
            List<Document__c> docListToUpdate = new List<Document__c>();
            for (DocUploadList doc : docList) {
                if(doc.documentId != null){
                /* Document__c docToUpdate = new Document__c();
                    docToUpdate.Id = doc.documentId;
                    docToUpdate.case__c = newCase.Id;
                    docListToUpdate.add(docToUpdate);*/
                }
            }
            if(!docListToUpdate.isEmpty())
                update docListToUpdate;
            
            wr.cs = newCase;
            wr.status = 'Success';
        } catch(Exception e){
            wr.cs = null;
            wr.status = 'Failed:'+e.getmessage();
            system.debug('error--'+e.getmessage());
            //throw new AuraHandledException(e.getMessage());
        }
        return wr;
    }
    
    @AuraEnabled
    public static updateWrapper  createCaseForLayoutAmendment(String accountId, String existingUnit, String description, String status,List<DocUploadList> docList,string recordTypeName){ //boolean isCustomerPOA,
        updateWrapper wr = new updateWrapper();
        try{
            String recordTypeID = Schema.SObjectType.Case.getRecordTypeInfosByName().get(recordTypeName).getRecordTypeId();
            Case newCase = new Case();
            newCase.AccountId = accountId;
            if(string.isNotBlank(existingUnit))
                newCase.Existing_Customer_Unit__c = existingUnit;
            
            newCase.Description= description;
            newCase.Status = status;
            newCase.recordTypeId = recordTypeID;
            newCase.Origin = 'Salesforce';
            insert newCase;
            System.debug('newCase :: '+newCase);
            System.debug('docList :: '+docList);
            List<Document__c> docListToUpdate = new List<Document__c>();
            for (DocUploadList doc : docList) {
                System.debug('doc :: '+doc);
                if(doc.documentId != null){
                    Document__c docToUpdate = new Document__c();
                    docToUpdate.Id = doc.documentId;
                    docToUpdate.case__c = newCase.Id;
                    docListToUpdate.add(docToUpdate);
                }
            }
            System.debug('docListToUpdate :: '+docListToUpdate);
            if(!docListToUpdate.isEmpty())
                update docListToUpdate;
            
            wr.cs = newCase;
            wr.status = 'Success';
        } catch(Exception e){
            wr.cs = null;
            wr.status = 'Failed:'+e.getmessage();
            system.debug('error--'+e.getmessage());
            //throw new AuraHandledException(e.getMessage());
        }
        return wr;
    }
    
    @AuraEnabled
    public static updateWrapper  createCaseForGoldenVisa(String accountId, String description,String status,List<DocUploadList> docList,boolean isCustomerPOA,string requestType){
        updateWrapper wr = new updateWrapper();
        try{
            String recordTypeID = Schema.SObjectType.Case.getRecordTypeInfosByName().get(requestType).getRecordTypeId();
            
            Case newCase = new Case();
            newCase.AccountId = accountId;
            newCase.Description= description;
            newCase.Status = status;
            if(status == 'Submitted'){
                if(!isCustomerPOA){
                    newCase.Status = getFirstCaseStatusBasedOnRecordType(requestType);
                } else {
                    newCase.Status = 'Pending for POA Validation';
                }
            }
            newCase.recordTypeId = recordTypeID;
            newCase.Is_Customer_POA__c = isCustomerPOA;
            newCase.Origin = 'Salesforce';
            insert newCase;
            
            newCase = [Select Id, CaseNumber from Case where Id = : newCase.Id limit 1];
            newCase.Subject = requestType + ' : ' + String.valueOf(newCase.CaseNumber);
            System.debug('Check case subject >> '+newCase.Subject);
            update newCase;
            
            List<Document__c> docListToUpdate = new List<Document__c>();
            for (DocUploadList doc : docList) {
                if(doc.documentId != null){
                    Document__c docToUpdate = new Document__c();
                    docToUpdate.Id = doc.documentId;
                    docToUpdate.case__c = newCase.Id;
                    docListToUpdate.add(docToUpdate);
                }
            }
            if(!docListToUpdate.isEmpty())
                update docListToUpdate;
            wr.cs = newCase;
            wr.status = 'Success';
            
        } catch(Exception e){
            wr.cs = null;
            wr.status = 'Failed:'+e.getmessage();
            //throw new AuraHandledException(e.getMessage());
        }
        return wr;
    }
    
    @AuraEnabled
    public static updateWrapper  createCaseForDelayInHandover(String accountId, String description,String existingUnit,String status,List<DocUploadList> docList,boolean isCustomerPOA,string requestType){
        updateWrapper wr = new updateWrapper();
        try{
            String recordTypeID = Schema.SObjectType.Case.getRecordTypeInfosByName().get(requestType).getRecordTypeId();
            Customer_Unit__C cuRec = [SELECT Id, Name, Sales_Booking__c FROM Customer_Unit__c WHERE Id =: existingUnit];
            Case newCase = new Case();
            newCase.AccountId = accountId;
            newCase.Existing_Customer_Unit__c = existingUnit;
            newCase.Sales_Booking__c = cuRec.Sales_Booking__c;
            newCase.Description= description;
            newCase.Status = status;
            if(status == 'Submitted'){
                if(!isCustomerPOA){
                    newCase.Status = getFirstCaseStatusBasedOnRecordType(requestType);
                } else {
                    newCase.Status = 'Pending for POA Validation';
                }
            }
            newCase.recordTypeId = recordTypeID;
            newCase.Origin = 'Salesforce';
            insert newCase;
            
            newCase = [Select Id, CaseNumber from Case where Id = : newCase.Id limit 1];
            newCase.Subject = requestType + ' : ' + String.valueOf(newCase.CaseNumber);
            System.debug('Check case subject >> '+newCase.Subject);
            update newCase;
            
            List<Document__c> docListToUpdate = new List<Document__c>();
            for (DocUploadList doc : docList) {
                if(doc.documentId != null){
                    Document__c docToUpdate = new Document__c();
                    docToUpdate.Id = doc.documentId;
                    docToUpdate.case__c = newCase.Id;
                    docListToUpdate.add(docToUpdate);
                }
            }
            if(!docListToUpdate.isEmpty())
                update docListToUpdate;
            wr.cs = newCase;
            wr.status = 'Success';
            
        } catch(Exception e){
            wr.cs = null;
            wr.status = 'Failed:'+e.getmessage();
            //throw new AuraHandledException(e.getMessage());
        }
        return wr;
        
    }
    
    @AuraEnabled
    public static updateWrapper createNewCase(String accountId, String description,String existingUnit,String status,List<DocUploadList> docList,boolean isCustomerPOA, string requestType){
        updateWrapper wr = new updateWrapper();
        try{
            String recordTypeID = Schema.SObjectType.Case.getRecordTypeInfosByName().get(requestType).getRecordTypeId();
            Customer_Unit__C cuRec = [SELECT Id, Name, Sales_Booking__c FROM Customer_Unit__c WHERE Id =: existingUnit];
            Case newCase = new Case();
            newCase.AccountId = accountId;
            newCase.Existing_Customer_Unit__c = existingUnit;
            newCase.Sales_Booking__c = cuRec.Sales_Booking__c;
            newCase.Description= description;
            newCase.Status = status;
            if(status == 'Submitted'){
                if(!isCustomerPOA){
                    newCase.Status = getFirstCaseStatusBasedOnRecordType(requestType);
                } else {
                    newCase.Status = 'Pending for POA Validation';
                }
            }
            newCase.recordTypeId = recordTypeID;
            newCase.Is_Customer_POA__c = isCustomerPOA;
            newCase.Origin = 'Salesforce';
            insert newCase;
            
            newCase = [Select Id, CaseNumber from Case where Id = : newCase.Id limit 1];
            newCase.Subject = 'SR-'+ requestType + ' : ' + String.valueOf(newCase.CaseNumber);
            System.debug('Check case subject >> '+newCase.Subject);
            update newCase;
            
            // List<Document__c> docListToUpdate = new List<Document__c>();
            // for (DocUploadList doc : docList) {
            //     if(doc.documentId != null){
            //         Document__c docToUpdate = new Document__c();
            //         docToUpdate.Id = doc.documentId;
            //         docToUpdate.case__c = newCase.Id;
            //         docListToUpdate.add(docToUpdate);
            //     }
            // }
            // if(!docListToUpdate.isEmpty())
            //     update docListToUpdate;
            
            /*if(requestType == 'Executed SPA') {
                Task newTask = new Task();
                newTask.subject = 'Share executed copy with customer';
                newTask.whatId = newCase.Id;
                newTask.ownerId = UserInfo.getUserId();
                newTask.status = 'In progress';
                newTask.Priority = 'Normal';
                INSERT newTask;
            }*/
            wr.cs = newCase;
            wr.status = 'Success';
            
        } catch(Exception e){
            wr.cs = null;
            wr.status = 'Failed:'+e.getmessage();
            //throw new AuraHandledException(e.getMessage());
        }
        return wr;
        
    }
    
    @AuraEnabled
    public static updateWrapper createCaseForLitigation(Case caseDetails, String requestType) {
        updateWrapper wr = new updateWrapper();
        try {
            // Get the record type ID based on the provided requestType
            String recordTypeID = Schema.SObjectType.Case.getRecordTypeInfosByName().get(requestType).getRecordTypeId();
            
            // Query the Customer Unit record
            Customer_Unit__C cuRec = [SELECT Id, Name, Sales_Booking__c 
                                      FROM Customer_Unit__c 
                                      WHERE Id = :caseDetails.Existing_Customer_Unit__c];
            
            // Check if a similar case already exists
            List<Case> caseExist = [SELECT Id, Existing_Customer_Unit__c, Existing_Customer_Unit__r.dispute__c, recordTypeId 
                                    FROM Case 
                                    WHERE Existing_Customer_Unit__c = :caseDetails.Existing_Customer_Unit__c 
                                    AND recordTypeId = :recordTypeID 
                                    AND Status != 'Closed'];
            
            if (caseExist.size() > 0) {
                // Case already exists, set wrapper status to 'exist'
                wr.cs = null;
                wr.status = 'exist';
            } else {
                // Create a new Case record based on caseDetails and cuRec values
                Case newCase = new Case();
                newCase.AccountId = caseDetails.AccountId;
                newCase.Existing_Customer_Unit__c = caseDetails.Existing_Customer_Unit__c;
                newCase.Sales_Booking__c = cuRec.Sales_Booking__c;
                newCase.Description = caseDetails.Description;
                newCase.Status = caseDetails.Status;
                newCase.recordTypeId = recordTypeID;
                newCase.Origin = 'Salesforce';
                newCase.Litigation_Reason__c = caseDetails.Litigation_Reason__c;
                newCase.Court_Case__c = caseDetails.Court_Case__c;
                newCase.Court_Case_Details__c = caseDetails.Court_Case_Details__c;
                newCase.Stage__c = caseDetails.Stage__c;
                newCase.Settlement_Advised__c = caseDetails.Settlement_Advised__c;
                newCase.Final_Decision__c = caseDetails.Final_Decision__c;
                newCase.Litigation__c = true;
                newCase.Settled__c=false;
                
                insert newCase;
                
                // Update Case subject with Case number after insert
                newCase = [SELECT Id, CaseNumber FROM Case WHERE Id = :newCase.Id LIMIT 1];
                newCase.Subject ='SR-'+ requestType + ' : ' + String.valueOf(newCase.CaseNumber);
                System.debug('Check case subject >> ' + newCase.Subject);
                update newCase;
                
                // Update Litigation__c to true on Customer Unit
                cuRec.Litigation__c = true;
                update cuRec;
                
                // Set wrapper status to 'Success'
                wr.cs = newCase;
                wr.status = 'Success';
            }
            
        } catch (Exception e) {
            // Handle exceptions and set wrapper status to 'Failed'
            wr.cs = null;
            wr.status = 'Failed: ' + e.getMessage();
        }
        return wr;
    }
    
    @AuraEnabled
    public static updateWrapper createCaseForUpgradeDowngrade(Case caseDetails) {
        updateWrapper wr = new updateWrapper();
        try {
            // Get the record type ID based on the provided requestType
            //String recordTypeID = Schema.SObjectType.Case.getRecordTypeInfosByName().get(requestType).getRecordTypeId();
            
            // Query the Customer Unit record
            Customer_Unit__C cuRec = [SELECT Id, Name, Sales_Booking__c 
                                      FROM Customer_Unit__c 
                                      WHERE Id = :caseDetails.Existing_Customer_Unit__c];
            
            // Check if a similar case already exists
            List<Case> caseExist = [SELECT Id, Existing_Customer_Unit__c, Existing_Customer_Unit__r.dispute__c, recordTypeId 
                                    FROM Case 
                                    WHERE Existing_Customer_Unit__c = :caseDetails.Existing_Customer_Unit__c 
                                    AND recordTypeId = :caseDetails.RecordTypeId 
                                    AND Status != 'Closed'];
            
            if (caseExist.size() > 0) {
                // Case already exists, set wrapper status to 'exist'
                wr.cs = null;
                wr.status = 'exist';
            } else {
                // Create a new Case record based on caseDetails and cuRec values
                Case newCase = new Case();
                newCase.AccountId = caseDetails.AccountId;
                newCase.Existing_Customer_Unit__c = caseDetails.Existing_Customer_Unit__c;
                newCase.Sales_Booking__c = cuRec.Sales_Booking__c;
                newCase.Description = caseDetails.Description;
                newCase.Status = caseDetails.Status;
                newCase.recordTypeId = caseDetails.RecordTypeId;
                newCase.Origin = 'Salesforce';
                newCase.Is_Customer_POA__c = caseDetails.Is_Customer_POA__c;
                newCase.Request_Type__c=caseDetails.Request_Type__c ;
                insert newCase;
                
                // Update Case subject with Case number after insert
                newCase = [SELECT Id, CaseNumber FROM Case WHERE Id = :newCase.Id LIMIT 1];
                newCase.Subject = 'SR-Upgrade/Downgrade' + ' : ' + String.valueOf(newCase.CaseNumber);
                System.debug('Check case subject >> ' + newCase.Subject);
                update newCase;
                
                // Set wrapper status to 'Success'
                wr.cs = newCase;
                wr.status = 'Success';
            }
            
        } catch (Exception e) {
            // Handle exceptions and set wrapper status to 'Failed'
            wr.cs = null;
            wr.status = 'Failed: ' + e.getMessage();
        }
        return wr;
    }
    
    @AuraEnabled
    public static string getFirstCaseStatusBasedOnRecordType(String recordTypeName){
        try {
            switch on recordTypeName {
                when 'Addition of Joint Buyer' {
                    return 'Submitted';
                }
                when 'Deletion of Joint Buyer' {
                    return 'Submitted';
                }
                when 'Delay in Unit Handover' {
                    return 'Send Project updates';
                }
                when 'Lost SPA' {
                    return 'Pending for SPA Generation';
                }
                when 'Golden Visa' {
                    return 'Share copy of documents';
                }
                when 'Executed SPA' {
                    return 'Send Executed SPA';
                }
                when 'Copy of SPA' {
                    return 'Download Copy of SPA';
                }
                when 'Oqood copy' {
                    return 'Download Copy of Oqood';
                }
                when 'Unit Layout' {
                    return 'Download Unit Layout';
                }
                when 'Repurchase of a new unit' {
                    return 'Submitted';
                }
                when 'Complaint' {
                    return 'Complaint Analysis';
                }
                when 'Request' {
                    return 'Request Analysis';
                }
                when 'Project News and Updates' {
                    return 'Updates from Development Team';
                }
                when else {
                    return 'Submitted';
                }
            }
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
    @AuraEnabled
    public static InfoWrapper getCustomerUnitDetails(Id recId,string requestType){
        Customer_Unit__c cu =[Select Id , Name, Project__c, Project__r.Name, Project__r.Country__c, SPA_Execution_Date__c,Mortgage__c,
                              Project__r.Project_City__c, Project__r.TRN__c, Commission_Status__c, Sellable_Area_Sqft__c, 
                              Discount_Amount_Number__c, Other_Charges_Number__c, SPA_Status__c, Paid_Percentage__c, 
                              Apartment_Type__c, Building_Name__c, Unit_Type__c, Status__c,Unit_Active__c,
                              No_of_Bedrooms__c, Paid_Amount__c, Selling_Price_Number__c, Token_Amount_Number__c,
                              Agency_Name__c, Outstanding_Amont__c, Balance_to_Pay__c, Dispute__c,  
                              Project__r.Completion__c, Project__r.Seller_Name__c, Project__r.Starting_Price_Number__c, Project__r.Property_Status__c,
                              Project__r.Tenure__c, Project__r.Assignment_Fee_Off_Plan__c, Project__r.Anticipated_Completion_Date__c,
                              Project__r.RERA_Location_Area__c, Sales_Booking__c, Project__r.Project_Currency__c,
                              Sales_Booking__r.Sales_Type__c, Sales_Booking__r.Base_Price__c, Inventory__c,
                              Inventory__r.Area_sqft__c, Inventory__r.Usage_Type__c,
                              Building__r.Construction_Status__c, Building__c
                              
                              from Customer_Unit__c where Id = :recId];
        
        InfoWrapper obj = new InfoWrapper();
        obj.cu = cu;
        
        for(Payment_Plan__c pp : [Select Id, Building__c, Name from Payment_Plan__c where Building__c = :cu.Building__c 
                                  AND Active__c = true
                                  limit 1]){
            obj.pp = pp;
        }
        obj.docList = getdoclist(requestType);
        return obj;
    }
    @AuraEnabled
    public static list<DocList> getdoclist(string requestType){
        list<DocList> doclist = new list<DocList>();
        /* List<CRM_Mandatory_Document__mdt> myMetadataRecords = new List<CRM_Mandatory_Document__mdt>();
        if(requestType == 'Complaint' || requestType =='Deletion of Joint Buyer') {
            myMetadataRecords = [SELECT Id, Document_Type__c, Is_Required__c,Buyer_Type__c,Support_Process__c FROM CRM_Mandatory_Document__mdt where Support_Process__c='COCD' and (Document_Type__c = 'CRF' or Document_Type__c = 'Customer POA')];
        } else if(requestType == 'Golden Visa'){
            myMetadataRecords = [SELECT Id, Document_Type__c, Is_Required__c,Buyer_Type__c,Support_Process__c FROM CRM_Mandatory_Document__mdt where Support_Process__c='COCD' and (Document_Type__c = 'CRF' or Document_Type__c = 'PASSPORT' or Document_Type__c = 'Customer POA')];
        } else if(requestType == 'Delay in Unit Handover'){
            myMetadataRecords = [SELECT Id, Document_Type__c, Is_Required__c,Buyer_Type__c,Support_Process__c FROM CRM_Mandatory_Document__mdt where Support_Process__c='COCD' and (Document_Type__c = 'CRF' or Document_Type__c = 'Customer POA')];
        } else if(requestType == 'Project News and Updates' || requestType == 'Oqood copy' ||
        requestType == 'Unit Layout' || requestType == 'Copy of SPA' || requestType == 'Executed SPA'
        ){
            myMetadataRecords = [SELECT Id, Document_Type__c, Is_Required__c,Buyer_Type__c,Support_Process__c FROM CRM_Mandatory_Document__mdt where Support_Process__c='COCD' and (Document_Type__c = 'PASSPORT' or Document_Type__c = 'Customer POA')];
        } else if(requestType == 'Layout Amendment') {
            myMetadataRecords = [SELECT Id, Document_Type__c, Is_Required__c,Buyer_Type__c,Support_Process__c FROM CRM_Mandatory_Document__mdt where Support_Process__c='COCD' and (Document_Type__c = 'CRF' or Document_Type__c = 'Customer POA')];
        } */
        List<CRM_Mandatory_Document__mdt> myMetadataRecords = [SELECT Id, MasterLabel, Support_Process__c, Document_Type__c, Is_Required__c, Buyer_Type__c, Label,
                                 Language
                                 FROM CRM_Mandatory_Document__mdt where
                                 Support_Process__c = :requestType];
        
        for(CRM_Mandatory_Document__mdt record : myMetadataRecords) {
            DocList tempDoc = new DocList();
            tempDoc.docName = record.Document_Type__c;
            tempDoc.required = record.Is_Required__c;
            doclist.add(tempDoc);
        }
        return doclist;
    }
    @AuraEnabled
    public static Case getDraftCaseDetails(Id cseId){
        System.debug('Method in action '+cseId);
        Case cse = [Select Id, Status, RecordType.Name, Request_Type__c, Request_Sub_Type__c, Buyer_Type__c, No_of_Joint_Buyers__c,
                    Relation_Type__c, Is_Buyer_POA__c, Is_Seller_POA__c, Court_Orders__c, Assignment_Fee__c, SOA_Balance_Amount__c,
                    Agency__c, Unregistered_Agency_Name__c, Assignment_Fee_Wave_Off__c,accountId,
                    Existing_Customer_Unit__c, Existing_Customer_Unit__r.Account__c from Case where Id =:cseId limit 1];
        
        return cse;
    }
    @AuraEnabled
    public static case getAOPTDraftInitialData(String caseId){
        try {
            return [SELECT id,AccountId,RecordType.Name from case where Id =: caseId];
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
    @AuraEnabled
    public static String getProfileName(){
        Id profileId = UserInfo.getProfileId();
        Profile userProfile = [SELECT Name FROM Profile WHERE Id = :profileId];
        String profileName = userProfile.Name;
        return profileName;
    }
    //changes for allowing only one case per customer unit on account- added by Amar Mishra
    @AuraEnabled(cacheable=true)
    public static List<Customer_Unit__c> getCustomerUnits(Id accountId) {
        return [SELECT Id, Name FROM Customer_Unit__c WHERE Account__c = :accountId];
    }
        
    public class InitialDetails{
        @AuraEnabled
        public Account account;
        @AuraEnabled
        public List<RecordType> lstRecordType;
        @AuraEnabled
        public List<Customer_Unit__c> lstCustomerUnit;
        @AuraEnabled
        public List<PicklistValueSet> buyerTypeValueSet;
        @AuraEnabled
        public List<PicklistValueSet> buyerCountryValueSet;
        @AuraEnabled
        public List<PicklistValueSet> buyerNationalityValueSet;
    }
    public class updateWrapper{
        @AuraEnabled
        public Case cs;
        @AuraEnabled
        public String status;
    }
    public class PicklistValueSet{
        @AuraEnabled
        public String label;
        @AuraEnabled
        public String value;
    }
    
    public class InfoWrapper{
        @AuraEnabled
        public Customer_Unit__c cu;
        @AuraEnabled
        public Payment_Plan__c pp;
        @AuraEnabled
        public list<DocList> docList;
    }
    public class DocList{
        @auraEnabled
        public String docName;
        @auraEnabled
        public Boolean required;
    }
    public class DocUploadList{
        @AuraEnabled
        public String docId {get; set;}
        @AuraEnabled
        public String docFileName {get; set;}
        @AuraEnabled
        public String docName {get; set;}
        @AuraEnabled
        public String documentId {get; set;}
    }
}