/***************************************************************************************************************************************************************************************************
 * DATE             AUTHOR              VER             DESCRIPTION                                          
 * 12-Jun-2025      Jad Malak           V1.1            COMMENTING GenerateEOILWCController.getEOIDataAndGenerateEOI(eOIId) in Insert EOI to Stop EOI Doc Generation Automatically
 **************************************************************************************************************************************************************************************************/

public without sharing class EOIController {
    
    ApexPages.StandardController ctrl;
    public String projectName {get; set;}
    public String unitPreference {get; set;}
    public String modeOfPayment {get; set;}
    public Integer depositAmt {get; set;}
    public String companyName {get; set;}
    public String tradeLicense {get; set;}
    public String firstName {get; set;}
    public String lastName {get; set;}
    public String mobile {get; set;}
    public String email {get; set;}
    public EOI__c EOIData {get; set;}
    public Id recId;
    /* Interested Party1*/
    public String firstName1 {get; set;}
    public String middleName1 {get; set;}
    public String lastName1 {get; set;}
    public String mobileCountryCode1 {get; set;}
    public String mobile1 {get; set;}
    public String email1 {get; set;}
    public String eidNumber1 {get; set;}
    public String passport1 {get; set;}
    public String residenceType1 {get; set;}
    public String address1 {get; set;}
    public String poBox1 {get; set;}
    public String city1 {get; set;}
    public String country1 {get; set;}
    
    /* Interested Party2*/
    public String firstName2 {get; set;}
    public String lastName2 {get; set;}
    public String mobile2 {get; set;}
    public String email2 {get; set;}
    public String eidNumber2 {get; set;}
    public String passport2 {get; set;}
    public String residenceType2 {get; set;}
    public String address2 {get; set;}
    public String poBox2 {get; set;}
    public String city2 {get; set;}
    public String country2 {get; set;}
    public Agency__c agentRec { get; set; }
    public String buyerType {get; set;}

    
    
    
    public EOIController(ApexPages.StandardController ctrl) {
        this.ctrl = ctrl;
        recId = ctrl.getId();
        String eoiDetails;
        eoiDetails = Apexpages.currentPage().getParameters().get('eoiData');
        Map<String, Object> eoiDetailsMap = (Map<String, Object>)JSON.deserializeUnTyped(eoiDetails);
        unitPreference = (String)eoiDetailsMap.get('Unit_Preferences__c');
        depositAmt = (Integer)eoiDetailsMap.get('Deposit_Amount__c');
        modeOfPayment = (String)eoiDetailsMap.get('Mode_of_Payment__c');
        
        firstName1 = (String)eoiDetailsMap.get('First_Name__c') != null ? (String)eoiDetailsMap.get('First_Name__c')  : (String)eoiDetailsMap.get('Representative_First_Name__c');
        lastName1 = (String)eoiDetailsMap.get('Last_Name__c')!= null ? (String)eoiDetailsMap.get('Last_Name__c')  : (String)eoiDetailsMap.get('Representative_Last_Name__c');
        middleName1 = (String)eoiDetailsMap.get('Middle_Name__c')!= null ? (String)eoiDetailsMap.get('Middle_Name__c')  : (String)eoiDetailsMap.get('Representative_Middle_Name__c');
        mobile1 = (String)eoiDetailsMap.get('Mobile__c');
        mobileCountryCode1 = (String)eoiDetailsMap.get('Country_Code__c');
        email1 = (String)eoiDetailsMap.get('Email_Address__c');
        if((String)eoiDetailsMap.get('Resident_Type__c')=='UAE'){
            eidNumber1 = (String)eoiDetailsMap.get('National_ID_Number__c');
        }else{
            passport1 = (String)eoiDetailsMap.get('Passport_No__c');
        }
        buyerType = (String) (eoiDetailsMap.get('Buyer_Type__c')) ;
        residenceType1 = (String)eoiDetailsMap.get('Resident_Type__c');
        companyName = (String)eoiDetailsMap.get('Company_Name__c');
        tradeLicense = (String)eoiDetailsMap.get('Trade_License_Number__c');
        address1 = (String)eoiDetailsMap.get('First_Applicant_Address__c');
        poBox1 = (String)eoiDetailsMap.get('Postal_Code__c');
        city1 = (String)eoiDetailsMap.get('Cities__c');
        country1 = (String)eoiDetailsMap.get('Country__c');
        
        firstName2 = (String)eoiDetailsMap.get('First_Name_Secondary__c');
        lastName2 = (String)eoiDetailsMap.get('Last_Name_Secondary__c');
        mobile2 = (String)eoiDetailsMap.get('Mobile_Secondary__c');
        email2 = (String)eoiDetailsMap.get('Email_Address_Secondary__c');
        passport2 = (String)eoiDetailsMap.get('SecondApplicantPassport__c');
        eidNumber2 = (String)eoiDetailsMap.get('Emirates_ID_No_Secondary__c');
        residenceType2 = (String)eoiDetailsMap.get('Resident_Type_Secondary__c');
        address2 = (String)eoiDetailsMap.get('Secondary_Applicant_Address__c');
        poBox2 = (String)eoiDetailsMap.get('Secondary_Postal_Code__c');
        city2 = (String)eoiDetailsMap.get('Secondary_City__c');
        country2 = (String)eoiDetailsMap.get('Secondary_Country__c');
        
        if (eoiDetailsMap.containsKey('Agency_Name__c')) {
				System.debug('eoiDetailsMap.getAgency_Name__c'+eoiDetailsMap.get('Agency_Name__c'));
            agentRec = [SELECT Name, User__r.Name,Passport_Number__c,Email__c, Phone_Number__c FROM Agency__c WHERE Id =: (String)eoiDetailsMap.get('Agency_Name__c')];
            System.debug('Agency Rec '+agentRec);
        }
        
        if (eoiDetailsMap.containsKey('Project__c')) {
            List<Project__c> project = [SELECT Name FROM Project__c WHERE Id =: (String)eoiDetailsMap.get('Project__c')];
            projectName = project[0].Name;
        }
    }
    
 
    
    private static String sendContentToVf1(EOI__c eoiData) {
        System.debug('send content to VF '+eoiData);
        Blob blobData ;
        PageReference pageRef = Page.EOI_Page;
        pageRef.getParameters().put('eoiData', JSON.Serialize(eoiData));
        blobData = pageRef.getContent();
        
        return EncodingUtil.base64Encode(blobData);
    }
    
    
    
    @Auraenabled(cacheable=true)
    public static List<String> getCountries() {
        List<String> options = new List<String>();
        Schema.DescribeFieldResult fieldResult = EOI__c.Country__c.getDescribe();
        List<Schema.PicklistEntry> ple = fieldResult.getPicklistValues();
        for( Schema.PicklistEntry f : ple) {
            options.add(f.getValue());
        }
        System.debug(':::country options::'+options);
        return options;
    }
    
    @AuraEnabled
    public static Boolean updateEOI(String recordId, Boolean deleteRec) {
        try{
            if(!deleteRec && recordId!=null){
                EOI__c e = new EOI__c();
                e.Id = recordId;
                e.Status__c = 'EOI Received';
                Database.SaveResult sr = Database.update(e, false);
            }
            else if(recordId!=null && deleteRec){
                EOI__c eoiRec = [SELECT Id FROM EOI__c WHERE Id =: recordId];
                DELETE eoiRec;
            }
            return true;
        }
        catch(exception e){
            throw new AuraHandledException(e.getMessage());
        }
    }
    
    @AuraEnabled
    public static Lead getLeadFields(Id leadId, List<String> fieldNames) {
        if (leadId == null || fieldNames == null || fieldNames.isEmpty()) {
            throw new AuraHandledException('Missing leadId or fieldNames');
        }
        // Add required fields
        Set<String> queryFields = new Set<String>(fieldNames);
        queryFields.add('RecordTypeId');
        queryFields.add('Email');
        queryFields.add('MobilePhone');
        queryFields.add('Status');  //K1
        queryFields.add('LeadSource');  //K2

        Set<String> excludedStatuses = new Set<String>{'Closed Won','Disqualified','Closed Lost'};

        // Construct SOQL dynamically
        String soql = 'SELECT ' + String.join(new List<String>(queryFields), ', ') +
                    ', RecordType.DeveloperName FROM Lead WHERE Id = :leadId AND Status NOT IN :excludedStatuses';

        Lead leadRecord = Database.query(soql);


        return leadRecord;
    }

    @AuraEnabled
    public static EOICreateReturnWrapper insertEOI(EOI__c eoiRecToInsert, List<Unit_Preference__c> unitPreferenceList, List<Mode_Of_Payment__c> popMopList) {
        upsert eoiRecToInsert;
        Id leadId;
        Id recTypeId = eoiRecToInsert.Buyer_Type__c == 'Individual' ? getRecTypeId('Person Lead') : getRecTypeId('Business Lead');
        if( String.isEmpty(eoiRecToInsert.Lead__c)) {
            Set<String> statusToConsider = new Set<String> { 'Qualified', 'New'};
            Map<String, Object> bindVars = new Map<String, Object>{
                'statusToConsider' => statusToConsider
            };                                                                                                                    //K2
            string query = 'SELECT Id, Email, MobilePhone, Mobile_Country_Code__c, LastName, Passport__c, Passport_Expiry_Date__c,LeadSource FROM Lead WHERE Status IN :statusToConsider' ;
            
            string condForPLeads = ' AND Email = \'' + eoiRecToInsert.Email_Address__c + '\' AND Duplicate_Lead__c = false '
                + 'AND Mobile_Country_Code__c = \'' + eoiRecToInsert.Country_Code__c + '\' '
                + 'AND MobilePhone = \'' + eoiRecToInsert.Mobile__c + '\''
                + 'AND RecordTypeId = \'' + recTypeId + '\'' ;

            string condForBLeads = ' AND Email = \'' + eoiRecToInsert.Company_Email__c + '\' AND Duplicate_Lead__c = false '
                + 'AND Mobile_Country_Code__c = \'' + eoiRecToInsert.Country_Code__c + '\' '
                + 'AND MobilePhone = \'' + eoiRecToInsert.Mobile__c + '\''
                + 'AND RecordTypeId = \'' + recTypeId + '\'' + ' AND Trade_License_Number__c = \'' + eoiRecToInsert.Trade_License_Number__c + '\'';
            
            String finalQuery = (eoiRecToInsert.Buyer_Type__c == 'Individual' ? query + condForPLeads : query + condForBLeads)+ ' ORDER BY CreatedDate DESC LIMIT 1';

            System.debug('finalQuery ==>'+ finalQuery);

            List<Lead> leadsList = Database.queryWithBinds(finalQuery, bindVars, AccessLevel.USER_MODE);
            System.debug('leadsList ==>'+ JSON.serialize(leadsList));

            if (leadsList.size() == 0 || leadsList.size() == 1)  {
                leadId = leadsList.size() == 0 ? createSalesLead(eoiRecToInsert) : leadsList[0].Id;
            }
        }

        Account acc = insertAccountAfterEOIInsertion(eoiRecToInsert);        
        if( String.isEmpty(eoiRecToInsert.Account__c)){

            if(acc != null){
                
                eoiRecToInsert.Account__c = acc.Id;
                if( String.isEmpty(eoiRecToInsert.Lead__c)){
                      eoiRecToInsert.Lead__c = leadId;
                }
                EOITriggerHandler.bypassTriggerByCode = true;
                update eoiRecToInsert;
            }
            
        }
        
        // Insert Unit Preferences
        List<Unit_Preference__c> unitPreferenceToInsert = new List<Unit_Preference__c>();
        for (Unit_Preference__c up : unitPreferenceList) {
            if (up.No_Of_Units__c > 0 && String.isNotBlank(up.Unit_Preference__c)) {
                up.EOI__c = eoiRecToInsert.Id;
                unitPreferenceToInsert.add(up);
            }
        }
        if (!unitPreferenceToInsert.isEmpty()) {
            insert unitPreferenceToInsert;
        }

        List<Mode_Of_Payment__c> modeOfPaymentList = new List<Mode_Of_Payment__c> ();
        for(Mode_Of_Payment__c payMode :popMopList) {
            payMode.EOI__c = eoiRecToInsert.Id;
            payMode.Payment_For__c = 'EOI';
            modeOfPaymentList.add(payMode);
        }
        
        if(!modeOfPaymentList.isEmpty()) {
            INSERT modeOfPaymentList;
        }

        EOICreateReturnWrapper eoiReturnData = new EOICreateReturnWrapper();
        eoiReturnData.eoiRecordId = eoiRecToInsert.Id;
        eoiReturnData.paymentModeList = [SELECT Id, Name, EOI__c, Payment_For__c, Payment_Mode__c FROM Mode_Of_Payment__c WHERE EOI__c =:eoiRecToInsert.Id];

        return eoiReturnData;
        //Added by Sujata 
        // String eOIId = eoiRecToInsert.Id;
        // String contentDocumentId = '';
        // String contentVersionId = '';
        // Commented below lines of code as part of V1.1 Changes
        // if(String.isnotEmpty(eOIId)) {
        //     GenerateEOILWCController.getEOIDataAndGenerateEOI(eOIId);
        // }
    }
    //Added by Sujata to view EOI documnets on Generate EOI
    @AuraEnabled
    public static string getEOIDocuments(Id eoiId) {
    List<ContentDocument> eoiDocuments = new List<ContentDocument>();
        String versionid = '';
        try {
            List<ContentDocumentLink> docLinks = [SELECT ContentDocument.Title, ContentDocumentId, ContentDocument.CreatedDate FROM ContentDocumentLink
                                                 WHERE ContentDocument.Title LIKE '%EOI%' AND LinkedEntityId =:eoiId ORDER BY ContentDocument.CreatedDate LIMIT 1];
            List<ContentVersion> contntVersion = new List<ContentVersion> ();
            contntVersion = [SELECT Id, IsLatest FROM ContentVersion WHERE ContentDocumentId =:docLinks[0].ContentDocumentId AND IsLatest = TRUE LIMIT 1];
            if(!contntVersion.isEmpty()) {
                versionid = (String)contntVersion[0].Id;
            } else {
                versionid = null;
            }
        } catch (Exception e) {
            System.debug('Error fetching documents ==>' + e.getMessage());
        }
        return versionid;
    }
     
    
    public static Account insertAccountAfterEOIInsertion(EOI__c eoiRecToInsert) {
        System.debug('insertAccountAfterEOIInsertion');
        //K1
        EOI__c eoiRecToIns = [SELECT Id, Account__c, OwnerId, Mobile__c, Project__r.Operating_Unit__c, Email_Address__c, First_Name__c,
                             Middle_Name__c, Last_Name__c, Buyer_Type__c, Company_Name__c, Country__c, Country_Code__c,Company_Email__c,
                             National_ID_Expiry_Date__c,Resident_Type__c,Trade_License_Number__c,Trade_License_Expiry_Date__c,Country_of_Residence__c,
                             First_Applicant_Address__c, Cities__c, Passport__c,Passport_No__c, Passport_Expiry_Date__c, National_ID_Number__c
                             FROM EOI__c WHERE Id = :eoiRecToInsert.Id];
        Account acc = new Account();
        List<Account> matchedAccounts = new List<Account>();
    
        String queryStr = 'SELECT Id,Passport_Number__c,Nationality__c,EID_Number__c FROM Account WHERE ';
        List<String> conditions = new List<String>();
        string Uniquekey;
        if(eoiRecToIns.Buyer_Type__c =='Individual'){
            if(eoiRecToIns.Resident_Type__c == 'UAE' || eoiRecToIns.Country__c == 'United Arab Emirates' || eoiRecToIns.Country_of_Residence__c == 'United Arab Emirates'){ //K1
                Uniquekey = eoiRecToIns.National_ID_Number__c;
                queryStr += ' Account_Unique_Key__c =:Uniquekey ';
            } else {
                UniqueKey = eoiRecToIns.Country__c + '_' + eoiRecToIns.Passport_No__c;
                queryStr += ' Account_Unique_Key__c = :UniqueKey ';
            
                if (eoiRecToIns.National_ID_Number__c != null) {
                    String nationalId = eoiRecToIns.National_ID_Number__c;
                    queryStr += ' OR National_ID_Number__c = :nationalId ';
                }
            }
        } else {
            Uniquekey = eoiRecToIns.Trade_License_Number__c;
            queryStr += ' Trade_License_Number__c=: Uniquekey ';
        }
        matchedAccounts = Database.query(queryStr);
        system.debug('matchedAccounts=='+matchedAccounts);
         
        if (!matchedAccounts.isEmpty()) {
            acc.Id = matchedAccounts[0].Id;
            system.debug('acc.Id=='+acc.Id);
            return matchedAccounts[0];
        } 
        if (eoiRecToIns.Buyer_Type__c == 'Individual') {
            acc.FirstName = eoiRecToIns.First_Name__c;
            acc.MiddleName = eoiRecToIns.Middle_Name__c; //K1
            acc.LastName = eoiRecToIns.Last_Name__c;
            acc.Email_Address__c = eoiRecToIns.Email_Address__c;
        }  else {
            acc.Name = eoiRecToIns.Company_Name__c;
            acc.Trade_License_Number__c =eoiRecToIns.Trade_License_Number__c;  //K1
            acc.Trade_License_Expiry_Date__c =eoiRecToIns.Trade_License_Expiry_Date__c;//K1
            acc.First_Name__c = eoiRecToIns.First_Name__c;   //K1
            acc.Last_Name__c = eoiRecToIns.Last_Name__c;     //K1
            acc.Middle_Name__c = eoiRecToIns.Middle_Name__c; //K1
            acc.Email_Address__c = eoiRecToIns.Company_Email__c;
        }
        String recTypeName = eoiRecToIns.Buyer_Type__c == 'Individual' ? 'Person Account' : 'Business Account';
        System.debug('recTypeName ==>'+ recTypeName);
        acc.RecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByName().get(recTypeName).getRecordTypeId();
        System.debug('acc.RecordTypeId ==>'+ acc.RecordTypeId);
        acc.Status__c = 'Under KYC';
        acc.Country_of_Residence__c = eoiRecToIns.Country_of_Residence__c;
        acc.Mobile_Country_Code__c = eoiRecToIns.Country_Code__c;
        acc.Mobile_Number__c = eoiRecToIns.Mobile__c;
        acc.Address_Line_1__c = eoiRecToIns.First_Applicant_Address__c;
        acc.City__c = eoiRecToIns.Cities__c;
        acc.Country__c = eoiRecToIns.Country__c;
        acc.Nationality__c= eoiRecToIns.Country__c; //K1
        if(eoiRecToIns.Country__c =='United Arab Emirates' || eoiRecToIns.Resident_Type__c == 'UAE' || eoiRecToIns.Country_of_Residence__c == 'United Arab Emirates'){ //K1
            acc.EID_Number__c = eoiRecToIns.National_ID_Number__c;
            acc.National_ID__c = eoiRecToIns.National_ID_Number__c; //K1
            acc.National_ID_Expiry_Date__c =eoiRecToIns.National_ID_Expiry_Date__c; //K1
            acc.UAE_Residence__c = true;
        }
        acc.Passport_Number__c = eoiRecToIns.Passport_No__c;
        acc.Passport_Expiry_Date__c = eoiRecToIns.Passport_Expiry_Date__c;
        acc.Sync_Customer_to_Oracle__c = true;
        acc.Operating_Unit__c = eoiRecToIns.Project__r.Operating_Unit__c;
        acc.ownerId = eoiRecToIns.OwnerId;
        // acc.source__c = 'Anacity';
        // if (acc.UUID_External_ID__c == null) {
        // // Generate a new Version 4 UUID and assign it
        // 	acc.UUID_External_ID__c = UUID.randomUUID().toString();
    	// }     
        upsert acc;
        return acc;
    }
    


    @AuraEnabled
    public static Id createSalesLead(EOI__c eoiRecToInsert) {
        EOI__c eoiRec = [SELECT Id, Agency_Employee__c, Agent__c, Agency_Name__c,Buyer_Type__c, Company_Name__c,Representative_First_Name__c,Passport_No__c,Passport_Expiry_Date__c,National_ID_Expiry_Date__c,Country_of_Residence__c,
                         Email_Address__c, Last_Name__c, First_Name__c, Cities__c, Country__c, Mobile__c, Country_Code__c,National_ID_Number__c,Trade_License_Expiry_Date__c,Campaign__c,
                         Postal_Code__c,Middle_Name__c,Representative_Middle_Name__c, Resident_Type__c, First_Applicant_Address__c, Company_Email__c,Trade_License_Number__c,Representative_Last_Name__c
                         FROM EOI__c WHERE Id =: eoiRecToInsert.Id];
        
        Lead lead = new Lead();
        lead.Agency__c = eoiRec.Agent__c;
        lead.RecordTypeId  = eoiRec.Buyer_Type__c == 'Individual' ? getRecTypeId('Person Lead') : getRecTypeId('Business Lead');
        lead.Company = eoiRec.Company_Name__c;
        lead.Email = eoiRec.Email_Address__c != null ? eoiRec.Email_Address__c : eoiRec.Company_Email__c;
        lead.LastName = eoiRec.Last_Name__c !=null ? eoiRec.Last_Name__c : eoiRec.Representative_Last_Name__c;
        lead.FirstName = eoiRec.First_Name__c !=null ? eoiRec.First_Name__c : eoiRec.Representative_First_Name__c;
        lead.MiddleName = eoiRec.Middle_Name__c !=null ? eoiRec.Middle_Name__c : eoiRec.Representative_Middle_Name__c;
        lead.City__c = eoiRec.Cities__c;
        lead.City = eoiRec.Cities__c;
        lead.MobilePhone = eoiRec.Mobile__c;
        lead.Passport_Expiry_Date__c = eoiRec.Passport_Expiry_Date__c;
        lead.Passport__c = eoiRec.Passport_No__c;
        lead.National_Id_Expiry_Date__c = eoiRec.National_ID_Expiry_Date__c;
        lead.Postal_Code__c = eoiRec.Postal_Code__c;
        lead.PostalCode = eoiRec.Postal_Code__c;
        lead.Campaign__c = eoiRec.Campaign__c;
        lead.Nationality__c=  eoiRec.Country__c;
        lead.Country_of_Residence__c = eoiRec.Country_of_Residence__c;
        if(lead.Country_of_Residence__c =='United Arab Emirates' || eoiRec.Resident_Type__c == 'UAE' ){
            lead.UAE_Resident__c = true;
        }
        lead.Trade_License_Expiry_Date__c = eoiRec.Trade_License_Expiry_Date__c;
        lead.Mobile_Country_Code__c = eoiRec.Country_Code__c;
        lead.Address_Line_1__c = eoiRec.First_Applicant_Address__c;
        lead.LeadSource = (eoiRec.Agency_Name__c == NULL && eoiRec.Agent__c == NULL) ? 'Self' : 'Agent';
        lead.ByPassPCSourceValidation__c = true;
        lead.Trade_License_Number__c = eoiRec.Trade_License_Number__c;
        lead.National_Id__c  =eoiRec.National_ID_Number__c ; //K1
        lead.Status = 'Qualified';
        insert lead;
        system.debug('Lead Created successfully =='+lead.Id);
        return lead.Id;
    }
    
    public static String getRecTypeId(String recTypeName) {
        return(Schema.SObjectType.Lead.getRecordTypeInfosByName().get(recTypeName).getRecordTypeId());
    }
    
    @AuraEnabled(cacheable = true)
    public static List<Agency__c> getAgencyByName(String agencyName) {
        return([SELECT Id, Name, Agency_Number__c FROM Agency__c WHERE Name =:agencyName]);
    }
    
    @AuraEnabled(cacheable = true)
    public static List<Project__c> getProjectByName(String projectName) {
        return([SELECT Id, Name FROM Project__c WHERE Name =:projectName]);
    }
    
    @AuraEnabled(cacheable = true)
    public static Project__c getProjectUnitTokenAmount(Id projectId) {
        return([SELECT Id, Name, Unit_Type_wise_Token_Amount__c,Token_Amount_for_Retail_Units__c,Token_Amount_for_Commercial_Units__c  FROM Project__c WHERE Id =:projectId]);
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
        @auraEnabled public string label { get; set; }
        @auraEnabled public string value { get; set; }
    }

    public without sharing class EOICreateReturnWrapper {
        @AuraEnabled public String eoiRecordId { get; set; }
        @AuraEnabled public List<Mode_Of_Payment__c> paymentModeList { get; set; }
    }
}